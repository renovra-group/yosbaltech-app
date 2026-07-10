// Cliente WebSocket (Socket.IO v4) del namespace `/chat`.
// Ver `CHAT-USERS-GUIDE.md` §3: envío/recepción de mensajes, typing, lecturas
// y presencia en tiempo real. El historial y los listados van por REST
// (`chat_api.dart`).

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:socket_io_client/socket_io_client.dart' as io;

import '../domain/chat_models.dart';

/// Resultado del ack de `message:send`.
class ChatSendAck {
  const ChatSendAck({required this.ok, this.message, this.error});

  final bool ok;

  /// Mensaje ya persistido (con `id` y `createdAt` del servidor) si `ok`.
  final ChatMessage? message;

  /// Mensaje de error del backend si `!ok`.
  final String? error;
}

/// Resultado del ack de `messages:read`.
class ChatReadAck {
  const ChatReadAck({required this.conversationId, required this.lastReadAt});

  final String conversationId;
  final DateTime lastReadAt;
}

/// Callbacks tipados para los eventos servidor → cliente del namespace `/chat`.
class ChatSocketHandlers {
  const ChatSocketHandlers({
    required this.onConnect,
    required this.onDisconnect,
    required this.onMessageNew,
    required this.onTyping,
    required this.onMessagesRead,
    required this.onPresenceSnapshot,
    required this.onPresenceOnline,
    required this.onPresenceOffline,
    required this.onException,
  });

  final void Function() onConnect;

  /// [reason] permite distinguir `io server disconnect` (token inválido,
  /// vendor o suscripción suspendida) de una caída de red.
  final void Function(String reason) onDisconnect;
  final void Function(ChatMessage message) onMessageNew;
  final void Function(String conversationId, String actorId, bool isTyping)
  onTyping;
  final void Function(
    String conversationId,
    String actorId,
    DateTime lastReadAt,
  )
  onMessagesRead;

  /// Snapshot de presencia del tenant: usuarios y vendors en línea (§3.6).
  final void Function(
    Set<String> onlineUserIds,
    Set<String> onlineVendorIds,
  )
  onPresenceSnapshot;
  final void Function(String actorId) onPresenceOnline;
  final void Function(String actorId) onPresenceOffline;
  final void Function(String message) onException;
}

/// Cliente Socket.IO del chat de usuarios. La autenticación va en el
/// handshake como `auth: { token }` con el `accessToken` de la sesión.
class ChatSocket {
  io.Socket? _socket;

  /// Tiempo máximo de espera de un ack antes de darlo por fallido.
  static const _ackTimeout = Duration(seconds: 10);

  bool get isConnected => _socket?.connected ?? false;

  /// Abre (o reabre) la conexión. Cierra cualquier socket previo para evitar
  /// duplicados al re-loguear o tras refrescar el token. La reconexión
  /// automática del cliente queda habilitada para caídas de red; ante un
  /// `io server disconnect` el servidor rechazó la sesión y decide el caller.
  void connect({
    required String baseUrl,
    required String accessToken,
    required ChatSocketHandlers handlers,
    String? subscriberId,
  }) {
    disconnect();

    final socket = io.io(
      '$baseUrl/chat',
      io.OptionBuilder()
          .setTransports(['websocket'])
          // Vendor: el handshake exige `subscriberId` además del token (§3.1).
          .setAuth({
            'token': accessToken,
            if (subscriberId != null && subscriberId.isNotEmpty)
              'subscriberId': subscriberId,
          })
          .build(),
    );

    socket.onConnect((_) {
      if (kDebugMode) debugPrint('ChatSocket: conectado');
      handlers.onConnect();
    });
    socket.onDisconnect((reason) {
      if (kDebugMode) debugPrint('ChatSocket: desconectado ($reason)');
      handlers.onDisconnect(reason is String ? reason : '$reason');
    });
    if (kDebugMode) {
      socket.onConnectError(
        (err) => debugPrint('ChatSocket: error de conexión $err'),
      );
    }

    socket.on('message:new', (data) {
      final message = _asMap(_asMap(data)?['message']);
      if (message != null) handlers.onMessageNew(ChatMessage.fromJson(message));
    });

    socket.on('typing', (data) {
      final map = _asMap(data);
      if (map == null) return;
      handlers.onTyping(
        map['conversationId'] as String? ?? '',
        _actorId(map),
        map['isTyping'] as bool? ?? false,
      );
    });

    socket.on('messages:read', (data) {
      final map = _asMap(data);
      if (map == null) return;
      handlers.onMessagesRead(
        map['conversationId'] as String? ?? '',
        _actorId(map),
        parseChatDate(map['lastReadAt']),
      );
    });

    socket.on('presence:snapshot', (data) {
      final map = _asMap(data);
      handlers.onPresenceSnapshot(
        _idSet(map?['onlineUserIds']),
        _idSet(map?['onlineVendorIds']),
      );
    });
    socket.on('presence:online', (data) {
      final actorId = _actorId(_asMap(data));
      if (actorId.isNotEmpty) handlers.onPresenceOnline(actorId);
    });
    socket.on('presence:offline', (data) {
      final actorId = _actorId(_asMap(data));
      if (actorId.isNotEmpty) handlers.onPresenceOffline(actorId);
    });

    socket.on('exception', (data) {
      final message = _asMap(data)?['message'];
      handlers.onException(message is String ? message : '$message');
    });

    _socket = socket;
  }

  /// Envía un mensaje por `message:send` y espera el ack. El ack devuelve el
  /// mensaje persistido para reconciliar la UI optimista; si no llega en
  /// [_ackTimeout] se considera fallido (§3.3).
  Future<ChatSendAck> sendMessage({
    required String conversationId,
    String? content,
    List<String> imageKeys = const [],
  }) {
    final socket = _socket;
    if (socket == null || !socket.connected) {
      return Future.value(
        const ChatSendAck(ok: false, error: 'Socket disconnected'),
      );
    }

    final completer = Completer<ChatSendAck>();
    socket.emitWithAck(
      'message:send',
      {
        'conversationId': conversationId,
        if (content != null && content.isNotEmpty) 'content': content,
        if (imageKeys.isNotEmpty) 'imageKeys': imageKeys,
      },
      ack: (dynamic ack) {
        if (completer.isCompleted) return;
        final map = _asMap(ack);
        if (map == null || map['ok'] != true) {
          completer.complete(
            ChatSendAck(ok: false, error: map?['error'] as String?),
          );
          return;
        }
        final message = _asMap(map['message']);
        completer.complete(
          ChatSendAck(
            ok: true,
            message: message != null ? ChatMessage.fromJson(message) : null,
          ),
        );
      },
    );

    return completer.future.timeout(
      _ackTimeout,
      onTimeout: () => const ChatSendAck(ok: false, error: 'Ack timeout'),
    );
  }

  /// Mueve el cursor de lectura de [conversationId] a "ahora" (§3.5).
  /// Devuelve `null` si el ack falla o expira.
  Future<ChatReadAck?> markRead(String conversationId) {
    final socket = _socket;
    if (socket == null || !socket.connected) return Future.value(null);

    final completer = Completer<ChatReadAck?>();
    socket.emitWithAck(
      'messages:read',
      {'conversationId': conversationId},
      ack: (dynamic ack) {
        if (completer.isCompleted) return;
        final map = _asMap(ack);
        if (map == null || map['ok'] != true) {
          completer.complete(null);
          return;
        }
        completer.complete(
          ChatReadAck(
            conversationId: map['conversationId'] as String? ?? conversationId,
            lastReadAt: parseChatDate(map['lastReadAt']),
          ),
        );
      },
    );

    return completer.future.timeout(_ackTimeout, onTimeout: () => null);
  }

  /// Notifica el estado de escritura; best-effort, sin ack (§3.7).
  void setTyping(String conversationId, bool isTyping) {
    final socket = _socket;
    if (socket == null || !socket.connected) return;
    socket.emit(isTyping ? 'typing:start' : 'typing:stop', {
      'conversationId': conversationId,
    });
  }

  /// Cierra y libera el socket actual, si existe.
  void disconnect() {
    _socket?.dispose();
    _socket = null;
  }

  Map<String, dynamic>? _asMap(Object? value) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map) return Map<String, dynamic>.from(value);
    if (value is List && value.isNotEmpty) return _asMap(value.first);
    return null;
  }

  /// Id del actor de un evento poliforme: `userId` (usuario) o `vendorId`
  /// (vendor), según el `type` del payload (§3.2). Cadena vacía si falta.
  String _actorId(Map<String, dynamic>? map) {
    if (map == null) return '';
    return (map['userId'] ?? map['vendorId']) as String? ?? '';
  }

  Set<String> _idSet(Object? value) =>
      value is List ? value.whereType<String>().toSet() : const <String>{};
}
