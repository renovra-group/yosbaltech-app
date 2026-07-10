import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../l10n/app_localizations.dart';
import '../../application/chat_session_provider.dart';
import '../../domain/chat_models.dart';
import 'chat_avatar.dart';
import 'chat_time_labels.dart';
import 'chat_unread_badge.dart';

/// Fila de conversación: avatar con presencia, nombre, último mensaje, hora
/// relativa y badge de no leídos. Evolución del tile mock original.
class ChatConversationTile extends ConsumerWidget {
  const ChatConversationTile({
    super.key,
    required this.conversation,
    required this.onTap,
  });

  final ChatConversation conversation;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final textTheme = Theme.of(context).textTheme;
    final other = conversation.otherParticipant;
    final isOnline = ref.watch(chatUserOnlineProvider(other.id));
    final hasUnread = conversation.unreadCount > 0;
    final lastMessage = conversation.lastMessage;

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
              ChatAvatar(
                user: other,
                isOnline: isOnline,
                heroTag: 'chat-avatar-${conversation.id}',
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      other.displayName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodyLarge?.copyWith(
                        color: AppColors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    _LastMessagePreview(
                      message: lastMessage,
                      emptyLabel: l10n.chatStartOfConversation,
                      photoLabel: l10n.chatPhotoLabel,
                      hasUnread: hasUnread,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    conversation.lastMessageAt != null
                        ? chatRelativeTime(context, conversation.lastMessageAt!)
                        : '',
                    style: textTheme.labelSmall?.copyWith(
                      color: hasUnread
                          ? AppColors.primary
                          : AppColors.lightGray.withValues(alpha: 0.6),
                      fontWeight: hasUnread ? FontWeight.w700 : null,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ChatUnreadBadge(count: conversation.unreadCount),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Vista previa del último mensaje: texto, o icono + "Foto" si solo trae
/// imágenes, o invitación a saludar si la conversación está vacía.
class _LastMessagePreview extends StatelessWidget {
  const _LastMessagePreview({
    required this.message,
    required this.emptyLabel,
    required this.photoLabel,
    required this.hasUnread,
  });

  final ChatMessage? message;
  final String emptyLabel;
  final String photoLabel;
  final bool hasUnread;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final style = textTheme.bodySmall?.copyWith(
      color: AppColors.lightGray.withValues(alpha: hasUnread ? 0.9 : 0.65),
      fontWeight: hasUnread ? FontWeight.w600 : FontWeight.normal,
    );

    final current = message;
    if (current == null) {
      return Text(
        emptyLabel,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: style?.copyWith(fontStyle: FontStyle.italic),
      );
    }

    if (current.content.isEmpty && current.imageUrls.isNotEmpty) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.photo_outlined,
            size: 14,
            color: AppColors.lightGray.withValues(alpha: 0.7),
          ),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              photoLabel,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: style,
            ),
          ),
        ],
      );
    }

    return Text(
      current.content,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: style,
    );
  }
}
