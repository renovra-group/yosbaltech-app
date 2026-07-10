import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../l10n/app_localizations.dart';
import '../application/chat_conversations_provider.dart';
import '../application/chat_session_provider.dart';
import '../domain/chat_models.dart';
import 'chat_error_messages.dart';
import 'new_chat_sheet.dart';
import 'widgets/chat_connection_banner.dart';
import 'widgets/chat_conversation_tile.dart';

/// Pestaña de mensajería del vendor: lista de conversaciones en vivo con
/// búsqueda y botón flotante para iniciar un chat nuevo.
///
/// Se usa como contenido embebido dentro del `Scaffold` de [HomeScreen], por
/// lo que no define su propio `Scaffold`.
class MessagingScreen extends ConsumerStatefulWidget {
  const MessagingScreen({super.key});

  @override
  ConsumerState<MessagingScreen> createState() => _MessagingScreenState();
}

class _MessagingScreenState extends ConsumerState<MessagingScreen> {
  static const _loadMoreThreshold = 240.0;
  static const _searchDebounce = Duration(milliseconds: 350);

  late final ScrollController _scrollController;
  late final TextEditingController _searchController;
  Timer? _searchDebounceTimer;

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController()..addListener(_onScroll);
    _searchController = TextEditingController();
  }

  @override
  void dispose() {
    _searchDebounceTimer?.cancel();
    _scrollController
      ..removeListener(_onScroll)
      ..dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final position = _scrollController.position;
    if (position.maxScrollExtent - position.pixels > _loadMoreThreshold) return;
    ref.read(chatConversationsProvider.notifier).loadMore();
  }

  void _onSearchChanged(String query) {
    _searchDebounceTimer?.cancel();
    _searchDebounceTimer = Timer(_searchDebounce, () {
      ref.read(chatConversationsProvider.notifier).search(query);
    });
  }

  void _openConversation(ChatConversation conversation) {
    FocusManager.instance.primaryFocus?.unfocus();
    context.push(AppRoutes.chat(conversation.id), extra: conversation);
  }

  Future<void> _startNewChat() async {
    final conversation = await showNewChatSheet(context);
    if (conversation == null || !mounted) return;
    _openConversation(conversation);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final conversations = ref.watch(chatConversationsProvider);
    final connectionStatus = ref.watch(
      chatSessionControllerProvider.select((session) => session.status),
    );
    // Sin empresa ACTIVE seleccionada el chat no aplica: se muestra un aviso
    // en vez de la lista y se oculta el botón de "nuevo chat".
    final noCompany = connectionStatus == ChatConnectionStatus.noCompany;

    return Stack(
      children: [
        SafeArea(
          bottom: false,
          child: RefreshIndicator(
            onRefresh: () =>
                ref.read(chatConversationsProvider.notifier).refresh(),
            child: conversations.when(
              skipLoadingOnRefresh: true,
              data: (state) => CustomScrollView(
                controller: _scrollController,
                physics: const AlwaysScrollableScrollPhysics(),
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                slivers: [
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                    sliver: SliverList.list(
                      children: [
                        _MessagingHeader(
                          title: l10n.messagingHeaderTitle,
                          subtitle: l10n.messagingHeaderSubtitle,
                        ),
                        ChatConnectionBanner(status: connectionStatus),
                        const SizedBox(height: 18),
                        if (!noCompany) ...[
                          _SearchField(
                            controller: _searchController,
                            hint: l10n.chatSearchConversationsHint,
                            onChanged: _onSearchChanged,
                          ),
                          const SizedBox(height: 18),
                        ],
                        if (noCompany)
                          _EmptyState(
                            title: l10n.chatNoCompanyTitle,
                            message: l10n.chatNoCompanyHint,
                          )
                        else if (state.conversations.isEmpty)
                          _EmptyState(
                            title: state.searchQuery.isEmpty
                                ? l10n.chatEmptyConversationsTitle
                                : l10n.chatNoResults,
                            message: state.searchQuery.isEmpty
                                ? l10n.chatEmptyConversationsHint
                                : null,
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
                          return ChatConversationTile(
                            key: ValueKey(conversation.id),
                            conversation: conversation,
                            onTap: () => _openConversation(conversation),
                          );
                        },
                      ),
                    ),
                  const SliverPadding(padding: EdgeInsets.only(bottom: 126)),
                ],
              ),
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, stack) => _ErrorState(
                message: chatErrorMessage(l10n, error),
                retryLabel: l10n.vendorLinksRetryButton,
                onRetry: () => ref.invalidate(chatConversationsProvider),
              ),
            ),
          ),
        ),
        if (!noCompany)
          Positioned(
            right: 20,
            bottom: 112,
            child: FloatingActionButton(
              heroTag: 'messaging_fab',
              onPressed: _startNewChat,
              tooltip: l10n.chatNewChat,
              backgroundColor: AppColors.primary,
              foregroundColor: AppColors.white,
              child: const Icon(Icons.add),
            ),
          ),
      ],
    );
  }
}

class _MessagingHeader extends StatelessWidget {
  const _MessagingHeader({required this.title, required this.subtitle});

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

/// Campo de búsqueda tipo píldora, coherente con el `inputDecorationTheme`.
class _SearchField extends StatelessWidget {
  const _SearchField({
    required this.controller,
    required this.hint,
    required this.onChanged,
  });

  final TextEditingController controller;
  final String hint;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      onChanged: onChanged,
      textInputAction: TextInputAction.search,
      decoration: InputDecoration(
        hintText: hint,
        prefixIcon: Icon(
          Icons.search,
          color: AppColors.lightGray.withValues(alpha: 0.6),
        ),
        isDense: true,
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.title, this.message});

  final String title;
  final String? message;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 40),
      decoration: BoxDecoration(
        color: AppColors.darkSurface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.white.withValues(alpha: 0.06)),
      ),
      child: Column(
        children: [
          Icon(
            Icons.forum_outlined,
            size: 44,
            color: AppColors.primary.withValues(alpha: 0.7),
          ),
          const SizedBox(height: 14),
          Text(
            title,
            textAlign: TextAlign.center,
            style: textTheme.bodyLarge?.copyWith(
              color: AppColors.white,
              fontWeight: FontWeight.w700,
            ),
          ),
          if (message != null) ...[
            const SizedBox(height: 8),
            Text(
              message!,
              textAlign: TextAlign.center,
              style: textTheme.bodySmall?.copyWith(
                color: AppColors.lightGray.withValues(alpha: 0.7),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({
    required this.message,
    required this.retryLabel,
    required this.onRetry,
  });

  final String message;
  final String retryLabel;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.cloud_off_outlined,
              size: 44,
              color: AppColors.lightGray,
            ),
            const SizedBox(height: 14),
            Text(
              message,
              textAlign: TextAlign.center,
              style: textTheme.bodyMedium?.copyWith(color: AppColors.white),
            ),
            const SizedBox(height: 16),
            FilledButton(onPressed: onRetry, child: Text(retryLabel)),
          ],
        ),
      ),
    );
  }
}
