import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';

import '../../auth/application/vendor_auth_provider.dart';
import '../domain/ai_assistant_exception.dart';
import '../domain/ai_message.dart';
import '../domain/ai_stream_event.dart';
import '../domain/ai_upload.dart';
import 'ai_conversations_provider.dart';

enum AiChatStatus { idle, sending, streaming, error }

class AiChatState {
  const AiChatState({
    required this.messages,
    this.status = AiChatStatus.idle,
    this.lastError,
    this.lastFailedContent,
    this.lastFailedImages = const [],
  });

  final List<AiMessage> messages;
  final AiChatStatus status;
  final Object? lastError;
  final String? lastFailedContent;
  final List<AiPendingImage> lastFailedImages;

  bool get isBusy =>
      status == AiChatStatus.sending || status == AiChatStatus.streaming;

  AiChatState copyWith({
    List<AiMessage>? messages,
    AiChatStatus? status,
    Object? lastError,
    String? lastFailedContent,
    List<AiPendingImage>? lastFailedImages,
    bool clearError = false,
    bool clearFailedContent = false,
  }) {
    return AiChatState(
      messages: messages ?? this.messages,
      status: status ?? this.status,
      lastError: clearError ? null : lastError ?? this.lastError,
      lastFailedContent: clearFailedContent
          ? null
          : lastFailedContent ?? this.lastFailedContent,
      lastFailedImages: clearFailedContent
          ? const []
          : lastFailedImages ?? this.lastFailedImages,
    );
  }
}

/// Controlador del chat IA por conversación (family vía constructor).
class AiChatController extends AsyncNotifier<AiChatState> {
  AiChatController(this.conversationId);

  final String conversationId;

  @override
  Future<AiChatState> build() async {
    final api = ref.read(aiAssistantApiProvider);
    final response = await _authorizedRequest(
      (token) =>
          api.getMessages(accessToken: token, conversationId: conversationId),
    );
    return AiChatState(messages: response.data);
  }

  Future<void> retryLastMessage() async {
    final content = state.value?.lastFailedContent;
    if (content == null || content.trim().isEmpty) return;
    await sendMessage(
      content,
      images: state.value?.lastFailedImages ?? const [],
    );
  }

  Future<void> sendMessage(
    String rawContent, {
    List<AiPendingImage> images = const [],
  }) async {
    final content = rawContent.trim();
    if (content.isEmpty || content.length > 4000) return;

    final current = state.value;
    if (current == null || current.isBusy) return;

    final now = DateTime.now();
    final userTempId = 'local-user-${now.microsecondsSinceEpoch}';
    final assistantTempId = 'local-assistant-${now.microsecondsSinceEpoch}';
    final userMessage = AiMessage(
      id: userTempId,
      conversationId: conversationId,
      role: AiMessageRole.user,
      content: content,
      localImageBytes: images
          .map((image) => image.bytes)
          .toList(growable: false),
      imageUrls: images
          .map((image) => image.publicUrl)
          .whereType<String>()
          .where((url) => url.isNotEmpty)
          .toList(growable: false),
      createdAt: now,
    );
    final assistantMessage = AiMessage(
      id: assistantTempId,
      conversationId: conversationId,
      role: AiMessageRole.assistant,
      content: '',
      createdAt: now,
      isStreaming: true,
    );

    state = AsyncData(
      current.copyWith(
        messages: [...current.messages, userMessage, assistantMessage],
        status: AiChatStatus.sending,
        clearError: true,
        clearFailedContent: true,
      ),
    );

    final assistantBuffer = StringBuffer();
    var uploadedImages = images;
    try {
      uploadedImages = await _uploadImages(images);
      _updateMessage(
        userTempId,
        (message) => message.copyWith(
          imageUrls: uploadedImages
              .map((image) => image.publicUrl)
              .whereType<String>()
              .where((url) => url.isNotEmpty)
              .toList(growable: false),
        ),
      );
      final imageKeys = uploadedImages
          .map((image) => image.key)
          .whereType<String>()
          .where((key) => key.isNotEmpty)
          .toList(growable: false);

      await for (final event in _sendStreamWithAuth(content, imageKeys)) {
        switch (event) {
          case AiChunkEvent(:final text):
            assistantBuffer.write(text);
            _updateMessage(
              assistantTempId,
              (message) => message.copyWith(
                content: assistantBuffer.toString(),
                isStreaming: true,
                isError: false,
              ),
              status: AiChatStatus.streaming,
            );
          case AiDoneEvent(
            :final userMessageId,
            :final assistantMessageId,
            :final model,
            :final tokensInput,
            :final tokensOutput,
          ):
            _replaceMessageId(userTempId, userMessageId);
            _updateMessage(
              assistantTempId,
              (message) => message.copyWith(
                id: assistantMessageId,
                content: assistantBuffer.toString(),
                model: model,
                tokensInput: tokensInput,
                tokensOutput: tokensOutput,
                isStreaming: false,
                isError: false,
              ),
              status: AiChatStatus.idle,
            );
            await ref.read(aiConversationsProvider.notifier).refresh();
          case AiErrorEvent(:final message):
            final error = AiAssistantException(
              AiAssistantErrorType.unknown,
              message,
            );
            _markAssistantError(
              assistantTempId: assistantTempId,
              error: error,
              failedContent: content,
              failedImages: uploadedImages,
            );
          case AiUnknownEvent():
            break;
        }
      }
    } catch (error) {
      _markAssistantError(
        assistantTempId: assistantTempId,
        error: error,
        failedContent: content,
        failedImages: uploadedImages,
      );
    }
  }

  Future<List<AiPendingImage>> _uploadImages(
    List<AiPendingImage> images,
  ) async {
    if (images.isEmpty) return const [];
    final api = ref.read(aiAssistantApiProvider);
    final preparedImages = await Future.wait(
      images.map(_prepareImageForUpload),
    );
    final pending = preparedImages
        .where((image) => !image.isUploaded)
        .toList(growable: false);
    if (pending.isEmpty) return preparedImages;

    final uploads = await _authorizedRequest(
      (token) => api.presignUploads(
        accessToken: token,
        files: pending
            .map(
              (image) => AiUploadFileRequest(
                filename: image.filename,
                contentType: image.contentType,
                size: image.size,
              ),
            )
            .toList(growable: false),
      ),
    );

    if (uploads.length != pending.length) {
      throw const AiAssistantException(AiAssistantErrorType.unknown);
    }

    final uploadedById = <String, AiPendingImage>{};
    for (var i = 0; i < pending.length; i++) {
      final image = pending[i];
      final upload = uploads[i];
      await api.uploadImageBytes(
        upload: upload,
        bytes: image.bytes,
        contentType: image.contentType,
      );
      uploadedById[image.id] = image.copyWith(
        key: upload.key,
        publicUrl: upload.publicUrl,
      );
    }

    return [
      for (final image in preparedImages) uploadedById[image.id] ?? image,
    ];
  }

  Future<AiPendingImage> _prepareImageForUpload(AiPendingImage image) async {
    if (image.isUploaded) return image;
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
    return image.copyWith(
      filename: _jpegFilename(image.filename),
      contentType: 'image/jpeg',
      bytes: compressed,
    );
  }

  Future<T> _authorizedRequest<T>(
    Future<T> Function(String accessToken) request,
  ) async {
    final auth = ref.read(vendorAuthControllerProvider.notifier);
    final token = await auth.validAccessToken();
    if (token == null || token.isEmpty) {
      throw const AiAssistantException(AiAssistantErrorType.unauthorized);
    }

    try {
      return await request(token);
    } on AiAssistantException catch (error) {
      if (error.type != AiAssistantErrorType.unauthorized) rethrow;
      final refreshed = await auth.refresh();
      return request(refreshed.accessToken);
    }
  }

  Stream<AiStreamEvent> _sendStreamWithAuth(
    String content,
    List<String> imageKeys,
  ) async* {
    final api = ref.read(aiAssistantApiProvider);
    final auth = ref.read(vendorAuthControllerProvider.notifier);
    final token = await auth.validAccessToken();
    if (token == null || token.isEmpty) {
      throw const AiAssistantException(AiAssistantErrorType.unauthorized);
    }

    try {
      yield* api.sendMessageStream(
        accessToken: token,
        conversationId: conversationId,
        content: content,
        imageKeys: imageKeys,
      );
    } on AiAssistantException catch (error) {
      if (error.type != AiAssistantErrorType.unauthorized) rethrow;
      final refreshed = await auth.refresh();
      yield* api.sendMessageStream(
        accessToken: refreshed.accessToken,
        conversationId: conversationId,
        content: content,
        imageKeys: imageKeys,
      );
    }
  }

  void _replaceMessageId(String localId, String? persistedId) {
    if (persistedId == null || persistedId.isEmpty) return;
    _updateMessage(localId, (message) => message.copyWith(id: persistedId));
  }

  void _updateMessage(
    String messageId,
    AiMessage Function(AiMessage message) update, {
    AiChatStatus? status,
  }) {
    final current = state.value;
    if (current == null) return;
    state = AsyncData(
      current.copyWith(
        messages: current.messages
            .map(
              (message) => message.id == messageId ? update(message) : message,
            )
            .toList(growable: false),
        status: status,
      ),
    );
  }

  void _markAssistantError({
    required String assistantTempId,
    required Object error,
    required String failedContent,
    required List<AiPendingImage> failedImages,
  }) {
    final current = state.value;
    if (current == null) return;
    state = AsyncData(
      current.copyWith(
        messages: current.messages
            .map(
              (message) => message.id == assistantTempId
                  ? message.copyWith(isStreaming: false, isError: true)
                  : message,
            )
            .toList(growable: false),
        status: AiChatStatus.error,
        lastError: error,
        lastFailedContent: failedContent,
        lastFailedImages: failedImages,
      ),
    );
  }
}

String _jpegFilename(String filename) {
  final dot = filename.lastIndexOf('.');
  final basename = dot <= 0 ? filename : filename.substring(0, dot);
  return '$basename.jpg';
}

final aiChatProvider =
    AsyncNotifierProvider.family<AiChatController, AiChatState, String>(
      AiChatController.new,
    );
