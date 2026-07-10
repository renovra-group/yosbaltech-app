/// Conversación del asistente IA asociada a la cuenta vendor autenticada.
class AiConversation {
  const AiConversation({
    required this.id,
    required this.title,
    required this.createdAt,
    required this.updatedAt,
    required this.messageCount,
  });

  factory AiConversation.fromJson(Map<String, dynamic> json) {
    final count = json['_count'];
    return AiConversation(
      id: json['id'] as String? ?? '',
      title: json['title'] as String?,
      createdAt: _parseDate(json['createdAt']),
      updatedAt: _parseDate(json['updatedAt']),
      messageCount: count is Map<String, dynamic>
          ? count['messages'] as int? ?? 0
          : 0,
    );
  }

  final String id;
  final String? title;
  final DateTime createdAt;
  final DateTime updatedAt;
  final int messageCount;
}

/// Respuesta paginada de conversaciones.
class AiConversationsPage {
  const AiConversationsPage({
    required this.data,
    required this.total,
    required this.page,
    required this.limit,
    required this.totalPages,
  });

  factory AiConversationsPage.fromJson(Map<String, dynamic> json) {
    final meta = json['meta'];
    final rawData = json['data'];
    return AiConversationsPage(
      data: rawData is List
          ? rawData
                .whereType<Map<String, dynamic>>()
                .map(AiConversation.fromJson)
                .toList(growable: false)
          : const [],
      total: meta is Map<String, dynamic> ? meta['total'] as int? ?? 0 : 0,
      page: meta is Map<String, dynamic> ? meta['page'] as int? ?? 1 : 1,
      limit: meta is Map<String, dynamic> ? meta['limit'] as int? ?? 20 : 20,
      totalPages: meta is Map<String, dynamic>
          ? meta['totalPages'] as int? ?? 1
          : 1,
    );
  }

  final List<AiConversation> data;
  final int total;
  final int page;
  final int limit;
  final int totalPages;

  bool get hasMore => page < totalPages;
}

DateTime _parseDate(Object? value) {
  if (value is String) {
    return DateTime.tryParse(value)?.toLocal() ?? DateTime.now();
  }
  return DateTime.now();
}
