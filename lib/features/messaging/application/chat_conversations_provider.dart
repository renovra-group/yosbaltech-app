// Lista de conversaciones del chat: paginación, búsqueda, contador de no
// leídos y reacción en vivo a los mensajes entrantes del socket.

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/chat_api.dart';
import '../domain/chat_exception.dart';
import '../domain/chat_models.dart';
import 'chat_authorized_request.dart';
import 'chat_session_provider.dart';

final chatApiProvider = Provider<ChatApi>((ref) {
  final api = ChatApi();
  ref.onDispose(api.dispose);
  return api;
});

/// Conversación actualmente abierta en pantalla (la room la setea al entrar
/// y la limpia al salir): sus mensajes entrantes no suman al badge.
class ActiveConversationNotifier extends Notifier<String?> {
  @override
  String? build() => null;

  void set(String? conversationId) => state = conversationId;

  /// Limpia el activo solo si sigue siendo [conversationId]. Útil en
  /// `State.dispose()`: evita leer el valor con el `ref` del widget (inseguro
  /// tras desmontar) y no pisa la conversación si otra ya tomó el foco.
  void clearIfActive(String conversationId) {
    if (state == conversationId) state = null;
  }
}

final activeConversationIdProvider =
    NotifierProvider<ActiveConversationNotifier, String?>(
      ActiveConversationNotifier.new,
    );

class ChatConversationsState {
  const ChatConversationsState({
    required this.conversations,
    required this.page,
    required this.hasMore,
    this.isLoadingMore = false,
    this.searchQuery = '',
  });

  final List<ChatConversation> conversations;
  final int page;
  final bool hasMore;
  final bool isLoadingMore;

  /// Filtro activo sobre el otro participante (server-side).
  final String searchQuery;

  ChatConversationsState copyWith({
    List<ChatConversation>? conversations,
    int? page,
    bool? hasMore,
    bool? isLoadingMore,
    String? searchQuery,
  }) {
    return ChatConversationsState(
      conversations: conversations ?? this.conversations,
      page: page ?? this.page,
      hasMore: hasMore ?? this.hasMore,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      searchQuery: searchQuery ?? this.searchQuery,
    );
  }
}

class ChatConversationsController
    extends AsyncNotifier<ChatConversationsState> {
  static const _pageSize = 20;

  ChatApi get _api => ref.read(chatApiProvider);

  String? get _subscriberId => ref.read(chatSubscriberIdProvider);

  @override
  Future<ChatConversationsState> build() {
    // Arranca la sesión de socket (provider no-autodispose: queda viva) y
    // reacciona a sus eventos sin depender de su estado (evita rebuilds por
    // presencia).
    ref.read(chatSessionControllerProvider);
    ref.listen(chatEventsProvider, (_, event) {
      switch (event) {
        case ChatMessageNewEvent(:final message):
          _applyIncomingMessage(message);
        case ChatReconnectedEvent():
          ref.invalidateSelf();
        default:
          break;
      }
    });

    // Recarga al cambiar de empresa; sin empresa ACTIVE no hay lista que traer.
    final subscriberId = ref.watch(chatSubscriberIdProvider);
    if (subscriberId == null) {
      return Future.value(
        const ChatConversationsState(
          conversations: [],
          page: 0,
          hasMore: false,
        ),
      );
    }

    return _fetchPage(subscriberId, page: 1, search: '');
  }

  Future<void> refresh() async {
    final subscriberId = _subscriberId;
    if (subscriberId == null) return;
    final search = state.value?.searchQuery ?? '';
    state = const AsyncLoading();
    state = AsyncData(await _fetchPage(subscriberId, page: 1, search: search));
  }

  /// Aplica un filtro de búsqueda (server-side) y recarga la primera página.
  Future<void> search(String query) async {
    final subscriberId = _subscriberId;
    if (subscriberId == null) return;
    final normalized = query.trim();
    if (normalized == (state.value?.searchQuery ?? '')) return;
    state = const AsyncLoading();
    state = AsyncData(
      await _fetchPage(subscriberId, page: 1, search: normalized),
    );
  }

  Future<void> loadMore() async {
    final subscriberId = _subscriberId;
    final current = state.value;
    if (subscriberId == null ||
        current == null ||
        !current.hasMore ||
        current.isLoadingMore) {
      return;
    }

    state = AsyncData(current.copyWith(isLoadingMore: true));
    try {
      final next = await _fetchPage(
        subscriberId,
        page: current.page + 1,
        search: current.searchQuery,
      );
      final knownIds = current.conversations
          .map((conversation) => conversation.id)
          .toSet();
      state = AsyncData(
        current.copyWith(
          conversations: [
            ...current.conversations,
            ...next.conversations.where((c) => !knownIds.contains(c.id)),
          ],
          page: next.page,
          hasMore: next.hasMore,
          isLoadingMore: false,
        ),
      );
    } catch (error, stack) {
      state = AsyncData(current.copyWith(isLoadingMore: false));
      Error.throwWithStackTrace(error, stack);
    }
  }

  /// Abre (o recupera) la conversación con [userId] y la incorpora a la
  /// lista. Es el punto de entrada del flujo "nuevo chat".
  Future<ChatConversation> openWith(String userId) async {
    final subscriberId = _subscriberId;
    if (subscriberId == null) {
      throw const ChatException(ChatErrorType.forbidden);
    }
    final conversation = await authorizedChatRequest(
      ref,
      (token) => _api.findOrCreateConversation(
        accessToken: token,
        subscriberId: subscriberId,
        userId: userId,
      ),
    );

    final current = state.value;
    if (current != null &&
        !current.conversations.any((c) => c.id == conversation.id)) {
      state = AsyncData(
        current.copyWith(
          conversations: [conversation, ...current.conversations],
        ),
      );
    }
    return conversation;
  }

  /// Badge local a cero tras confirmar la lectura (`messages:read` ack).
  void markConversationRead(String conversationId) {
    final current = state.value;
    if (current == null) return;
    state = AsyncData(
      current.copyWith(
        conversations: current.conversations
            .map(
              (conversation) => conversation.id == conversationId
                  ? conversation.copyWith(unreadCount: 0)
                  : conversation,
            )
            .toList(growable: false),
      ),
    );
  }

  /// Upsert de la conversación al tope de la lista con el mensaje entrante.
  /// El badge solo crece si el mensaje es ajeno y su conversación no está
  /// abierta en pantalla (§3.4).
  void _applyIncomingMessage(ChatMessage message) {
    final current = state.value;
    if (current == null) return;

    final selfUserId = ref.read(chatSessionControllerProvider).selfUserId;
    final isMine = selfUserId != null && message.senderId == selfUserId;
    final isActive =
        ref.read(activeConversationIdProvider) == message.conversationId;

    final index = current.conversations.indexWhere(
      (conversation) => conversation.id == message.conversationId,
    );
    if (index == -1) {
      // Conversación desconocida (nueva o fuera de las páginas cargadas):
      // se recarga la lista, salvo que haya un filtro activo que podría
      // excluirla igualmente.
      if (current.searchQuery.isEmpty) ref.invalidateSelf();
      return;
    }

    final conversation = current.conversations[index];
    final updated = conversation.copyWith(
      lastMessage: message,
      lastMessageAt: message.createdAt,
      unreadCount: isMine || isActive
          ? conversation.unreadCount
          : conversation.unreadCount + 1,
    );

    state = AsyncData(
      current.copyWith(
        conversations: [
          updated,
          ...current.conversations.where((c) => c.id != updated.id),
        ],
      ),
    );
  }

  Future<ChatConversationsState> _fetchPage(
    String subscriberId, {
    required int page,
    required String search,
  }) async {
    final response = await authorizedChatRequest(
      ref,
      (token) => _api.listConversations(
        accessToken: token,
        subscriberId: subscriberId,
        page: page,
        limit: _pageSize,
        search: search.isEmpty ? null : search,
      ),
    );

    return ChatConversationsState(
      conversations: response.data,
      page: response.meta.page,
      hasMore: response.meta.hasMore,
      searchQuery: search,
    );
  }
}

final chatConversationsProvider =
    AsyncNotifierProvider<ChatConversationsController, ChatConversationsState>(
      ChatConversationsController.new,
    );

/// Total de mensajes no leídos de todas las conversaciones cargadas: badge
/// del icono de mensajes en el navbar.
final chatTotalUnreadProvider = Provider<int>((ref) {
  final state = ref.watch(chatConversationsProvider).value;
  if (state == null) return 0;
  return state.conversations.fold(
    0,
    (total, conversation) => total + conversation.unreadCount,
  );
});
