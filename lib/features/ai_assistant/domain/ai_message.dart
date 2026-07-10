import 'dart:typed_data';

enum AiMessageRole {
  user,
  assistant;

  factory AiMessageRole.fromJson(Object? value) {
    return switch (value) {
      'USER' => AiMessageRole.user,
      'ASSISTANT' => AiMessageRole.assistant,
      _ => AiMessageRole.assistant,
    };
  }
}

/// Mensaje de una conversación del asistente IA.
class AiMessage {
  const AiMessage({
    required this.id,
    required this.conversationId,
    required this.role,
    required this.content,
    required this.createdAt,
    this.provider,
    this.model,
    this.tokensInput,
    this.tokensOutput,
    this.imageUrls = const [],
    this.localImageBytes = const [],
    this.isStreaming = false,
    this.isError = false,
  });

  factory AiMessage.fromJson(Map<String, dynamic> json) {
    return AiMessage(
      id: json['id'] as String? ?? '',
      conversationId: json['conversationId'] as String? ?? '',
      role: AiMessageRole.fromJson(json['role']),
      content: json['content'] as String? ?? '',
      provider: json['provider'] as String?,
      model: json['model'] as String?,
      tokensInput: json['tokensInput'] as int?,
      tokensOutput: json['tokensOutput'] as int?,
      imageUrls: _parseStringList(json['imageUrls']),
      createdAt: _parseDate(json['createdAt']),
    );
  }

  final String id;
  final String conversationId;
  final AiMessageRole role;
  final String content;
  final String? provider;
  final String? model;
  final int? tokensInput;
  final int? tokensOutput;
  final List<String> imageUrls;
  final List<Uint8List> localImageBytes;
  final DateTime createdAt;
  final bool isStreaming;
  final bool isError;

  AiMessage copyWith({
    String? id,
    String? conversationId,
    AiMessageRole? role,
    String? content,
    String? provider,
    String? model,
    int? tokensInput,
    int? tokensOutput,
    List<String>? imageUrls,
    List<Uint8List>? localImageBytes,
    DateTime? createdAt,
    bool? isStreaming,
    bool? isError,
  }) {
    return AiMessage(
      id: id ?? this.id,
      conversationId: conversationId ?? this.conversationId,
      role: role ?? this.role,
      content: content ?? this.content,
      provider: provider ?? this.provider,
      model: model ?? this.model,
      tokensInput: tokensInput ?? this.tokensInput,
      tokensOutput: tokensOutput ?? this.tokensOutput,
      imageUrls: imageUrls ?? this.imageUrls,
      localImageBytes: localImageBytes ?? this.localImageBytes,
      createdAt: createdAt ?? this.createdAt,
      isStreaming: isStreaming ?? this.isStreaming,
      isError: isError ?? this.isError,
    );
  }
}

/// Respuesta paginada del historial de mensajes.
class AiMessagesPage {
  const AiMessagesPage({
    required this.data,
    required this.total,
    required this.page,
    required this.limit,
    required this.totalPages,
  });

  factory AiMessagesPage.fromJson(Map<String, dynamic> json) {
    final meta = json['meta'];
    final rawData = json['data'];
    return AiMessagesPage(
      data: rawData is List
          ? rawData
                .whereType<Map<String, dynamic>>()
                .map(AiMessage.fromJson)
                .toList(growable: false)
          : const [],
      total: meta is Map<String, dynamic> ? meta['total'] as int? ?? 0 : 0,
      page: meta is Map<String, dynamic> ? meta['page'] as int? ?? 1 : 1,
      limit: meta is Map<String, dynamic> ? meta['limit'] as int? ?? 50 : 50,
      totalPages: meta is Map<String, dynamic>
          ? meta['totalPages'] as int? ?? 1
          : 1,
    );
  }

  final List<AiMessage> data;
  final int total;
  final int page;
  final int limit;
  final int totalPages;
}

DateTime _parseDate(Object? value) {
  if (value is String) {
    return DateTime.tryParse(value)?.toLocal() ?? DateTime.now();
  }
  return DateTime.now();
}

List<String> _parseStringList(Object? value) {
  if (value is! List) return const [];
  return value.whereType<String>().toList(growable: false);
}
