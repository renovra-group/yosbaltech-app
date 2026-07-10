import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../l10n/app_localizations.dart';
import '../../domain/chat_models.dart';
import 'chat_image_viewer.dart';
import 'chat_time_labels.dart';

/// Burbuja de mensaje estilo WhatsApp: propia a la derecha en azul de marca,
/// ajena a la izquierda en superficie oscura. Pie con hora y estado de envío
/// (reloj → check → doble check cyan al ser vista). Los mensajes fallidos
/// abren un menú de reintentar/descartar.
class ChatMessageBubble extends StatelessWidget {
  const ChatMessageBubble({
    super.key,
    required this.message,
    required this.isMine,
    required this.isSeen,
    this.animateEntry = false,
    this.onRetry,
    this.onDiscard,
  });

  final ChatMessage message;
  final bool isMine;

  /// `createdAt <= lastReadAt` del otro participante (solo aplica a los míos).
  final bool isSeen;

  /// Anima la entrada (fade + desplazamiento + escala) al insertarse.
  final bool animateEntry;

  final VoidCallback? onRetry;
  final VoidCallback? onDiscard;

  bool get _isFailed => message.status == ChatSendStatus.failed;

  @override
  Widget build(BuildContext context) {
    final bubble = _buildBubble(context);

    final aligned = Align(
      alignment: isMine ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.76,
        ),
        child: bubble,
      ),
    );

    if (!animateEntry) return aligned;

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) => Opacity(
        opacity: value,
        child: Transform.translate(
          offset: Offset(0, 14 * (1 - value)),
          child: Transform.scale(scale: 0.97 + 0.03 * value, child: child),
        ),
      ),
      child: aligned,
    );
  }

  Widget _buildBubble(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    final radius = BorderRadius.only(
      topLeft: const Radius.circular(18),
      topRight: const Radius.circular(18),
      bottomLeft: Radius.circular(isMine ? 18 : 6),
      bottomRight: Radius.circular(isMine ? 6 : 18),
    );

    return Material(
      color: isMine ? AppColors.primary : AppColors.darkSurface,
      borderRadius: radius,
      child: InkWell(
        borderRadius: radius,
        onTap: _isFailed ? () => _showFailedActions(context) : null,
        child: Container(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
          decoration: BoxDecoration(
            borderRadius: radius,
            border: isMine
                ? null
                : Border.all(color: AppColors.white.withValues(alpha: 0.06)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (message.hasImages) ...[
                _BubbleImages(message: message),
                if (message.content.isNotEmpty) const SizedBox(height: 8),
              ],
              if (message.content.isNotEmpty)
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    message.content,
                    style: textTheme.bodyMedium?.copyWith(
                      color: AppColors.white,
                      height: 1.35,
                    ),
                  ),
                ),
              const SizedBox(height: 4),
              _BubbleFooter(
                message: message,
                isMine: isMine,
                isSeen: isSeen,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showFailedActions(BuildContext context) async {
    final l10n = AppLocalizations.of(context)!;
    final action = await showModalBottomSheet<String>(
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
              leading: const Icon(Icons.refresh, color: AppColors.cyan),
              title: Text(
                l10n.chatRetry,
                style: const TextStyle(color: AppColors.white),
              ),
              onTap: () => Navigator.of(context).pop('retry'),
            ),
            ListTile(
              leading: const Icon(
                Icons.delete_outline,
                color: Color(0xFFEF4444),
              ),
              title: Text(
                l10n.chatDiscard,
                style: const TextStyle(color: AppColors.white),
              ),
              onTap: () => Navigator.of(context).pop('discard'),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );

    if (action == 'retry') onRetry?.call();
    if (action == 'discard') onDiscard?.call();
  }
}

/// Imágenes del mensaje: una grande o fila de 2-3 miniaturas cuadradas.
/// Las remotas abren el visor con Hero; las locales son previews en memoria.
class _BubbleImages extends StatelessWidget {
  const _BubbleImages({required this.message});

  final ChatMessage message;

  @override
  Widget build(BuildContext context) {
    final urls = message.imageUrls;
    final localBytes = message.localImageBytes;
    final count = urls.isNotEmpty ? urls.length : localBytes.length;
    if (count == 0) return const SizedBox.shrink();

    Widget imageAt(int index, {required double size}) {
      final Widget image;
      if (urls.isNotEmpty) {
        final url = urls[index];
        image = GestureDetector(
          onTap: () => showChatImageViewer(context, url),
          child: Hero(
            tag: 'chat-image-$url',
            child: Image.network(
              url,
              width: size,
              height: size,
              fit: BoxFit.cover,
              loadingBuilder: (context, child, progress) => progress == null
                  ? child
                  : Container(
                      width: size,
                      height: size,
                      color: AppColors.black.withValues(alpha: 0.25),
                      child: const Center(
                        child: SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(strokeWidth: 2.2),
                        ),
                      ),
                    ),
              errorBuilder: (_, _, _) => Container(
                width: size,
                height: size,
                color: AppColors.black.withValues(alpha: 0.25),
                child: const Icon(
                  Icons.broken_image_outlined,
                  color: AppColors.lightGray,
                ),
              ),
            ),
          ),
        );
      } else {
        image = Image.memory(
          localBytes[index],
          width: size,
          height: size,
          fit: BoxFit.cover,
        );
      }
      return ClipRRect(borderRadius: BorderRadius.circular(12), child: image);
    }

    if (count == 1) {
      final size = MediaQuery.sizeOf(context).width * 0.6;
      return imageAt(0, size: size);
    }

    final size = (MediaQuery.sizeOf(context).width * 0.76 - 24 - 8 * (count - 1)) /
        count;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < count; i++) ...[
          if (i > 0) const SizedBox(width: 8),
          imageAt(i, size: size),
        ],
      ],
    );
  }
}

/// Pie de la burbuja: hora + icono de estado para los mensajes propios.
class _BubbleFooter extends StatelessWidget {
  const _BubbleFooter({
    required this.message,
    required this.isMine,
    required this.isSeen,
  });

  final ChatMessage message;
  final bool isMine;
  final bool isSeen;

  @override
  Widget build(BuildContext context) {
    final color = isMine
        ? AppColors.white.withValues(alpha: 0.7)
        : AppColors.lightGray.withValues(alpha: 0.6);

    final (IconData, Color)? status = !isMine
        ? null
        : switch (message.status) {
            ChatSendStatus.sending => (Icons.schedule, color),
            ChatSendStatus.failed => (
              Icons.error_outline,
              const Color(0xFFFF8A80),
            ),
            ChatSendStatus.sent =>
              isSeen ? (Icons.done_all, AppColors.cyan) : (Icons.check, color),
          };

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          chatMessageTime(context, message.createdAt),
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
            color: color,
            fontSize: 10,
          ),
        ),
        if (status != null) ...[
          const SizedBox(width: 4),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            transitionBuilder: (child, animation) =>
                ScaleTransition(scale: animation, child: child),
            child: Icon(
              status.$1,
              key: ValueKey('${status.$1.codePoint}-${status.$2.toARGB32()}'),
              size: 14,
              color: status.$2,
            ),
          ),
        ],
      ],
    );
  }
}
