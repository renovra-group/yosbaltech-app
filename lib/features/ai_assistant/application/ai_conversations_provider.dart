import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/ai_assistant_api.dart';
import '../domain/ai_conversation.dart';
import 'ai_authorized_request.dart';

final aiAssistantApiProvider = Provider<AiAssistantApi>((ref) {
  final api = AiAssistantApi();
  ref.onDispose(api.dispose);
  return api;
});

class AiConversationsState {
  const AiConversationsState({
    required this.conversations,
    required this.page,
    required this.hasMore,
    this.isLoadingMore = false,
  });

  final List<AiConversation> conversations;
  final int page;
  final bool hasMore;
  final bool isLoadingMore;

  AiConversationsState copyWith({
    List<AiConversation>? conversations,
    int? page,
    bool? hasMore,
    bool? isLoadingMore,
  }) {
    return AiConversationsState(
      conversations: conversations ?? this.conversations,
      page: page ?? this.page,
      hasMore: hasMore ?? this.hasMore,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
    );
  }
}

class AiConversationsController extends AsyncNotifier<AiConversationsState> {
  static const _pageSize = 20;

  AiAssistantApi get _api => ref.read(aiAssistantApiProvider);

  @override
  Future<AiConversationsState> build() => _fetchPage(page: 1);

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = AsyncData(await _fetchPage(page: 1));
  }

  Future<void> loadMore() async {
    final current = state.value;
    if (current == null || !current.hasMore || current.isLoadingMore) return;

    state = AsyncData(current.copyWith(isLoadingMore: true));
    try {
      final next = await _fetchPage(page: current.page + 1);
      state = AsyncData(
        AiConversationsState(
          conversations: [...current.conversations, ...next.conversations],
          page: next.page,
          hasMore: next.hasMore,
        ),
      );
    } catch (error, stack) {
      state = AsyncData(current.copyWith(isLoadingMore: false));
      Error.throwWithStackTrace(error, stack);
    }
  }

  Future<AiConversation> createConversation({String? title}) async {
    final conversation = await authorizedAiRequest(
      ref,
      (token) => _api.createConversation(accessToken: token, title: title),
    );

    final current = state.value;
    if (current != null) {
      state = AsyncData(
        current.copyWith(
          conversations: [conversation, ...current.conversations],
        ),
      );
    } else {
      ref.invalidateSelf();
    }
    return conversation;
  }

  Future<void> deleteConversation(String conversationId) async {
    await authorizedAiRequest(
      ref,
      (token) => _api.deleteConversation(
        accessToken: token,
        conversationId: conversationId,
      ),
    );

    final current = state.value;
    if (current == null) return;
    state = AsyncData(
      current.copyWith(
        conversations: current.conversations
            .where((conversation) => conversation.id != conversationId)
            .toList(growable: false),
      ),
    );
  }

  Future<AiConversationsState> _fetchPage({required int page}) async {
    final response = await authorizedAiRequest(
      ref,
      (token) => _api.listConversations(
        accessToken: token,
        page: page,
        limit: _pageSize,
      ),
    );

    return AiConversationsState(
      conversations: response.data,
      page: response.page,
      hasMore: response.hasMore,
    );
  }
}

final aiConversationsProvider =
    AsyncNotifierProvider<AiConversationsController, AiConversationsState>(
      AiConversationsController.new,
    );
