import 'package:flutter/material.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:speech_to_text/speech_recognition_error.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/ui/app_feedback.dart';
import '../../../l10n/app_localizations.dart';
import '../application/ai_chat_provider.dart';
import '../domain/ai_assistant_exception.dart';
import '../domain/ai_conversation.dart';
import '../domain/ai_message.dart';
import '../domain/ai_upload.dart';

/// Conversación individual con el asistente IA de mantenimiento.
class AiChatScreen extends ConsumerStatefulWidget {
  const AiChatScreen({super.key, required this.conversation});

  final AiConversation conversation;

  @override
  ConsumerState<AiChatScreen> createState() => _AiChatScreenState();
}

class _AiChatScreenState extends ConsumerState<AiChatScreen> {
  static const _maxMessageLength = 4000;
  static const _maxImages = 3;
  static const _maxImageBytes = 10 * 1024 * 1024;
  late final TextEditingController _textController;
  late final ScrollController _scrollController;
  late final ImagePicker _imagePicker;
  late final SpeechToText _speech;
  final List<AiPendingImage> _pendingImages = [];
  bool _speechAvailable = false;
  bool _isListening = false;
  String _speechBaseText = '';

  @override
  void initState() {
    super.initState();
    _textController = TextEditingController();
    _scrollController = ScrollController();
    _imagePicker = ImagePicker();
    _speech = SpeechToText();
  }

  @override
  void dispose() {
    _speech.stop();
    _textController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final text = _textController.text.trim();
    if (text.isEmpty || text.length > _maxMessageLength) return;
    final images = List<AiPendingImage>.from(_pendingImages);
    _textController.clear();
    setState(_pendingImages.clear);
    await ref
        .read(aiChatProvider(widget.conversation.id).notifier)
        .sendMessage(text, images: images);
  }

  Future<void> _showImageSourceSheet() async {
    if (_pendingImages.length >= _maxImages) {
      _showSnackBar(AppLocalizations.of(context)!.aiChatImageLimit);
      return;
    }

    final l10n = AppLocalizations.of(context)!;
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => SafeArea(
        top: false,
        child: Container(
          margin: const EdgeInsets.all(12),
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
          decoration: BoxDecoration(
            color: AppColors.darkSurface,
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: AppColors.white.withValues(alpha: 0.08)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.lightGray.withValues(alpha: 0.32),
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: _ImageSourceOption(
                      icon: Icons.photo_library_outlined,
                      label: l10n.aiChatChooseGallery,
                      onTap: () =>
                          Navigator.of(context).pop(ImageSource.gallery),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _ImageSourceOption(
                      icon: Icons.photo_camera_outlined,
                      label: l10n.aiChatChooseCamera,
                      onTap: () =>
                          Navigator.of(context).pop(ImageSource.camera),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    if (source == null) return;
    await _pickImage(source);
  }

  Future<void> _pickImage(ImageSource source) async {
    final l10n = AppLocalizations.of(context)!;
    final picked = await _imagePicker.pickImage(
      source: source,
      imageQuality: 92,
      maxWidth: 2200,
      maxHeight: 2200,
    );
    if (picked == null) return;

    final bytes = await picked.readAsBytes();
    if (bytes.lengthInBytes > _maxImageBytes) {
      _showSnackBar(l10n.aiChatImageTooLarge);
      return;
    }

    final contentType = _contentTypeForName(picked.name);
    if (contentType == null) {
      _showSnackBar(l10n.aiChatImageUnsupported);
      return;
    }

    setState(() {
      _pendingImages.add(
        AiPendingImage(
          id: 'pending-${DateTime.now().microsecondsSinceEpoch}',
          filename: picked.name,
          contentType: contentType,
          bytes: bytes,
        ),
      );
    });
  }

  Future<void> _startListening() async {
    final l10n = AppLocalizations.of(context)!;
    final permission = await Permission.microphone.request();
    if (!permission.isGranted) {
      _showSnackBar(l10n.aiChatMicPermissionDenied);
      return;
    }

    if (!_speechAvailable) {
      _speechAvailable = await _speech.initialize(
        onError: _onSpeechError,
        onStatus: _onSpeechStatus,
      );
    }
    if (!_speechAvailable) {
      _showSnackBar(l10n.aiChatSpeechUnavailable);
      return;
    }

    _speechBaseText = _textController.text.trim();
    final localeId = await _bestSpeechLocaleId();
    setState(() => _isListening = true);
    await _speech.listen(
      onResult: _onSpeechResult,
      listenOptions: SpeechListenOptions(
        partialResults: true,
        onDevice: true,
        listenMode: ListenMode.dictation,
        localeId: localeId,
        listenFor: const Duration(minutes: 1),
        pauseFor: const Duration(seconds: 3),
      ),
    );
  }

  Future<void> _stopListening() async {
    await _speech.stop();
    if (mounted) setState(() => _isListening = false);
  }

  void _onSpeechResult(SpeechRecognitionResult result) {
    final words = result.recognizedWords.trim();
    if (words.isEmpty) return;
    final nextText = _speechBaseText.isEmpty
        ? words
        : '$_speechBaseText $words';
    _textController
      ..text = nextText
      ..selection = TextSelection.collapsed(offset: nextText.length);
  }

  void _onSpeechError(SpeechRecognitionError error) {
    if (!mounted) return;
    setState(() => _isListening = false);
    if (error.permanent) {
      _showSnackBar(AppLocalizations.of(context)!.aiChatSpeechUnavailable);
    }
  }

  void _onSpeechStatus(String status) {
    if (!mounted) return;
    if (status == 'done' || status == 'notListening') {
      setState(() => _isListening = false);
    }
  }

  Future<String?> _bestSpeechLocaleId() async {
    final languageCode = Localizations.localeOf(context).languageCode;
    final locales = await _speech.locales();
    for (final locale in locales) {
      if (locale.localeId.toLowerCase().startsWith(
        languageCode.toLowerCase(),
      )) {
        return locale.localeId;
      }
    }
    return null;
  }

  void _removePendingImage(String id) {
    setState(() => _pendingImages.removeWhere((image) => image.id == id));
  }

  void _showSnackBar(String message) {
    AppFeedback.warning(context, message: message);
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final title = _conversationTitle(
      widget.conversation,
      l10n.aiChatUntitledConversation,
    );
    final chat = ref.watch(aiChatProvider(widget.conversation.id));

    ref.listen(aiChatProvider(widget.conversation.id), (previous, next) {
      final previousMessages = previous?.value?.messages;
      final nextMessages = next.value?.messages;
      if (nextMessages == null || previousMessages == nextMessages) return;
      _scrollToBottom();
    });

    return Scaffold(
      backgroundColor: AppColors.darkBackground,
      appBar: AppBar(
        backgroundColor: AppColors.darkBackground,
        foregroundColor: AppColors.white,
        elevation: 0,
        title: Text(
          title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            _AiSafetyBanner(message: l10n.aiChatSafetyDisclaimer),
            Expanded(
              child: chat.when(
                data: (state) => _AiMessagesList(
                  controller: _scrollController,
                  state: state,
                  retryLabel: l10n.aiChatRetryMessage,
                  typingLabel: l10n.aiChatTyping,
                  errorLabel: _aiErrorMessage(l10n, state.lastError),
                  onPromptTap: (prompt) {
                    _textController.text = prompt;
                    _textController.selection = TextSelection.collapsed(
                      offset: prompt.length,
                    );
                  },
                  onRetry: () => ref
                      .read(aiChatProvider(widget.conversation.id).notifier)
                      .retryLastMessage(),
                ),
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (error, stack) => _AiChatLoadError(
                  message: _aiErrorMessage(l10n, error),
                  retryLabel: l10n.vendorLinksRetryButton,
                  onRetry: () =>
                      ref.invalidate(aiChatProvider(widget.conversation.id)),
                ),
              ),
            ),
            chat.maybeWhen(
              data: (state) => _AiInputBar(
                controller: _textController,
                enabled: !state.isBusy,
                maxLength: _maxMessageLength,
                pendingImages: _pendingImages,
                isListening: _isListening,
                hintText: l10n.aiChatInputHint,
                sendTooltip: l10n.aiChatSendMessage,
                attachTooltip: l10n.aiChatAttachImage,
                removeImageTooltip: l10n.aiChatRemoveImage,
                holdToTalkLabel: l10n.aiChatHoldToTalk,
                releaseToStopLabel: l10n.aiChatReleaseToStop,
                listeningLabel: l10n.aiChatListening,
                onSend: _send,
                onAttach: _showImageSourceSheet,
                onRemoveImage: _removePendingImage,
                onMicStart: _startListening,
                onMicEnd: _stopListening,
              ),
              orElse: () => _AiInputBar(
                controller: _textController,
                enabled: false,
                maxLength: _maxMessageLength,
                pendingImages: const [],
                isListening: false,
                hintText: l10n.aiChatInputHint,
                sendTooltip: l10n.aiChatSendMessage,
                attachTooltip: l10n.aiChatAttachImage,
                removeImageTooltip: l10n.aiChatRemoveImage,
                holdToTalkLabel: l10n.aiChatHoldToTalk,
                releaseToStopLabel: l10n.aiChatReleaseToStop,
                listeningLabel: l10n.aiChatListening,
                onSend: _send,
                onAttach: _showImageSourceSheet,
                onRemoveImage: _removePendingImage,
                onMicStart: _startListening,
                onMicEnd: _stopListening,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AiSafetyBanner extends StatelessWidget {
  const _AiSafetyBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.22)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.info_outline, color: AppColors.cyan, size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: AppColors.lightGray.withValues(alpha: 0.82),
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AiMessagesList extends StatelessWidget {
  const _AiMessagesList({
    required this.controller,
    required this.state,
    required this.retryLabel,
    required this.typingLabel,
    required this.errorLabel,
    required this.onPromptTap,
    required this.onRetry,
  });

  final ScrollController controller;
  final AiChatState state;
  final String retryLabel;
  final String typingLabel;
  final String errorLabel;
  final ValueChanged<String> onPromptTap;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    if (state.messages.isEmpty) {
      return _AiPromptSuggestions(onPromptTap: onPromptTap);
    }

    return ListView.builder(
      controller: controller,
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 18),
      itemCount: state.messages.length,
      itemBuilder: (context, index) {
        final message = state.messages[index];
        return _AiMessageBubble(
          key: ValueKey(message.id),
          message: message,
          retryLabel: retryLabel,
          typingLabel: typingLabel,
          errorLabel: errorLabel,
          onRetry: onRetry,
        );
      },
    );
  }
}

class _AiPromptSuggestions extends StatelessWidget {
  const _AiPromptSuggestions({required this.onPromptTap});

  final ValueChanged<String> onPromptTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final prompts = [
      l10n.aiChatPromptPaint,
      l10n.aiChatPromptMold,
      l10n.aiChatPromptResurfacing,
    ];

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 18),
      children: [
        Text(
          l10n.aiChatWelcomeTitle,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
            color: AppColors.white,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          l10n.aiChatWelcomeMessage,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: AppColors.lightGray.withValues(alpha: 0.72),
            height: 1.4,
          ),
        ),
        const SizedBox(height: 18),
        for (final prompt in prompts) ...[
          _AiPromptCard(prompt: prompt, onTap: () => onPromptTap(prompt)),
          const SizedBox(height: 10),
        ],
      ],
    );
  }
}

class _AiPromptCard extends StatelessWidget {
  const _AiPromptCard({required this.prompt, required this.onTap});

  final String prompt;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.darkSurface,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.white.withValues(alpha: 0.06)),
          ),
          child: Row(
            children: [
              const Icon(Icons.auto_awesome, color: AppColors.cyan, size: 18),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  prompt,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.lightGray,
                    height: 1.3,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AiMessageBubble extends StatelessWidget {
  const _AiMessageBubble({
    super.key,
    required this.message,
    required this.retryLabel,
    required this.typingLabel,
    required this.errorLabel,
    required this.onRetry,
  });

  final AiMessage message;
  final String retryLabel;
  final String typingLabel;
  final String errorLabel;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final isUser = message.role == AiMessageRole.user;
    final bubbleColor = isUser ? AppColors.primary : AppColors.darkSurface;
    final textColor = isUser ? AppColors.white : AppColors.lightGray;

    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.78,
        ),
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 5),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: message.isError
                ? AppColors.darkSurface.withValues(alpha: 0.86)
                : bubbleColor,
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(18),
              topRight: const Radius.circular(18),
              bottomLeft: Radius.circular(isUser ? 18 : 4),
              bottomRight: Radius.circular(isUser ? 4 : 18),
            ),
            border: Border.all(
              color: message.isError
                  ? Colors.redAccent.withValues(alpha: 0.45)
                  : AppColors.white.withValues(alpha: isUser ? 0 : 0.06),
            ),
          ),
          child: _AiBubbleContent(
            message: message,
            textColor: textColor,
            retryLabel: retryLabel,
            typingLabel: typingLabel,
            errorLabel: errorLabel,
            onRetry: onRetry,
          ),
        ),
      ),
    );
  }
}

class _AiBubbleContent extends StatelessWidget {
  const _AiBubbleContent({
    required this.message,
    required this.textColor,
    required this.retryLabel,
    required this.typingLabel,
    required this.errorLabel,
    required this.onRetry,
  });

  final AiMessage message;
  final Color textColor;
  final String retryLabel;
  final String typingLabel;
  final String errorLabel;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    if (message.isError) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            errorLabel,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Colors.redAccent.shade100,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh, size: 16),
            label: Text(retryLabel),
          ),
        ],
      );
    }

    if (message.isStreaming && message.content.isEmpty) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(
            height: 14,
            width: 14,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
          const SizedBox(width: 8),
          Text(
            typingLabel,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: AppColors.lightGray.withValues(alpha: 0.76),
            ),
          ),
        ],
      );
    }

    if (message.role == AiMessageRole.user) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (message.localImageBytes.isNotEmpty ||
              message.imageUrls.isNotEmpty)
            _MessageImageGrid(message: message),
          if (message.localImageBytes.isNotEmpty ||
              message.imageUrls.isNotEmpty)
            const SizedBox(height: 10),
          Text(
            message.content,
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: textColor, height: 1.35),
          ),
        ],
      );
    }

    return MarkdownBody(
      data: message.content,
      selectable: true,
      styleSheet: MarkdownStyleSheet.fromTheme(Theme.of(context)).copyWith(
        p: Theme.of(
          context,
        ).textTheme.bodyMedium?.copyWith(color: textColor, height: 1.35),
        listBullet: Theme.of(
          context,
        ).textTheme.bodyMedium?.copyWith(color: textColor),
        strong: const TextStyle(
          color: AppColors.white,
          fontWeight: FontWeight.w800,
        ),
        code: TextStyle(
          color: AppColors.cyan,
          backgroundColor: AppColors.black.withValues(alpha: 0.18),
        ),
      ),
    );
  }
}

class _MessageImageGrid extends StatelessWidget {
  const _MessageImageGrid({required this.message});

  final AiMessage message;

  @override
  Widget build(BuildContext context) {
    final localImages = message.localImageBytes;
    final remoteImages = localImages.isEmpty
        ? message.imageUrls
        : const <String>[];
    final count = localImages.isNotEmpty
        ? localImages.length
        : remoteImages.length;
    if (count == 0) return const SizedBox.shrink();

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (var i = 0; i < count; i++)
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: localImages.isNotEmpty
                ? Image.memory(
                    localImages[i],
                    width: 96,
                    height: 96,
                    fit: BoxFit.cover,
                  )
                : Image.network(
                    remoteImages[i],
                    width: 96,
                    height: 96,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => Container(
                      width: 96,
                      height: 96,
                      color: AppColors.black.withValues(alpha: 0.18),
                      alignment: Alignment.center,
                      child: const Icon(
                        Icons.broken_image_outlined,
                        color: AppColors.lightGray,
                      ),
                    ),
                  ),
          ),
      ],
    );
  }
}

class _AiInputBar extends StatefulWidget {
  const _AiInputBar({
    required this.controller,
    required this.enabled,
    required this.maxLength,
    required this.pendingImages,
    required this.isListening,
    required this.hintText,
    required this.sendTooltip,
    required this.attachTooltip,
    required this.removeImageTooltip,
    required this.holdToTalkLabel,
    required this.releaseToStopLabel,
    required this.listeningLabel,
    required this.onSend,
    required this.onAttach,
    required this.onRemoveImage,
    required this.onMicStart,
    required this.onMicEnd,
  });

  final TextEditingController controller;
  final bool enabled;
  final int maxLength;
  final List<AiPendingImage> pendingImages;
  final bool isListening;
  final String hintText;
  final String sendTooltip;
  final String attachTooltip;
  final String removeImageTooltip;
  final String holdToTalkLabel;
  final String releaseToStopLabel;
  final String listeningLabel;
  final VoidCallback onSend;
  final VoidCallback onAttach;
  final ValueChanged<String> onRemoveImage;
  final Future<void> Function() onMicStart;
  final Future<void> Function() onMicEnd;

  @override
  State<_AiInputBar> createState() => _AiInputBarState();
}

class _AiInputBarState extends State<_AiInputBar> {
  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onTextChanged);
  }

  @override
  void didUpdateWidget(covariant _AiInputBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller == widget.controller) return;
    oldWidget.controller.removeListener(_onTextChanged);
    widget.controller.addListener(_onTextChanged);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onTextChanged);
    super.dispose();
  }

  void _onTextChanged() => setState(() {});

  Future<void> _toggleListening() async {
    if (widget.isListening) {
      await widget.onMicEnd();
    } else {
      await widget.onMicStart();
    }
  }

  @override
  Widget build(BuildContext context) {
    final length = widget.controller.text.trim().length;
    final canSend = widget.enabled && length > 0 && length <= widget.maxLength;

    return Container(
      padding: EdgeInsets.fromLTRB(
        16,
        10,
        16,
        12 + MediaQuery.paddingOf(context).bottom,
      ),
      decoration: BoxDecoration(
        color: AppColors.darkBackground,
        border: Border(
          top: BorderSide(color: AppColors.white.withValues(alpha: 0.06)),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (widget.pendingImages.isNotEmpty) ...[
            _PendingImagesStrip(
              images: widget.pendingImages,
              removeTooltip: widget.removeImageTooltip,
              onRemove: widget.onRemoveImage,
            ),
            const SizedBox(height: 10),
          ],
          if (widget.isListening) ...[
            _ListeningIndicator(
              label: widget.listeningLabel,
              releaseLabel: widget.releaseToStopLabel,
            ),
            const SizedBox(height: 10),
          ],
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              _ComposerActionButton(
                tooltip: widget.attachTooltip,
                onPressed: widget.enabled ? widget.onAttach : null,
                icon: Icons.add_rounded,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Container(
                  constraints: const BoxConstraints(minHeight: 52),
                  decoration: BoxDecoration(
                    color: AppColors.darkSurface,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(
                      color: widget.isListening
                          ? Colors.redAccent.withValues(alpha: 0.45)
                          : AppColors.white.withValues(alpha: 0.08),
                    ),
                  ),
                  child: TextField(
                    controller: widget.controller,
                    enabled: widget.enabled,
                    minLines: 1,
                    maxLines: 5,
                    maxLength: widget.maxLength,
                    textInputAction: TextInputAction.newline,
                    style: const TextStyle(color: AppColors.white),
                    decoration: InputDecoration(
                      hintText: widget.hintText,
                      hintStyle: TextStyle(
                        color: AppColors.lightGray.withValues(alpha: 0.5),
                      ),
                      counterText: '$length/${widget.maxLength}',
                      counterStyle: TextStyle(
                        color: AppColors.lightGray.withValues(alpha: 0.45),
                      ),
                      contentPadding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
                      border: InputBorder.none,
                      suffixIcon: IconButton(
                        tooltip: widget.isListening
                            ? AppLocalizations.of(context)!.aiChatStopDictation
                            : AppLocalizations.of(
                                context,
                              )!.aiChatStartDictation,
                        onPressed: widget.enabled ? _toggleListening : null,
                        icon: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 180),
                          child: Icon(
                            widget.isListening
                                ? Icons.stop_rounded
                                : Icons.mic_none_rounded,
                            key: ValueKey(widget.isListening),
                            color: widget.isListening
                                ? Colors.redAccent.shade100
                                : AppColors.cyan,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filled(
                tooltip: widget.sendTooltip,
                onPressed: canSend ? widget.onSend : null,
                style: IconButton.styleFrom(
                  minimumSize: const Size(52, 52),
                  backgroundColor: AppColors.primary,
                  foregroundColor: AppColors.white,
                  disabledBackgroundColor: AppColors.darkSurface,
                  disabledForegroundColor: AppColors.lightGray.withValues(
                    alpha: 0.45,
                  ),
                ),
                icon: const Icon(Icons.arrow_upward_rounded),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ComposerActionButton extends StatelessWidget {
  const _ComposerActionButton({
    required this.tooltip,
    required this.onPressed,
    required this.icon,
  });

  final String tooltip;
  final VoidCallback? onPressed;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        label: tooltip,
        child: Material(
          color: AppColors.darkSurface,
          shape: const CircleBorder(),
          child: IconButton(
            onPressed: onPressed,
            constraints: const BoxConstraints.tightFor(width: 52, height: 52),
            style: IconButton.styleFrom(
              foregroundColor: AppColors.cyan,
              disabledForegroundColor: AppColors.lightGray.withValues(
                alpha: 0.35,
              ),
              shape: const CircleBorder(),
              side: BorderSide(color: AppColors.white.withValues(alpha: 0.08)),
            ),
            icon: Icon(icon, size: 26),
          ),
        ),
      ),
    );
  }
}

class _ImageSourceOption extends StatelessWidget {
  const _ImageSourceOption({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.primary.withValues(alpha: 0.1),
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: AppColors.cyan, size: 27),
              const SizedBox(height: 10),
              Text(
                label,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: AppColors.white,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PendingImagesStrip extends StatelessWidget {
  const _PendingImagesStrip({
    required this.images,
    required this.removeTooltip,
    required this.onRemove,
  });

  final List<AiPendingImage> images;
  final String removeTooltip;
  final ValueChanged<String> onRemove;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 72,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: images.length,
        separatorBuilder: (_, _) => const SizedBox(width: 10),
        itemBuilder: (context, index) {
          final image = images[index];
          return Stack(
            clipBehavior: Clip.none,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Image.memory(
                  image.bytes,
                  width: 72,
                  height: 72,
                  fit: BoxFit.cover,
                ),
              ),
              Positioned(
                top: -8,
                right: -8,
                child: Tooltip(
                  message: removeTooltip,
                  child: InkWell(
                    onTap: () => onRemove(image.id),
                    borderRadius: BorderRadius.circular(999),
                    child: Container(
                      width: 28,
                      height: 28,
                      decoration: const BoxDecoration(
                        color: AppColors.black,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.close,
                        color: AppColors.white,
                        size: 16,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _ListeningIndicator extends StatelessWidget {
  const _ListeningIndicator({required this.label, required this.releaseLabel});

  final String label;
  final String releaseLabel;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.redAccent.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.redAccent.withValues(alpha: 0.28)),
      ),
      child: Row(
        children: [
          const Icon(Icons.graphic_eq, color: Colors.redAccent, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              '$label · $releaseLabel',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: AppColors.lightGray,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AiChatLoadError extends StatelessWidget {
  const _AiChatLoadError({
    required this.message,
    required this.retryLabel,
    required this.onRetry,
  });

  final String message;
  final String retryLabel;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.warning_amber_rounded,
              size: 42,
              color: AppColors.cyan,
            ),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: AppColors.lightGray,
                height: 1.35,
              ),
            ),
            const SizedBox(height: 14),
            OutlinedButton(onPressed: onRetry, child: Text(retryLabel)),
          ],
        ),
      ),
    );
  }
}

String _conversationTitle(AiConversation conversation, String fallbackTitle) {
  final rawTitle = conversation.title?.trim();
  return rawTitle == null || rawTitle.isEmpty ? fallbackTitle : rawTitle;
}

String? _contentTypeForName(String name) {
  final lower = name.toLowerCase();
  if (lower.endsWith('.jpg') || lower.endsWith('.jpeg')) return 'image/jpeg';
  if (lower.endsWith('.png')) return 'image/png';
  if (lower.endsWith('.gif')) return 'image/gif';
  if (lower.endsWith('.webp')) return 'image/webp';
  return null;
}

String _aiErrorMessage(AppLocalizations l10n, Object? error) {
  if (error is AiAssistantException) {
    return switch (error.type) {
      AiAssistantErrorType.badRequest =>
        error.message ?? l10n.aiChatErrorInvalid,
      AiAssistantErrorType.unauthorized => l10n.errorSessionExpired,
      AiAssistantErrorType.forbidden => l10n.aiChatErrorForbidden,
      AiAssistantErrorType.notFound => l10n.aiChatErrorNotFound,
      AiAssistantErrorType.rateLimited => l10n.aiChatErrorRateLimited,
      AiAssistantErrorType.unavailable => l10n.aiChatErrorUnavailable,
      AiAssistantErrorType.network => l10n.errorNetwork,
      AiAssistantErrorType.unknown => error.message ?? l10n.errorUnknown,
    };
  }
  return l10n.errorUnknown;
}
