// Estado de una conversación abierta: historial paginado, envío optimista
// con ack, typing, confirmaciones de lectura y re-sincronización tras
// reconexión. Family por `conversationId`.

import 'dart:async';

import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/chat_socket.dart';
import '../domain/chat_exception.dart';
import '../domain/chat_models.dart';
import '../domain/chat_upload.dart';
import 'chat_authorized_request.dart';
import 'chat_conversations_provider.dart';
import 'chat_session_provider.dart';

/// Carga útil de un mensaje en tránsito, conservada para poder reintentarlo.
class _PendingPayload {
  _PendingPayload({required this.content, this.images = const []});

  final String content;

  /// Keys S3 ya subidas (vacío si la subida aún no ocurrió o falló).
  List<String> imageKeys = const [];

  final List<ChatPendingImage> images;
}

class ChatRoomState {
  const ChatRoomState({
    required this.messages,
    required this.page,
    required this.hasMore,
    this.isLoadingMore = false,
    this.otherIsTyping = false,
    this.otherLastReadAt,
  });

  /// Mensajes con los más recientes primero (índice 0), listos para un
  /// `ListView(reverse: true)` — patrón WhatsApp de la guía §6.
  final List<ChatMessage> messages;
  final int page;
  final bool hasMore;
  final bool isLoadingMore;

  /// El otro participante está escribiendo (con timeout de seguridad).
  final bool otherIsTyping;

  /// Cursor de lectura del otro: un mensaje mío está "visto" si
  /// `createdAt <= otherLastReadAt` (§3.5).
  final DateTime? otherLastReadAt;

  ChatRoomState copyWith({
    List<ChatMessage>? messages,
    int? page,
    bool? hasMore,
    bool? isLoadingMore,
    bool? otherIsTyping,
    DateTime? otherLastReadAt,
  }) {
    return ChatRoomState(
      messages: messages ?? this.messages,
      page: page ?? this.page,
      hasMore: hasMore ?? this.hasMore,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      otherIsTyping: otherIsTyping ?? this.otherIsTyping,
      otherLastReadAt: otherLastReadAt ?? this.otherLastReadAt,
    );
  }
}

/// Controlador de la conversación abierta (family vía constructor).
class ChatRoomController extends AsyncNotifier<ChatRoomState> {
  ChatRoomController(this.conversationId);

  final String conversationId;

  static const _pageSize = 30;
  static const _maxContentLength = 4000;

  /// Máximo de imágenes por mensaje (§2.5).
  static const maxImagesPerMessage = 3;

  final _pendingPayloads = <String, _PendingPayload>{};
  Timer? _incomingTypingTimer;
  Timer? _outgoingTypingTimer;
  bool _typingSent = false;
  int _localCounter = 0;

  ChatSocket get _socket =>
      ref.read(chatSessionControllerProvider.notifier).socket;

  @override
  Future<ChatRoomState> build() async {
    ref.onDispose(() {
      _incomingTypingTimer?.cancel();
      _outgoingTypingTimer?.cancel();
    });

    ref.listen(chatEventsProvider, (_, event) {
      switch (event) {
        case ChatMessageNewEvent(:final message)
            when message.conversationId == conversationId:
          _onIncomingMessage(message);
        case ChatTypingEvent(:final conversationId, :final isTyping)
            when conversationId == this.conversationId:
          _onTyping(isTyping);
        case ChatReadReceiptEvent(:final conversationId, :final lastReadAt)
            when conversationId == this.conversationId:
          _setState((s) => s.copyWith(otherLastReadAt: lastReadAt));
        case ChatReconnectedEvent():
          unawaited(resync());
        default:
          break;
      }
    });

    final page = await _fetchPage(page: 1);
    // Abrir la conversación mueve el cursor de lectura a "ahora" (§3.5).
    unawaited(markRead());
    return ChatRoomState(
      messages: page.data,
      page: page.meta.page,
      hasMore: page.meta.hasMore,
    );
  }

  /// Envía un mensaje de texto con UI optimista; el ack lo reconcilia (§3.3).
  Future<void> sendText(String rawContent) async {
    final content = rawContent.trim();
    if (content.isEmpty || content.length > _maxContentLength) return;

    stopTyping();
    final localId = _nextLocalId();
    _pendingPayloads[localId] = _PendingPayload(content: content);
    _insertOptimistic(localId, content: content);
    await _emitPending(localId);
  }

  /// Envía hasta [maxImagesPerMessage] imágenes (compresión → presign →
  /// PUT S3 → `message:send` con las keys, §2.5) con caption opcional.
  Future<void> sendImages(
    List<ChatPendingImage> images, {
    String caption = '',
  }) async {
    if (images.isEmpty) return;
    final limited = images.take(maxImagesPerMessage).toList(growable: false);
    final content = caption.trim();
    if (content.length > _maxContentLength) return;

    stopTyping();
    final localId = _nextLocalId();
    _pendingPayloads[localId] = _PendingPayload(
      content: content,
      images: limited,
    );
    _insertOptimistic(
      localId,
      content: content,
      localImageBytes: limited
          .map((image) => image.bytes)
          .toList(growable: false),
    );

    try {
      _pendingPayloads[localId]?.imageKeys = await _uploadImages(limited);
    } catch (_) {
      _setMessageStatus(localId, ChatSendStatus.failed);
      return;
    }
    await _emitPending(localId);
  }

  /// Reintenta un mensaje fallido conservando su contenido e imágenes.
  Future<void> retry(String localId) async {
    final payload = _pendingPayloads[localId];
    if (payload == null) return;

    _setMessageStatus(localId, ChatSendStatus.sending);
    if (payload.images.isNotEmpty && payload.imageKeys.isEmpty) {
      try {
        payload.imageKeys = await _uploadImages(payload.images);
      } catch (_) {
        _setMessageStatus(localId, ChatSendStatus.failed);
        return;
      }
    }
    await _emitPending(localId);
  }

  /// Descarta un mensaje fallido.
  void discard(String localId) {
    _pendingPayloads.remove(localId);
    _setState(
      (s) => s.copyWith(
        messages: s.messages
            .where((message) => message.localId != localId)
            .toList(growable: false),
      ),
    );
  }

  /// Marca la conversación como leída y pone el badge local a cero.
  Future<void> markRead() async {
    final ack = await _socket.markRead(conversationId);
    if (ack == null || !ref.mounted) return;
    ref
        .read(chatConversationsProvider.notifier)
        .markConversationRead(conversationId);
  }

  /// Notifica que se está escribiendo; `typing:stop` sale solo tras 3 s de
  /// inactividad o al enviar (§3.7).
  void notifyTyping() {
    if (!_typingSent) {
      _socket.setTyping(conversationId, true);
      _typingSent = true;
    }
    _outgoingTypingTimer?.cancel();
    _outgoingTypingTimer = Timer(const Duration(seconds: 3), stopTyping);
  }

  void stopTyping() {
    _outgoingTypingTimer?.cancel();
    if (!_typingSent) return;
    _typingSent = false;
    _socket.setTyping(conversationId, false);
  }

  /// Carga la página siguiente del historial (scroll hacia arriba).
  Future<void> loadOlder() async {
    final current = state.value;
    if (current == null || !current.hasMore || current.isLoadingMore) return;

    state = AsyncData(current.copyWith(isLoadingMore: true));
    try {
      final next = await _fetchPage(page: current.page + 1);
      final knownIds = current.messages
          .map((message) => message.id)
          .where((id) => id.isNotEmpty)
          .toSet();
      state = AsyncData(
        current.copyWith(
          messages: [
            ...current.messages,
            ...next.data.where((message) => !knownIds.contains(message.id)),
          ],
          page: next.meta.page,
          hasMore: next.meta.hasMore,
          isLoadingMore: false,
        ),
      );
    } catch (error, stack) {
      state = AsyncData(current.copyWith(isLoadingMore: false));
      Error.throwWithStackTrace(error, stack);
    }
  }

  /// Re-sincroniza la primera página tras una reconexión, conservando los
  /// mensajes locales en tránsito y las páginas antiguas ya cargadas.
  Future<void> resync() async {
    final current = state.value;
    if (current == null) {
      ref.invalidateSelf();
      return;
    }

    final ChatMessagesPage page;
    try {
      page = await _fetchPage(page: 1);
    } on ChatException {
      return; // Sin red otra vez: el próximo reconnect lo reintenta.
    }
    if (!ref.mounted) return;

    final freshIds = page.data.map((message) => message.id).toSet();
    final locals = current.messages
        .where((message) => message.status != ChatSendStatus.sent)
        .toList(growable: false);
    final oldest = page.data.isEmpty ? null : page.data.last.createdAt;
    final older = current.messages.where(
      (message) =>
          message.status == ChatSendStatus.sent &&
          !freshIds.contains(message.id) &&
          (oldest == null || message.createdAt.isBefore(oldest)),
    );

    _setState(
      (s) => s.copyWith(messages: [...locals, ...page.data, ...older]),
    );
    unawaited(markRead());
  }

  // ── Eventos entrantes ────────────────────────────────────────────────────

  void _onIncomingMessage(ChatMessage message) {
    final current = state.value;
    if (current == null) return;

    // Dedupe: ya lo pintó el ack o una página del historial.
    if (current.messages.any((m) => m.id == message.id)) return;

    final selfUserId = ref.read(chatSessionControllerProvider).selfUserId;
    final isMine = selfUserId != null && message.senderId == selfUserId;

    // Eco multi-dispositivo del emisor (§3.4): si es mío y coincide con un
    // optimista en tránsito de ESTE dispositivo, lo reconcilia el ack.
    if (isMine &&
        _pendingPayloads.values.any(
          (payload) => payload.content == message.content,
        )) {
      return;
    }

    _setState(
      (s) => s.copyWith(
        messages: [message, ...s.messages],
        // Un mensaje del otro interrumpe su indicador de escritura.
        otherIsTyping: isMine ? s.otherIsTyping : false,
      ),
    );

    // Con la conversación abierta, todo mensaje ajeno se marca leído (§3.4).
    final isActive = ref.read(activeConversationIdProvider) == conversationId;
    if (!isMine && isActive) unawaited(markRead());
  }

  void _onTyping(bool isTyping) {
    _incomingTypingTimer?.cancel();
    _setState((s) => s.copyWith(otherIsTyping: isTyping));
    if (isTyping) {
      // Timeout local por si el typing:stop se pierde (§3.7).
      _incomingTypingTimer = Timer(const Duration(seconds: 5), () {
        _setState((s) => s.copyWith(otherIsTyping: false));
      });
    }
  }

  // ── Envío ────────────────────────────────────────────────────────────────

  Future<void> _emitPending(String localId) async {
    final payload = _pendingPayloads[localId];
    if (payload == null) return;

    final ack = await _socket.sendMessage(
      conversationId: conversationId,
      content: payload.content.isEmpty ? null : payload.content,
      imageKeys: payload.imageKeys,
    );
    if (!ref.mounted) return;

    final message = ack.message;
    if (!ack.ok || message == null) {
      _setMessageStatus(localId, ChatSendStatus.failed);
      return;
    }

    _pendingPayloads.remove(localId);
    _setState((s) {
      // Si el eco `message:new` llegó antes que el ack, solo se retira el
      // optimista; si no, se reemplaza por el mensaje persistido.
      final alreadyPainted = s.messages.any((m) => m.id == message.id);
      return s.copyWith(
        messages: [
          for (final m in s.messages)
            if (m.localId == localId)
              (alreadyPainted ? null : message)
            else
              m,
        ].whereType<ChatMessage>().toList(growable: false),
      );
    });
  }

  void _insertOptimistic(
    String localId, {
    required String content,
    List<dynamic> localImageBytes = const [],
  }) {
    final selfUserId = ref.read(chatSessionControllerProvider).selfUserId;
    final optimistic = ChatMessage(
      id: '',
      conversationId: conversationId,
      senderId: selfUserId ?? '',
      content: content,
      createdAt: DateTime.now(),
      localId: localId,
      status: ChatSendStatus.sending,
      localImageBytes: localImageBytes.cast(),
    );
    _setState((s) => s.copyWith(messages: [optimistic, ...s.messages]));
  }

  Future<List<String>> _uploadImages(List<ChatPendingImage> images) async {
    final subscriberId = ref.read(chatSubscriberIdProvider);
    if (subscriberId == null) {
      throw const ChatException(ChatErrorType.forbidden);
    }
    final api = ref.read(chatApiProvider);
    final prepared = await Future.wait(images.map(_prepareImageForUpload));

    final uploads = await authorizedChatRequest(
      ref,
      (token) => api.presignUploads(
        accessToken: token,
        subscriberId: subscriberId,
        files: prepared
            .map(
              (image) => ChatUploadFileRequest(
                filename: image.filename,
                contentType: image.contentType,
                size: image.size,
              ),
            )
            .toList(growable: false),
      ),
    );
    if (uploads.length != prepared.length) {
      throw const ChatException(ChatErrorType.unknown);
    }

    for (var i = 0; i < prepared.length; i++) {
      await api.uploadImageBytes(
        upload: uploads[i],
        bytes: prepared[i].bytes,
        contentType: prepared[i].contentType,
      );
    }
    return uploads.map((upload) => upload.key).toList(growable: false);
  }

  /// Comprime a JPEG antes de subir (mismos parámetros que el chat IA).
  Future<ChatPendingImage> _prepareImageForUpload(
    ChatPendingImage image,
  ) async {
    final normalizedType = image.contentType.toLowerCase();
    if (normalizedType == 'image/gif' || normalizedType == 'image/webp') {
      return image;
    }

    final compressed = await FlutterImageCompress.compressWithList(
      image.bytes,
      minWidth: 1568,
      minHeight: 1568,
      quality: 82,
      format: CompressFormat.jpeg,
    );
    return ChatPendingImage(
      id: image.id,
      filename: _jpegFilename(image.filename),
      contentType: 'image/jpeg',
      bytes: compressed,
    );
  }

  // ── Helpers de estado ────────────────────────────────────────────────────

  void _setMessageStatus(String localId, ChatSendStatus status) {
    _setState(
      (s) => s.copyWith(
        messages: s.messages
            .map(
              (message) => message.localId == localId
                  ? message.copyWith(status: status)
                  : message,
            )
            .toList(growable: false),
      ),
    );
  }

  void _setState(ChatRoomState Function(ChatRoomState) update) {
    if (!ref.mounted) return;
    final current = state.value;
    if (current == null) return;
    state = AsyncData(update(current));
  }

  String _nextLocalId() =>
      'local-${DateTime.now().microsecondsSinceEpoch}-${_localCounter++}';

  Future<ChatMessagesPage> _fetchPage({required int page}) {
    final subscriberId = ref.read(chatSubscriberIdProvider);
    if (subscriberId == null) {
      throw const ChatException(ChatErrorType.forbidden);
    }
    final api = ref.read(chatApiProvider);
    return authorizedChatRequest(
      ref,
      (token) => api.getMessages(
        accessToken: token,
        subscriberId: subscriberId,
        conversationId: conversationId,
        page: page,
        limit: _pageSize,
      ),
    );
  }
}

String _jpegFilename(String filename) {
  final dot = filename.lastIndexOf('.');
  final basename = dot <= 0 ? filename : filename.substring(0, dot);
  return '$basename.jpg';
}

final chatRoomProvider =
    AsyncNotifierProvider.family<ChatRoomController, ChatRoomState, String>(
      ChatRoomController.new,
    );
