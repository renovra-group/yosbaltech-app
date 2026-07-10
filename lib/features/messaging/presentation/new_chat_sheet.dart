import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/ui/app_feedback.dart';
import '../../../l10n/app_localizations.dart';
import '../application/chat_conversations_provider.dart';
import '../application/chat_session_provider.dart';
import '../application/chat_users_provider.dart';
import '../domain/chat_models.dart';
import 'chat_error_messages.dart';
import 'widgets/chat_avatar.dart';

/// Abre el sheet de "nuevo chat" y devuelve la conversación elegida (o `null`
/// si se cierra sin elegir). El caller navega a la conversación.
Future<ChatConversation?> showNewChatSheet(BuildContext context) {
  return showModalBottomSheet<ChatConversation>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (context) => const NewChatSheet(),
  );
}

/// Sheet de búsqueda de usuarios del tenant para iniciar una conversación:
/// búsqueda con debounce, lista paginada y apertura find-or-create.
class NewChatSheet extends ConsumerStatefulWidget {
  const NewChatSheet({super.key});

  @override
  ConsumerState<NewChatSheet> createState() => _NewChatSheetState();
}

class _NewChatSheetState extends ConsumerState<NewChatSheet> {
  static const _searchDebounce = Duration(milliseconds: 350);
  static const _loadMoreThreshold = 200.0;

  Timer? _debounceTimer;

  /// Usuario cuya conversación se está abriendo (loader inline en su fila).
  String? _openingUserId;

  @override
  void dispose() {
    _debounceTimer?.cancel();
    super.dispose();
  }

  void _onQueryChanged(String query) {
    _debounceTimer?.cancel();
    _debounceTimer = Timer(_searchDebounce, () {
      ref.read(chatUsersProvider.notifier).setQuery(query);
    });
  }

  void _onScroll(ScrollMetrics metrics) {
    if (metrics.maxScrollExtent - metrics.pixels > _loadMoreThreshold) return;
    ref.read(chatUsersProvider.notifier).loadMore();
  }

  Future<void> _openChatWith(ChatUser user) async {
    if (_openingUserId != null) return;
    setState(() => _openingUserId = user.id);
    try {
      final conversation = await ref
          .read(chatConversationsProvider.notifier)
          .openWith(user.id);
      if (!mounted) return;
      Navigator.of(context).pop(conversation);
    } catch (error) {
      if (!mounted) return;
      setState(() => _openingUserId = null);
      await AppFeedback.error(
        context,
        message: chatErrorMessage(AppLocalizations.of(context)!, error),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final textTheme = Theme.of(context).textTheme;
    final users = ref.watch(chatUsersProvider);

    return DraggableScrollableSheet(
      initialChildSize: 0.85,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      expand: false,
      builder: (context, scrollController) {
        // Scroll infinito vía NotificationListener (no `addListener`, que en el
        // builder de DraggableScrollableSheet acumularía listeners en cada
        // rebuild y dispararía loadMore de más).
        return NotificationListener<ScrollNotification>(
          onNotification: (notification) {
            _onScroll(notification.metrics);
            return false;
          },
          child: Container(
            decoration: BoxDecoration(
              color: AppColors.darkSurface,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(28),
              ),
              border: Border.all(
                color: AppColors.white.withValues(alpha: 0.08),
              ),
            ),
            child: Column(
            children: [
              const SizedBox(height: 12),
              // Handle de arrastre.
              Container(
                width: 44,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.chatNewChat,
                      style: textTheme.titleLarge?.copyWith(
                        color: AppColors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      autofocus: true,
                      onChanged: _onQueryChanged,
                      textInputAction: TextInputAction.search,
                      decoration: InputDecoration(
                        hintText: l10n.chatSearchUsersHint,
                        prefixIcon: Icon(
                          Icons.search,
                          color: AppColors.lightGray.withValues(alpha: 0.6),
                        ),
                        isDense: true,
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],
                ),
              ),
              Expanded(
                child: users.when(
                  data: (state) {
                    if (state.users.isEmpty) {
                      return _EmptyUsers(message: l10n.chatNoUsersFound);
                    }
                    return ListView.separated(
                      controller: scrollController,
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      itemCount:
                          state.users.length +
                          (state.hasMore || state.isLoadingMore ? 1 : 0),
                      separatorBuilder: (_, _) => const SizedBox(height: 6),
                      itemBuilder: (context, index) {
                        if (index >= state.users.length) {
                          return const Padding(
                            padding: EdgeInsets.symmetric(vertical: 14),
                            child: Center(
                              child: SizedBox(
                                height: 22,
                                width: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.4,
                                ),
                              ),
                            ),
                          );
                        }
                        final user = state.users[index];
                        return _UserTile(
                          key: ValueKey(user.id),
                          user: user,
                          isOpening: _openingUserId == user.id,
                          enabled: _openingUserId == null,
                          onTap: () => _openChatWith(user),
                        );
                      },
                    );
                  },
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
                  error: (error, stack) => _EmptyUsers(
                    message: chatErrorMessage(l10n, error),
                    icon: Icons.cloud_off_outlined,
                    onRetry: () => ref.invalidate(chatUsersProvider),
                    retryLabel: l10n.vendorLinksRetryButton,
                  ),
                ),
              ),
            ],
            ),
          ),
        );
      },
    );
  }
}

/// Fila de usuario: avatar con presencia, nombre y email, loader al abrir.
class _UserTile extends ConsumerWidget {
  const _UserTile({
    super.key,
    required this.user,
    required this.isOpening,
    required this.enabled,
    required this.onTap,
  });

  final ChatUser user;
  final bool isOpening;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    final isOnline = ref.watch(chatUserOnlineProvider(user.id));

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
          child: Row(
            children: [
              ChatAvatar(user: user, radius: 20, isOnline: isOnline),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      user.displayName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodyLarge?.copyWith(
                        color: AppColors.white,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      user.email,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodySmall?.copyWith(
                        color: AppColors.lightGray.withValues(alpha: 0.6),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                child: isOpening
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2.2),
                      )
                    : Icon(
                        Icons.chevron_right,
                        color: AppColors.lightGray.withValues(alpha: 0.5),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyUsers extends StatelessWidget {
  const _EmptyUsers({
    required this.message,
    this.icon = Icons.person_search_outlined,
    this.onRetry,
    this.retryLabel,
  });

  final String message;
  final IconData icon;
  final VoidCallback? onRetry;
  final String? retryLabel;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 40, color: AppColors.lightGray.withValues(alpha: 0.6)),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: AppColors.lightGray.withValues(alpha: 0.8),
              ),
            ),
            if (onRetry != null && retryLabel != null) ...[
              const SizedBox(height: 14),
              FilledButton(onPressed: onRetry, child: Text(retryLabel!)),
            ],
          ],
        ),
      ),
    );
  }
}
