// Directorio de usuarios del tenant para iniciar un chat nuevo
// (`GET /chat/users`, §2.1): búsqueda server-side + paginación. AutoDispose:
// cada apertura del sheet "nuevo chat" arranca limpia.

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/chat_exception.dart';
import '../domain/chat_models.dart';
import 'chat_authorized_request.dart';
import 'chat_conversations_provider.dart';
import 'chat_session_provider.dart';

class ChatUsersState {
  const ChatUsersState({
    required this.users,
    required this.page,
    required this.hasMore,
    this.isLoadingMore = false,
    this.query = '',
  });

  final List<ChatUser> users;
  final int page;
  final bool hasMore;
  final bool isLoadingMore;
  final String query;

  ChatUsersState copyWith({
    List<ChatUser>? users,
    int? page,
    bool? hasMore,
    bool? isLoadingMore,
    String? query,
  }) {
    return ChatUsersState(
      users: users ?? this.users,
      page: page ?? this.page,
      hasMore: hasMore ?? this.hasMore,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      query: query ?? this.query,
    );
  }
}

class ChatUsersController extends AsyncNotifier<ChatUsersState> {
  static const _pageSize = 20;

  @override
  Future<ChatUsersState> build() => _fetchPage(page: 1, query: '');

  /// Aplica la búsqueda (el debounce vive en la UI) y recarga.
  Future<void> setQuery(String query) async {
    final normalized = query.trim();
    if (normalized == (state.value?.query ?? '')) return;
    state = const AsyncLoading();
    state = AsyncData(await _fetchPage(page: 1, query: normalized));
  }

  Future<void> loadMore() async {
    final current = state.value;
    if (current == null || !current.hasMore || current.isLoadingMore) return;

    state = AsyncData(current.copyWith(isLoadingMore: true));
    try {
      final next = await _fetchPage(
        page: current.page + 1,
        query: current.query,
      );
      final knownIds = current.users.map((user) => user.id).toSet();
      state = AsyncData(
        current.copyWith(
          users: [
            ...current.users,
            ...next.users.where((user) => !knownIds.contains(user.id)),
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

  Future<ChatUsersState> _fetchPage({
    required int page,
    required String query,
  }) async {
    final subscriberId = ref.read(chatSubscriberIdProvider);
    if (subscriberId == null) {
      throw const ChatException(ChatErrorType.forbidden);
    }
    final api = ref.read(chatApiProvider);
    final response = await authorizedChatRequest(
      ref,
      (token) => api.listUsers(
        accessToken: token,
        subscriberId: subscriberId,
        page: page,
        limit: _pageSize,
        search: query.isEmpty ? null : query,
      ),
    );

    return ChatUsersState(
      users: response.data,
      page: response.meta.page,
      hasMore: response.meta.hasMore,
      query: query,
    );
  }
}

final chatUsersProvider =
    AsyncNotifierProvider.autoDispose<ChatUsersController, ChatUsersState>(
      ChatUsersController.new,
    );
