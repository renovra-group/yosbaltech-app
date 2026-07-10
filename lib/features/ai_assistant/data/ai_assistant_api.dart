import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../../../core/config/app_config.dart';
import '../domain/ai_assistant_exception.dart';
import '../domain/ai_conversation.dart';
import '../domain/ai_message.dart';
import '../domain/ai_stream_event.dart';
import '../domain/ai_upload.dart';

/// Cliente REST/SSE del asistente IA para rutas autenticadas de vendor.
class AiAssistantApi {
  AiAssistantApi({http.Client? client, String? baseUrl})
    : _client = client ?? http.Client(),
      _baseUrl = baseUrl ?? AppConfig.apiBaseUrl;

  final http.Client _client;
  final String _baseUrl;

  static const _timeout = Duration(seconds: 20);
  static const _prefix = '/vendor/ai';

  Future<AiConversation> createConversation({
    required String accessToken,
    String? title,
  }) async {
    final body = <String, String>{};
    final normalizedTitle = title?.trim();
    if (normalizedTitle != null && normalizedTitle.isNotEmpty) {
      body['title'] = normalizedTitle;
    }

    final json = await _send(
      () => _client.post(
        _uri('/conversations'),
        headers: _authHeaders(accessToken),
        body: jsonEncode(body),
      ),
    );
    return AiConversation.fromJson(json);
  }

  Future<AiConversationsPage> listConversations({
    required String accessToken,
    int page = 1,
    int limit = 20,
    String? search,
  }) async {
    final query = {
      'page': '$page',
      'limit': '$limit',
      'sortBy': 'updatedAt',
      'order': 'desc',
      if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
    };
    final json = await _send(
      () => _client.get(
        _uri('/conversations', query),
        headers: _authHeaders(accessToken),
      ),
    );
    return AiConversationsPage.fromJson(json);
  }

  Future<AiMessagesPage> getMessages({
    required String accessToken,
    required String conversationId,
    int page = 1,
    int limit = 50,
    String order = 'asc',
  }) async {
    final json = await _send(
      () => _client.get(
        _uri('/conversations/$conversationId/messages', {
          'page': '$page',
          'limit': '$limit',
          'order': order,
        }),
        headers: _authHeaders(accessToken),
      ),
    );
    return AiMessagesPage.fromJson(json);
  }

  Future<AiConversation> deleteConversation({
    required String accessToken,
    required String conversationId,
  }) async {
    final json = await _send(
      () => _client.delete(
        _uri('/conversations/$conversationId'),
        headers: _authHeaders(accessToken),
      ),
    );
    return AiConversation.fromJson(json);
  }

  Future<List<AiPresignedUpload>> presignUploads({
    required String accessToken,
    required List<AiUploadFileRequest> files,
  }) async {
    final json = await _send(
      () => _client.post(
        _uri('/uploads/presign'),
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
        .map(AiPresignedUpload.fromJson)
        .toList(growable: false);
  }

  Future<void> uploadImageBytes({
    required AiPresignedUpload upload,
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
      throw const AiAssistantException(AiAssistantErrorType.network);
    } on TimeoutException {
      throw const AiAssistantException(AiAssistantErrorType.network);
    } on http.ClientException {
      throw const AiAssistantException(AiAssistantErrorType.network);
    }

    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw AiAssistantException(
        AiAssistantErrorType.unknown,
        res.body.isEmpty ? 'Upload failed' : res.body,
      );
    }
  }

  Stream<AiStreamEvent> sendMessageStream({
    required String accessToken,
    required String conversationId,
    required String content,
    List<String> imageKeys = const [],
  }) async* {
    http.StreamedResponse response;
    try {
      final request =
          http.Request('POST', _uri('/conversations/$conversationId/messages'))
            ..headers.addAll({
              'Authorization': 'Bearer $accessToken',
              'Content-Type': 'application/json',
              'Accept': 'text/event-stream',
            })
            ..body = jsonEncode({
              'content': content,
              if (imageKeys.isNotEmpty) 'imageKeys': imageKeys,
            });

      response = await _client.send(request).timeout(_timeout);
    } on SocketException {
      throw const AiAssistantException(AiAssistantErrorType.network);
    } on TimeoutException {
      throw const AiAssistantException(AiAssistantErrorType.network);
    } on http.ClientException {
      throw const AiAssistantException(AiAssistantErrorType.network);
    }

    if (response.statusCode != 200) {
      final body = await response.stream.bytesToString();
      throw _mapError(response.statusCode, body);
    }

    var buffer = '';
    await for (final chunk in response.stream.transform(utf8.decoder)) {
      buffer += chunk.replaceAll('\r\n', '\n');
      while (buffer.contains('\n\n')) {
        final idx = buffer.indexOf('\n\n');
        final frame = buffer.substring(0, idx);
        buffer = buffer.substring(idx + 2);

        final event = _parseFrame(frame);
        if (event != null) yield event;
      }
    }

    if (buffer.trim().isNotEmpty) {
      final event = _parseFrame(buffer);
      if (event != null) yield event;
    }
  }

  Uri _uri(String path, [Map<String, String>? query]) {
    final uri = Uri.parse('$_baseUrl$_prefix$path');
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
      throw const AiAssistantException(AiAssistantErrorType.network);
    } on TimeoutException {
      throw const AiAssistantException(AiAssistantErrorType.network);
    } on http.ClientException {
      throw const AiAssistantException(AiAssistantErrorType.network);
    }

    if (res.statusCode >= 200 && res.statusCode < 300) {
      if (res.body.isEmpty) return const {};
      final decoded = jsonDecode(res.body);
      return decoded is Map<String, dynamic> ? decoded : const {};
    }

    throw _mapError(res.statusCode, res.body);
  }

  AiStreamEvent? _parseFrame(String frame) {
    var event = 'message';
    final dataLines = <String>[];

    for (final rawLine in frame.split('\n')) {
      final line = rawLine.trimRight();
      if (line.startsWith('event:')) {
        event = line.substring(6).trim();
      } else if (line.startsWith('data:')) {
        dataLines.add(line.substring(5).trimLeft());
      }
    }

    if (dataLines.isEmpty) return null;
    final rawData = dataLines.join('\n');
    final decoded = jsonDecode(rawData);
    if (decoded is! Map<String, dynamic>) return null;
    return AiStreamEvent.fromFrame(event: event, data: decoded);
  }

  AiAssistantException _mapError(int status, String rawBody) {
    final message = _extractMessage(rawBody);
    return switch (status) {
      400 => AiAssistantException(AiAssistantErrorType.badRequest, message),
      401 => AiAssistantException(AiAssistantErrorType.unauthorized, message),
      403 => AiAssistantException(AiAssistantErrorType.forbidden, message),
      404 => AiAssistantException(AiAssistantErrorType.notFound, message),
      429 => AiAssistantException(AiAssistantErrorType.rateLimited, message),
      503 => AiAssistantException(AiAssistantErrorType.unavailable, message),
      _ => AiAssistantException(AiAssistantErrorType.unknown, message),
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
