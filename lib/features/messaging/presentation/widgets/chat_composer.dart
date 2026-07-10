import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../l10n/app_localizations.dart';
import '../../domain/chat_upload.dart';

/// Composer del chat: campo píldora multilínea, adjuntar hasta 3 imágenes con
/// previews (quitar con animación) y botón de envío que aparece/desaparece
/// según haya contenido. Notifica el tecleo para el indicador de escritura.
class ChatComposer extends StatefulWidget {
  const ChatComposer({
    super.key,
    required this.enabled,
    required this.onSend,
    required this.onTyping,
    required this.onStopTyping,
  });

  /// Deshabilitado cuando el socket no está conectado.
  final bool enabled;

  /// Envía el contenido: texto y/o imágenes seleccionadas.
  final void Function(String content, List<ChatPendingImage> images) onSend;

  /// Se invoca en cada cambio de texto (el debounce vive en el provider).
  final VoidCallback onTyping;

  /// Se invoca al perder el foco o limpiar el campo.
  final VoidCallback onStopTyping;

  @override
  State<ChatComposer> createState() => _ChatComposerState();
}

class _ChatComposerState extends State<ChatComposer> {
  static const _maxImages = 3;
  static const _maxImageBytes = 10 * 1024 * 1024;

  final _textController = TextEditingController();
  final _focusNode = FocusNode();
  final _imagePicker = ImagePicker();
  final _pendingImages = <ChatPendingImage>[];

  bool get _hasContent =>
      _textController.text.trim().isNotEmpty || _pendingImages.isNotEmpty;

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(() {
      if (!_focusNode.hasFocus) widget.onStopTyping();
    });
  }

  @override
  void dispose() {
    _textController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _onTextChanged(String value) {
    setState(() {});
    if (value.trim().isNotEmpty) {
      widget.onTyping();
    } else {
      widget.onStopTyping();
    }
  }

  void _send() {
    if (!_hasContent || !widget.enabled) return;
    final content = _textController.text.trim();
    final images = List<ChatPendingImage>.from(_pendingImages);
    widget.onSend(content, images);
    setState(() {
      _textController.clear();
      _pendingImages.clear();
    });
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _showImageSourceSheet() async {
    final l10n = AppLocalizations.of(context)!;
    if (_pendingImages.length >= _maxImages) {
      _showSnackBar(l10n.aiChatImageLimit);
      return;
    }

    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: AppColors.darkSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 8),
            ListTile(
              leading: const Icon(
                Icons.photo_library_outlined,
                color: AppColors.cyan,
              ),
              title: Text(
                l10n.aiChatChooseGallery,
                style: const TextStyle(color: AppColors.white),
              ),
              onTap: () => Navigator.of(context).pop(ImageSource.gallery),
            ),
            ListTile(
              leading: const Icon(
                Icons.photo_camera_outlined,
                color: AppColors.cyan,
              ),
              title: Text(
                l10n.aiChatChooseCamera,
                style: const TextStyle(color: AppColors.white),
              ),
              onTap: () => Navigator.of(context).pop(ImageSource.camera),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (source == null || !mounted) return;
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
    if (picked == null || !mounted) return;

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
        ChatPendingImage(
          id: 'pending-${DateTime.now().microsecondsSinceEpoch}',
          filename: picked.name,
          contentType: contentType,
          bytes: bytes,
        ),
      );
    });
  }

  void _removeImage(String id) {
    setState(() => _pendingImages.removeWhere((image) => image.id == id));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
      decoration: BoxDecoration(
        color: AppColors.darkBackground,
        border: Border(
          top: BorderSide(color: AppColors.white.withValues(alpha: 0.06)),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedSize(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              alignment: Alignment.topCenter,
              child: _pendingImages.isEmpty
                  ? const SizedBox(width: double.infinity)
                  : Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        children: [
                          for (final image in _pendingImages) ...[
                            _ImagePreview(
                              key: ValueKey(image.id),
                              image: image,
                              onRemove: widget.enabled
                                  ? () => _removeImage(image.id)
                                  : null,
                              removeLabel: l10n.aiChatRemoveImage,
                            ),
                            const SizedBox(width: 8),
                          ],
                        ],
                      ),
                    ),
            ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                IconButton(
                  onPressed: widget.enabled ? _showImageSourceSheet : null,
                  tooltip: l10n.aiChatAttachImage,
                  icon: Icon(
                    Icons.add_photo_alternate_outlined,
                    color: widget.enabled
                        ? AppColors.cyan
                        : AppColors.lightGray.withValues(alpha: 0.4),
                  ),
                ),
                Expanded(
                  child: TextField(
                    controller: _textController,
                    focusNode: _focusNode,
                    enabled: widget.enabled,
                    onChanged: _onTextChanged,
                    minLines: 1,
                    maxLines: 5,
                    maxLength: 4000,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: InputDecoration(
                      hintText: l10n.chatMessageHint,
                      isDense: true,
                      counterText: '',
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                AnimatedScale(
                  scale: _hasContent && widget.enabled ? 1 : 0.75,
                  duration: const Duration(milliseconds: 180),
                  curve: Curves.easeOutBack,
                  child: AnimatedOpacity(
                    opacity: _hasContent && widget.enabled ? 1 : 0.45,
                    duration: const Duration(milliseconds: 180),
                    child: Material(
                      color: AppColors.primary,
                      shape: const CircleBorder(),
                      child: InkWell(
                        onTap: _send,
                        customBorder: const CircleBorder(),
                        child: const Padding(
                          padding: EdgeInsets.all(12),
                          child: Icon(
                            Icons.send_rounded,
                            color: AppColors.white,
                            size: 20,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Miniatura de una imagen pendiente con botón para quitarla.
class _ImagePreview extends StatelessWidget {
  const _ImagePreview({
    super.key,
    required this.image,
    required this.onRemove,
    required this.removeLabel,
  });

  final ChatPendingImage image;
  final VoidCallback? onRemove;
  final String removeLabel;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Image.memory(
            image.bytes,
            width: 64,
            height: 64,
            fit: BoxFit.cover,
          ),
        ),
        Positioned(
          top: -6,
          right: -6,
          child: Semantics(
            label: removeLabel,
            button: true,
            child: GestureDetector(
              onTap: onRemove,
              child: Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: AppColors.darkSurface,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: AppColors.white.withValues(alpha: 0.2),
                  ),
                ),
                child: const Icon(
                  Icons.close,
                  size: 13,
                  color: AppColors.white,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

String? _contentTypeForName(String name) {
  final lower = name.toLowerCase();
  if (lower.endsWith('.jpg') || lower.endsWith('.jpeg')) return 'image/jpeg';
  if (lower.endsWith('.png')) return 'image/png';
  if (lower.endsWith('.gif')) return 'image/gif';
  if (lower.endsWith('.webp')) return 'image/webp';
  return null;
}
