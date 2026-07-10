// Modelos de dominio del chat 1:1 entre usuarios del tenant.
// Ver `CHAT-USERS-GUIDE.md` §1-2 (shapes REST) y §3 (payloads WebSocket).

import 'dart:typed_data';

/// Tipo de interlocutor del chat: usuario del tenant o vendor vinculado (§1).
enum ChatActorType {
  user,
  vendor;

  static ChatActorType fromJson(Object? value) =>
      value == 'vendor' ? ChatActorType.vendor : ChatActorType.user;

  String get asJson => this == ChatActorType.vendor ? 'vendor' : 'user';
}

/// Interlocutor del chat (`GET /chat/users` y `otherParticipant` de las
/// conversaciones). Puede ser un usuario del tenant o un vendor vinculado; el
/// campo [type] los distingue y [businessName] lleva la razón social del vendor
/// (§2.1). En el espejo de vendor el directorio solo devuelve usuarios (§2.6).
class ChatUser {
  const ChatUser({
    required this.id,
    required this.firstName,
    required this.lastName,
    required this.email,
    this.avatarUrl,
    this.isActive = true,
    this.type = ChatActorType.user,
    this.businessName,
  });

  factory ChatUser.fromJson(Map<String, dynamic> json) {
    return ChatUser(
      id: json['id'] as String? ?? '',
      firstName: json['firstName'] as String? ?? '',
      lastName: json['lastName'] as String? ?? '',
      email: json['email'] as String? ?? '',
      avatarUrl: json['avatarUrl'] as String?,
      isActive: json['isActive'] as bool? ?? true,
      type: ChatActorType.fromJson(json['type']),
      businessName: json['businessName'] as String?,
    );
  }

  final String id;
  final String firstName;
  final String lastName;
  final String email;
  final String? avatarUrl;
  final bool isActive;

  /// Tipo de interlocutor (`user` | `vendor`).
  final ChatActorType type;

  /// Razón social del vendor (null para usuarios).
  final String? businessName;

  /// Nombre completo para mostrar; cae al email si no hay nombre.
  String get displayName {
    final name = '$firstName $lastName'.trim();
    return name.isNotEmpty ? name : email;
  }

  /// Iniciales para el avatar (máximo dos letras).
  String get initials {
    final source = displayName.trim();
    if (source.isEmpty) return '?';
    final parts = source
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList(growable: false);
    if (parts.length == 1) {
      return parts.first.substring(0, 1).toUpperCase();
    }
    return (parts.first.substring(0, 1) + parts.last.substring(0, 1))
        .toUpperCase();
  }
}

/// Estado local de envío de un mensaje (no viene del backend).
enum ChatSendStatus {
  /// Mensaje optimista en tránsito, esperando el ack del socket.
  sending,

  /// Persistido por el backend (llegó por ack o `message:new`).
  sent,

  /// El ack falló o expiró: se puede reintentar o descartar.
  failed,
}

/// Mensaje de una conversación (`GET .../messages` y evento `message:new`).
///
/// Además de los campos del backend lleva estado local para la UI optimista:
/// [localId] identifica al mensaje antes de tener `id` real, [status] su fase
/// de envío y [localImageBytes] las previews de imágenes aún no subidas.
class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.conversationId,
    required this.senderId,
    required this.content,
    this.senderType = ChatActorType.user,
    this.imageUrls = const [],
    required this.createdAt,
    this.localId,
    this.status = ChatSendStatus.sent,
    this.localImageBytes = const [],
  });

  factory ChatMessage.fromJson(Map<String, dynamic> json) {
    final rawUrls = json['imageUrls'];
    return ChatMessage(
      id: json['id'] as String? ?? '',
      conversationId: json['conversationId'] as String? ?? '',
      senderId: json['senderId'] as String? ?? '',
      senderType: ChatActorType.fromJson(json['senderType']),
      content: json['content'] as String? ?? '',
      imageUrls: rawUrls is List
          ? rawUrls.whereType<String>().toList(growable: false)
          : const [],
      createdAt: parseChatDate(json['createdAt']),
    );
  }

  final String id;
  final String conversationId;
  final String senderId;

  /// Tipo del emisor (`user` | `vendor`, §3.2).
  final ChatActorType senderType;
  final String content;
  final List<String> imageUrls;
  final DateTime createdAt;

  /// Identificador local del mensaje optimista (null si vino del backend).
  final String? localId;

  /// Fase de envío local; los mensajes del backend siempre están [ChatSendStatus.sent].
  final ChatSendStatus status;

  /// Bytes de las imágenes adjuntas antes de subirse (previews locales).
  final List<Uint8List> localImageBytes;

  bool get hasImages => imageUrls.isNotEmpty || localImageBytes.isNotEmpty;

  ChatMessage copyWith({
    String? id,
    String? conversationId,
    String? senderId,
    ChatActorType? senderType,
    String? content,
    List<String>? imageUrls,
    DateTime? createdAt,
    String? localId,
    ChatSendStatus? status,
    List<Uint8List>? localImageBytes,
  }) {
    return ChatMessage(
      id: id ?? this.id,
      conversationId: conversationId ?? this.conversationId,
      senderId: senderId ?? this.senderId,
      senderType: senderType ?? this.senderType,
      content: content ?? this.content,
      imageUrls: imageUrls ?? this.imageUrls,
      createdAt: createdAt ?? this.createdAt,
      localId: localId ?? this.localId,
      status: status ?? this.status,
      localImageBytes: localImageBytes ?? this.localImageBytes,
    );
  }
}

/// Conversación 1:1 con otro usuario del tenant (`GET /chat/conversations`).
class ChatConversation {
  const ChatConversation({
    required this.id,
    required this.otherParticipant,
    this.lastMessage,
    this.unreadCount = 0,
    this.lastMessageAt,
    required this.createdAt,
  });

  factory ChatConversation.fromJson(Map<String, dynamic> json) {
    final rawLast = json['lastMessage'];
    final lastMessageAt = json['lastMessageAt'] as String?;
    return ChatConversation(
      id: json['id'] as String? ?? '',
      otherParticipant: ChatUser.fromJson(
        (json['otherParticipant'] as Map<String, dynamic>?) ?? const {},
      ),
      lastMessage: rawLast is Map<String, dynamic>
          ? ChatMessage.fromJson(rawLast)
          : null,
      unreadCount: (json['unreadCount'] as num?)?.toInt() ?? 0,
      lastMessageAt: lastMessageAt != null
          ? DateTime.tryParse(lastMessageAt)?.toLocal()
          : null,
      createdAt: parseChatDate(json['createdAt']),
    );
  }

  final String id;
  final ChatUser otherParticipant;
  final ChatMessage? lastMessage;
  final int unreadCount;
  final DateTime? lastMessageAt;
  final DateTime createdAt;

  ChatConversation copyWith({
    ChatUser? otherParticipant,
    ChatMessage? lastMessage,
    int? unreadCount,
    DateTime? lastMessageAt,
  }) {
    return ChatConversation(
      id: id,
      otherParticipant: otherParticipant ?? this.otherParticipant,
      lastMessage: lastMessage ?? this.lastMessage,
      unreadCount: unreadCount ?? this.unreadCount,
      lastMessageAt: lastMessageAt ?? this.lastMessageAt,
      createdAt: createdAt,
    );
  }
}

/// Metadatos de paginación estándar del backend (`meta` de las respuestas).
class ChatPageMeta {
  const ChatPageMeta({
    required this.total,
    required this.page,
    required this.limit,
    required this.totalPages,
  });

  factory ChatPageMeta.fromJson(Object? json) {
    if (json is! Map<String, dynamic>) {
      return const ChatPageMeta(total: 0, page: 1, limit: 20, totalPages: 1);
    }
    return ChatPageMeta(
      total: (json['total'] as num?)?.toInt() ?? 0,
      page: (json['page'] as num?)?.toInt() ?? 1,
      limit: (json['limit'] as num?)?.toInt() ?? 20,
      totalPages: (json['totalPages'] as num?)?.toInt() ?? 1,
    );
  }

  final int total;
  final int page;
  final int limit;
  final int totalPages;

  bool get hasMore => page < totalPages;
}

/// Página de usuarios del directorio (`GET /chat/users`).
class ChatUsersPage {
  const ChatUsersPage({required this.data, required this.meta});

  factory ChatUsersPage.fromJson(Map<String, dynamic> json) {
    final rawData = json['data'];
    return ChatUsersPage(
      data: rawData is List
          ? rawData
                .whereType<Map<String, dynamic>>()
                .map(ChatUser.fromJson)
                .toList(growable: false)
          : const [],
      meta: ChatPageMeta.fromJson(json['meta']),
    );
  }

  final List<ChatUser> data;
  final ChatPageMeta meta;
}

/// Página de conversaciones (`GET /chat/conversations`).
class ChatConversationsPage {
  const ChatConversationsPage({required this.data, required this.meta});

  factory ChatConversationsPage.fromJson(Map<String, dynamic> json) {
    final rawData = json['data'];
    return ChatConversationsPage(
      data: rawData is List
          ? rawData
                .whereType<Map<String, dynamic>>()
                .map(ChatConversation.fromJson)
                .toList(growable: false)
          : const [],
      meta: ChatPageMeta.fromJson(json['meta']),
    );
  }

  final List<ChatConversation> data;
  final ChatPageMeta meta;
}

/// Página de mensajes, más recientes primero (`GET .../messages`).
class ChatMessagesPage {
  const ChatMessagesPage({required this.data, required this.meta});

  factory ChatMessagesPage.fromJson(Map<String, dynamic> json) {
    final rawData = json['data'];
    return ChatMessagesPage(
      data: rawData is List
          ? rawData
                .whereType<Map<String, dynamic>>()
                .map(ChatMessage.fromJson)
                .toList(growable: false)
          : const [],
      meta: ChatPageMeta.fromJson(json['meta']),
    );
  }

  final List<ChatMessage> data;
  final ChatPageMeta meta;
}

/// Parsea fechas ISO del backend a hora local; cae a `DateTime.now()` si el
/// valor es inválido (mismo criterio defensivo que el resto de features).
DateTime parseChatDate(Object? value) {
  if (value is String) {
    return DateTime.tryParse(value)?.toLocal() ?? DateTime.now();
  }
  return DateTime.now();
}
