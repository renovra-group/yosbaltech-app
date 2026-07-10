import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../l10n/app_localizations.dart';
import '../application/chat_conversations_provider.dart';
import '../application/chat_room_provider.dart';
import '../application/chat_session_provider.dart';
import '../domain/chat_models.dart';
import 'chat_error_messages.dart';
import 'widgets/chat_avatar.dart';
import 'widgets/chat_composer.dart';
import 'widgets/chat_connection_banner.dart';
import 'widgets/chat_message_bubble.dart';
import 'widgets/chat_time_labels.dart';
import 'widgets/chat_typing_dots.dart';

/// Conversación 1:1 a pantalla completa: historial con scroll infinito,
/// burbujas con estado de envío y "visto", indicador de escritura, presencia
/// en vivo y composer con imágenes.
class ChatRoomScreen extends ConsumerStatefulWidget {
  const ChatRoomScreen({
    super.key,
    required this.conversationId,
    this.conversation,
  });

  final String conversationId;

  /// Conversación pasada como `extra` al navegar; si falta (deep link), se
  /// resuelve desde la lista de conversaciones.
  final ChatConversation? conversation;

  @override
  ConsumerState<ChatRoomScreen> createState() => _ChatRoomScreenState();
}

class _ChatRoomScreenState extends ConsumerState<ChatRoomScreen> {
  static const _loadMoreThreshold = 320.0;

  late final ScrollController _scrollController;

  /// Notifiers guardados en `initState`: usarlos en `dispose()` es seguro
  /// (no dependen del `ref` del widget, inseguro tras desmontar).
  late final ActiveConversationNotifier _activeConversation;
  late final ChatRoomController _room;

  /// Mensajes que ya animaron su entrada (para no re-animar al reconstruir).
  final _animatedKeys = <String>{};

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController()..addListener(_onScroll);
    _activeConversation = ref.read(activeConversationIdProvider.notifier);
    _room = ref.read(chatRoomProvider(widget.conversationId).notifier);
    // Los mensajes entrantes de esta conversación no suman al badge y se
    // marcan leídos mientras esté abierta.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _activeConversation.set(widget.conversationId);
    });
  }

  @override
  void dispose() {
    _activeConversation.clearIfActive(widget.conversationId);
    _room.stopTyping();
    _scrollController
      ..removeListener(_onScroll)
      ..dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final position = _scrollController.position;
    // Lista invertida: el historial antiguo queda hacia maxScrollExtent.
    if (position.maxScrollExtent - position.pixels > _loadMoreThreshold) {
      return;
    }
    ref.read(chatRoomProvider(widget.conversationId).notifier).loadOlder();
  }

  ChatConversation? _resolveConversation() {
    if (widget.conversation != null) return widget.conversation;
    final conversations = ref.watch(chatConversationsProvider).value;
    if (conversations == null) return null;
    for (final conversation in conversations.conversations) {
      if (conversation.id == widget.conversationId) return conversation;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final conversation = _resolveConversation();
    final room = ref.watch(chatRoomProvider(widget.conversationId));
    final session = ref.watch(chatSessionControllerProvider);
    final notifier = ref.read(chatRoomProvider(widget.conversationId).notifier);

    final other = conversation?.otherParticipant;
    final isOnline =
        other != null && session.onlineUserIds.contains(other.id);
    final otherIsTyping = room.value?.otherIsTyping ?? false;

    return Scaffold(
      backgroundColor: AppColors.darkBackground,
      appBar: _ChatRoomAppBar(
        conversation: conversation,
        isOnline: isOnline,
        isTyping: otherIsTyping,
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: ChatConnectionBanner(status: session.status),
          ),
          Expanded(
            child: room.when(
              data: (state) => _buildMessages(context, l10n, state, session),
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, stack) => _RoomErrorState(
                message: chatErrorMessage(l10n, error),
                backLabel: MaterialLocalizations.of(
                  context,
                ).backButtonTooltip,
                retryLabel: l10n.vendorLinksRetryButton,
                onRetry: () =>
                    ref.invalidate(chatRoomProvider(widget.conversationId)),
                onBack: () => context.pop(),
              ),
            ),
          ),
          ChatComposer(
            enabled: session.status == ChatConnectionStatus.connected,
            onSend: (content, images) {
              if (images.isNotEmpty) {
                notifier.sendImages(images, caption: content);
              } else {
                notifier.sendText(content);
              }
            },
            onTyping: notifier.notifyTyping,
            onStopTyping: notifier.stopTyping,
          ),
        ],
      ),
    );
  }

  Widget _buildMessages(
    BuildContext context,
    AppLocalizations l10n,
    ChatRoomState state,
    ChatSessionState session,
  ) {
    if (state.messages.isEmpty && !state.otherIsTyping) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 40),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.waving_hand_outlined,
                size: 42,
                color: AppColors.primary.withValues(alpha: 0.7),
              ),
              const SizedBox(height: 14),
              Text(
                l10n.chatStartOfConversation,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppColors.lightGray.withValues(alpha: 0.8),
                ),
              ),
            ],
          ),
        ),
      );
    }

    final selfUserId = session.selfUserId;
    // Item 0 virtual: burbuja de "escribiendo…" del otro participante.
    final typingSlot = state.otherIsTyping ? 1 : 0;
    final loaderSlot = state.hasMore || state.isLoadingMore ? 1 : 0;
    final itemCount = state.messages.length + typingSlot + loaderSlot;

    return ListView.builder(
      controller: _scrollController,
      reverse: true,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      itemCount: itemCount,
      itemBuilder: (context, index) {
        if (typingSlot == 1 && index == 0) {
          return const _TypingBubble();
        }

        final messageIndex = index - typingSlot;
        if (messageIndex >= state.messages.length) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: Center(
              child: SizedBox(
                height: 24,
                width: 24,
                child: CircularProgressIndicator(strokeWidth: 2.4),
              ),
            ),
          );
        }

        final message = state.messages[messageIndex];
        final isMine = selfUserId != null && message.senderId == selfUserId;
        final isSeen =
            isMine &&
            state.otherLastReadAt != null &&
            !message.createdAt.isAfter(state.otherLastReadAt!);

        final key = message.localId ?? message.id;
        final animate = messageIndex == 0 && !_animatedKeys.contains(key);
        _animatedKeys.add(key);

        // Separador de día entre este mensaje y el anterior (más antiguo).
        final older = messageIndex + 1 < state.messages.length
            ? state.messages[messageIndex + 1]
            : null;
        final needsSeparator =
            older == null ||
            chatNeedsDaySeparator(message.createdAt, older.createdAt);

        final notifier = ref.read(
          chatRoomProvider(widget.conversationId).notifier,
        );

        return Column(
          children: [
            if (needsSeparator)
              _DaySeparator(label: chatDayLabel(context, message.createdAt)),
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: ChatMessageBubble(
                key: ValueKey(key),
                message: message,
                isMine: isMine,
                isSeen: isSeen,
                animateEntry: animate,
                onRetry: message.localId != null
                    ? () => notifier.retry(message.localId!)
                    : null,
                onDiscard: message.localId != null
                    ? () => notifier.discard(message.localId!)
                    : null,
              ),
            ),
          ],
        );
      },
    );
  }
}

/// AppBar de la conversación: avatar con Hero, nombre y subtítulo animado
/// que alterna entre "escribiendo…", "En línea" o nada.
class _ChatRoomAppBar extends ConsumerWidget implements PreferredSizeWidget {
  const _ChatRoomAppBar({
    required this.conversation,
    required this.isOnline,
    required this.isTyping,
  });

  final ChatConversation? conversation;
  final bool isOnline;
  final bool isTyping;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight + 6);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final textTheme = Theme.of(context).textTheme;
    final other = conversation?.otherParticipant;

    final Widget subtitle;
    if (isTyping) {
      subtitle = Row(
        key: const ValueKey('typing'),
        mainAxisSize: MainAxisSize.min,
        children: [
          const ChatTypingDots(size: 4),
          const SizedBox(width: 6),
          Text(
            l10n.chatTyping,
            style: textTheme.labelSmall?.copyWith(color: AppColors.cyan),
          ),
        ],
      );
    } else if (isOnline) {
      subtitle = Text(
        l10n.chatOnline,
        key: const ValueKey('online'),
        style: textTheme.labelSmall?.copyWith(color: AppColors.success),
      );
    } else {
      subtitle = const SizedBox(key: ValueKey('offline'), height: 0);
    }

    return AppBar(
      backgroundColor: AppColors.darkBackground,
      elevation: 0,
      scrolledUnderElevation: 0,
      leadingWidth: 42,
      titleSpacing: 4,
      title: other == null
          ? const SizedBox.shrink()
          : Row(
              children: [
                ChatAvatar(
                  user: other,
                  radius: 19,
                  isOnline: isOnline,
                  heroTag: conversation != null
                      ? 'chat-avatar-${conversation!.id}'
                      : null,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        other.displayName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.titleMedium?.copyWith(
                          color: AppColors.white,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 220),
                        transitionBuilder: (child, animation) =>
                            FadeTransition(
                              opacity: animation,
                              child: SizeTransition(
                                sizeFactor: animation,
                                axisAlignment: -1,
                                child: child,
                              ),
                            ),
                        child: subtitle,
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}

/// Burbuja de puntos animados cuando el otro participante escribe.
class _TypingBubble extends StatelessWidget {
  const _TypingBubble();

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: AppColors.darkSurface,
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(18),
            topRight: Radius.circular(18),
            bottomLeft: Radius.circular(6),
            bottomRight: Radius.circular(18),
          ),
          border: Border.all(color: AppColors.white.withValues(alpha: 0.06)),
        ),
        child: const ChatTypingDots(),
      ),
    );
  }
}

/// Separador de día centrado ("Hoy", "Ayer", fecha completa).
class _DaySeparator extends StatelessWidget {
  const _DaySeparator({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
          decoration: BoxDecoration(
            color: AppColors.darkSurface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.white.withValues(alpha: 0.06)),
          ),
          child: Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: AppColors.lightGray.withValues(alpha: 0.75),
            ),
          ),
        ),
      ),
    );
  }
}

/// Estado de error de la room (404, sin permiso, red) con volver/reintentar.
class _RoomErrorState extends StatelessWidget {
  const _RoomErrorState({
    required this.message,
    required this.backLabel,
    required this.retryLabel,
    required this.onRetry,
    required this.onBack,
  });

  final String message;
  final String backLabel;
  final String retryLabel;
  final VoidCallback onRetry;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.chat_bubble_outline,
              size: 44,
              color: AppColors.lightGray,
            ),
            const SizedBox(height: 14),
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: AppColors.white),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                OutlinedButton(onPressed: onBack, child: Text(backLabel)),
                const SizedBox(width: 12),
                FilledButton(onPressed: onRetry, child: Text(retryLabel)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
