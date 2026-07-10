// Cliente REST del chat, en el espejo para vendors
// `/vendor/tenants/:subscriberId/chat/*` (CHAT-USERS-GUIDE.md §2.6). Autenticado
// con el JWT de vendor y scoped a la empresa con link ACTIVE. Ver §2: historial
// y listados por REST; el envío de mensajes va por WebSocket (`chat_socket.dart`).

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../../../core/config/app_config.dart';
import '../domain/chat_exception.dart';
import '../domain/chat_models.dart';
import '../domain/chat_upload.dart';

/// Cliente REST del chat entre usuarios del tenant.
class ChatApi {
  ChatApi({http.Client? client, String? baseUrl})
    : _client = client ?? http.Client(),
      _baseUrl = baseUrl ?? AppConfig.apiBaseUrl;

  final http.Client _client;
  final String _baseUrl;

  static const _timeout = Duration(seconds: 20);

  /// Usuarios activos del tenant con quienes se puede chatear (§2.1 / §2.6:
  /// para vendors el espejo devuelve solo usuarios, `type: 'user'`).
  Future<ChatUsersPage> listUsers({
    required String accessToken,
    required String subscriberId,
    int page = 1,
    int limit = 20,
    String? search,
  }) async {
    final json = await _send(
      () => _client.get(
        _uri(subscriberId, '/users', {
          'page': '$page',
          'limit': '$limit',
          if (search != null && search.trim().isNotEmpty)
            'search': search.trim(),
        }),
        headers: _authHeaders(accessToken),
      ),
    );
    return ChatUsersPage.fromJson(json);
  }

  /// Abre (o recupera) la conversación 1:1 con [userId] — find-or-create
  /// idempotente desde cualquiera de los dos lados (§2.2).
  Future<ChatConversation> findOrCreateConversation({
    required String accessToken,
    required String subscriberId,
    required String userId,
  }) async {
    final json = await _send(
      () => _client.post(
        _uri(subscriberId, '/conversations'),
        headers: _authHeaders(accessToken),
        // El vendor solo abre conversación con un usuario (§2.6): body `{userId}`.
        body: jsonEncode({'userId': userId}),
      ),
    );
    return ChatConversation.fromJson(json);
  }

  /// Conversaciones del usuario ordenadas por actividad reciente (§2.3).
  Future<ChatConversationsPage> listConversations({
    required String accessToken,
    required String subscriberId,
    int page = 1,
    int limit = 20,
    String? search,
  }) async {
    final json = await _send(
      () => _client.get(
        _uri(subscriberId, '/conversations', {
          'page': '$page',
          'limit': '$limit',
          if (search != null && search.trim().isNotEmpty)
            'search': search.trim(),
        }),
        headers: _authHeaders(accessToken),
      ),
    );
    return ChatConversationsPage.fromJson(json);
  }

  /// Historial paginado de una conversación, más recientes primero (§2.4).
  Future<ChatMessagesPage> getMessages({
    required String accessToken,
    required String subscriberId,
    required String conversationId,
    int page = 1,
    int limit = 30,
  }) async {
    final json = await _send(
      () => _client.get(
        _uri(subscriberId, '/conversations/$conversationId/messages', {
          'page': '$page',
          'limit': '$limit',
        }),
        headers: _authHeaders(accessToken),
      ),
    );
    return ChatMessagesPage.fromJson(json);
  }

  /// Pide URLs firmadas para subir imágenes directo a S3 (§2.5, máx. 3).
  Future<List<ChatPresignedUpload>> presignUploads({
    required String accessToken,
    required String subscriberId,
    required List<ChatUploadFileRequest> files,
  }) async {
    final json = await _send(
      () => _client.post(
        _uri(subscriberId, '/uploads/presign'),
        headers: _authHeaders(accessToken),
        body: jsonEncode({
          'files': files.map((file) => file.toJson()).toList(growable: false),
        }),
      ),
    );

    final rawList = json['files'] ?? json['data'] ?? json['uploads'];
    if (rawList is! List) return const [];
    return rawList
        .whereType<Map<String, dynamic>>()
        .map(ChatPresignedUpload.fromJson)
        .toList(growable: false);
  }

  /// `PUT` directo a S3 con los headers EXACTOS del presign (la firma se
  /// invalida si cambian).
  Future<void> uploadImageBytes({
    required ChatPresignedUpload upload,
    required List<int> bytes,
    required String contentType,
  }) async {
    final headers = Map<String, String>.from(upload.headers);
    headers.putIfAbsent('Content-Type', () => contentType);

    http.Response res;
    try {
      res = await _client
          .put(Uri.parse(upload.uploadUrl), headers: headers, body: bytes)
          .timeout(_timeout);
    } on SocketException {
      throw const ChatException(ChatErrorType.network);
    } on TimeoutException {
      throw const ChatException(ChatErrorType.network);
    } on http.ClientException {
      throw const ChatException(ChatErrorType.network);
    }

    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw ChatException(
        ChatErrorType.unknown,
        res.body.isEmpty ? 'Upload failed' : res.body,
      );
    }
  }

  /// Construye la URL del espejo vendor: `/vendor/tenants/:subscriberId/chat`
  /// + [path] (§2.6).
  Uri _uri(String subscriberId, String path, [Map<String, String>? query]) {
    final uri = Uri.parse(
      '$_baseUrl/vendor/tenants/$subscriberId/chat$path',
    );
    if (query == null || query.isEmpty) return uri;
    return uri.replace(queryParameters: query);
  }

  Map<String, String> _authHeaders(String accessToken) {
    return {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $accessToken',
    };
  }

  Future<Map<String, dynamic>> _send(
    Future<http.Response> Function() request,
  ) async {
    http.Response res;
    try {
      res = await request().timeout(_timeout);
    } on SocketException {
      throw const ChatException(ChatErrorType.network);
    } on TimeoutException {
      throw const ChatException(ChatErrorType.network);
    } on http.ClientException {
      throw const ChatException(ChatErrorType.network);
    }

    if (res.statusCode >= 200 && res.statusCode < 300) {
      if (res.body.isEmpty) return const {};
      final decoded = jsonDecode(res.body);
      return decoded is Map<String, dynamic> ? decoded : const {};
    }

    throw _mapError(res.statusCode, res.body);
  }

  ChatException _mapError(int status, String rawBody) {
    final message = _extractMessage(rawBody);
    return switch (status) {
      400 => ChatException(ChatErrorType.badRequest, message),
      401 => ChatException(ChatErrorType.unauthorized, message),
      403 => ChatException(ChatErrorType.forbidden, message),
      404 => ChatException(ChatErrorType.notFound, message),
      _ => ChatException(ChatErrorType.unknown, message),
    };
  }

  String? _extractMessage(String rawBody) {
    if (rawBody.isEmpty) return null;
    try {
      final decoded = jsonDecode(rawBody);
      if (decoded is Map<String, dynamic>) {
        final msg = decoded['message'];
        if (msg is String) return msg;
        if (msg is List && msg.isNotEmpty) return msg.first.toString();
      }
    } catch (_) {
      // Body no-JSON: se devuelve truncado para diagnóstico.
    }
    return rawBody.length > 200 ? rawBody.substring(0, 200) : rawBody;
  }

  void dispose() => _client.close();
}
