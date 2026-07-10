import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/ui/app_feedback.dart';
import '../../../l10n/app_localizations.dart';
import '../application/ai_conversations_provider.dart';
import '../domain/ai_assistant_exception.dart';
import '../domain/ai_conversation.dart';
import 'ai_chat_screen.dart';

/// Pestaña de conversaciones del asistente IA para el vendor.
class AiConversationsScreen extends ConsumerStatefulWidget {
  const AiConversationsScreen({super.key});

  @override
  ConsumerState<AiConversationsScreen> createState() =>
      _AiConversationsScreenState();
}

class _AiConversationsScreenState extends ConsumerState<AiConversationsScreen> {
  static const _loadMoreThreshold = 240.0;
  late final ScrollController _scrollController;
  bool _isCreating = false;

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController()..addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController
      ..removeListener(_onScroll)
      ..dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final position = _scrollController.position;
    if (position.maxScrollExtent - position.pixels > _loadMoreThreshold) return;
    ref.read(aiConversationsProvider.notifier).loadMore();
  }

  Future<void> _createConversation() async {
    if (_isCreating) return;
    setState(() => _isCreating = true);
    try {
      final conversation = await ref
          .read(aiConversationsProvider.notifier)
          .createConversation();
      if (!mounted) return;
      await _openConversation(conversation);
    } catch (error) {
      if (!mounted) return;
      await AppFeedback.error(
        context,
        message: _aiErrorMessage(AppLocalizations.of(context)!, error),
      );
    } finally {
      if (mounted) setState(() => _isCreating = false);
    }
  }

  Future<void> _openConversation(AiConversation conversation) {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => AiChatScreen(conversation: conversation),
      ),
    );
  }

  Future<void> _confirmDelete(AiConversation conversation) async {
    final l10n = AppLocalizations.of(context)!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.aiChatDeleteConversationTitle),
        content: Text(l10n.aiChatDeleteConversationMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.vendorLinksCancelButton),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.vendorProfileDeleteButton),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      await ref
          .read(aiConversationsProvider.notifier)
          .deleteConversation(conversation.id);
      if (mounted) {
        await AppFeedback.success(
          context,
          message: l10n.aiChatConversationDeleted,
        );
      }
    } catch (error) {
      if (mounted) {
        await AppFeedback.error(
          context,
          message: _aiErrorMessage(l10n, error),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final conversations = ref.watch(aiConversationsProvider);

    return Stack(
      children: [
        SafeArea(
          bottom: false,
          child: RefreshIndicator(
            onRefresh: () =>
                ref.read(aiConversationsProvider.notifier).refresh(),
            child: conversations.when(
              skipLoadingOnRefresh: true,
              data: (state) => CustomScrollView(
                controller: _scrollController,
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                    sliver: SliverList.list(
                      children: [
                        _AiConversationsHeader(
                          title: l10n.aiChatConversationsTitle,
                          subtitle: l10n.aiChatConversationsSubtitle,
                        ),
                        const SizedBox(height: 24),
                        if (state.conversations.isEmpty)
                          _AiEmptyState(
                            title: l10n.aiChatEmptyTitle,
                            message: l10n.aiChatEmptyMessage,
                          ),
                      ],
                    ),
                  ),
                  if (state.conversations.isNotEmpty)
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
                      sliver: SliverList.separated(
                        itemCount:
                            state.conversations.length +
                            (state.hasMore || state.isLoadingMore ? 1 : 0),
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (context, index) {
                          if (index >= state.conversations.length) {
                            return const Padding(
                              padding: EdgeInsets.symmetric(vertical: 16),
                              child: Center(
                                child: SizedBox(
                                  height: 24,
                                  width: 24,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.4,
                                  ),
                                ),
                              ),
                            );
                          }

                          final conversation = state.conversations[index];
                          return _AiConversationTile(
                            key: ValueKey(conversation.id),
                            conversation: conversation,
                            fallbackTitle: l10n.aiChatUntitledConversation,
                            dateLabel: _formatDate(
                              context,
                              conversation.updatedAt,
                            ),
                            messageCountLabel: l10n.aiChatMessageCount(
                              conversation.messageCount,
                            ),
                            onTap: () => _openConversation(conversation),
                            onDelete: () => _confirmDelete(conversation),
                          );
                        },
                      ),
                    ),
                  const SliverPadding(padding: EdgeInsets.only(bottom: 126)),
                ],
              ),
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, stack) => _AiErrorState(
                message: _aiErrorMessage(l10n, error),
                retryLabel: l10n.vendorLinksRetryButton,
                onRetry: () => ref.invalidate(aiConversationsProvider),
              ),
            ),
          ),
        ),
        Positioned(
          right: 20,
          bottom: 112,
          child: FloatingActionButton.extended(
            heroTag: 'ai_conversations_fab',
            onPressed: _isCreating ? null : _createConversation,
            backgroundColor: AppColors.primary,
            foregroundColor: AppColors.white,
            icon: _isCreating
                ? const SizedBox(
                    height: 18,
                    width: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.2,
                      color: AppColors.white,
                    ),
                  )
                : const Icon(Icons.add_comment_outlined),
            label: Text(l10n.aiChatNewConversation),
          ),
        ),
      ],
    );
  }
}

class _AiConversationsHeader extends StatelessWidget {
  const _AiConversationsHeader({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: textTheme.headlineSmall?.copyWith(
            color: AppColors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          subtitle,
          style: textTheme.bodySmall?.copyWith(
            color: AppColors.lightGray.withValues(alpha: 0.7),
          ),
        ),
      ],
    );
  }
}

class _AiConversationTile extends StatelessWidget {
  const _AiConversationTile({
    super.key,
    required this.conversation,
    required this.fallbackTitle,
    required this.dateLabel,
    required this.messageCountLabel,
    required this.onTap,
    required this.onDelete,
  });

  final AiConversation conversation;
  final String fallbackTitle;
  final String dateLabel;
  final String messageCountLabel;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final rawTitle = conversation.title?.trim();
    final title = rawTitle == null || rawTitle.isEmpty
        ? fallbackTitle
        : rawTitle;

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
              CircleAvatar(
                radius: 22,
                backgroundColor: AppColors.primary.withValues(alpha: 0.18),
                child: const Icon(
                  Icons.smart_toy_outlined,
                  color: AppColors.primary,
                  size: 22,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodyLarge?.copyWith(
                        color: AppColors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      messageCountLabel,
                      style: textTheme.bodySmall?.copyWith(
                        color: AppColors.lightGray.withValues(alpha: 0.65),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    dateLabel,
                    style: textTheme.labelSmall?.copyWith(
                      color: AppColors.lightGray.withValues(alpha: 0.6),
                    ),
                  ),
                  const SizedBox(height: 6),
                  IconButton(
                    tooltip: AppLocalizations.of(
                      context,
                    )!.aiChatDeleteConversationTitle,
                    visualDensity: VisualDensity.compact,
                    onPressed: onDelete,
                    icon: Icon(
                      Icons.delete_outline,
                      color: AppColors.lightGray.withValues(alpha: 0.62),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AiEmptyState extends StatelessWidget {
  const _AiEmptyState({required this.title, required this.message});

  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: AppColors.darkSurface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.white.withValues(alpha: 0.06)),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.construction_outlined,
            color: AppColors.cyan,
            size: 36,
          ),
          const SizedBox(height: 12),
          Text(
            title,
            textAlign: TextAlign.center,
            style: textTheme.titleMedium?.copyWith(
              color: AppColors.white,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            message,
            textAlign: TextAlign.center,
            style: textTheme.bodySmall?.copyWith(
              color: AppColors.lightGray.withValues(alpha: 0.72),
              height: 1.35,
            ),
          ),
        ],
      ),
    );
  }
}

class _AiErrorState extends StatelessWidget {
  const _AiErrorState({
    required this.message,
    required this.retryLabel,
    required this.onRetry,
  });

  final String message;
  final String retryLabel;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: AppColors.darkSurface,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: AppColors.white.withValues(alpha: 0.08),
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(20),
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
          ),
        ),
      ),
    );
  }
}

String _formatDate(BuildContext context, DateTime date) {
  final locale = Localizations.localeOf(context).toLanguageTag();
  return DateFormat.MMMd(locale).add_jm().format(date);
}

String _aiErrorMessage(AppLocalizations l10n, Object error) {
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
