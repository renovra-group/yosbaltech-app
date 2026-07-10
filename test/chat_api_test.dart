import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:yosbaltech_app/features/messaging/data/chat_api.dart';
import 'package:yosbaltech_app/features/messaging/domain/chat_upload.dart';

/// Verifica que el cliente REST use el espejo de vendor
/// `/vendor/tenants/:subscriberId/chat/*` (CHAT-USERS-GUIDE.md §2.6).
void main() {
  const baseUrl = 'https://api.test';
  const subscriberId = 'sub123';
  const token = 'jwt-vendor';

  late List<http.Request> captured;
  late ChatApi api;

  ChatApi buildApi(String body) {
    final client = MockClient((request) async {
      captured.add(request);
      return http.Response(body, 200);
    });
    return ChatApi(client: client, baseUrl: baseUrl);
  }

  setUp(() => captured = []);

  test('listUsers pega al espejo del subscriber', () async {
    api = buildApi(jsonEncode({'data': [], 'meta': {}}));
    await api.listUsers(
      accessToken: token,
      subscriberId: subscriberId,
      search: 'ana',
    );

    final req = captured.single;
    expect(
      req.url.path,
      '/vendor/tenants/$subscriberId/chat/users',
    );
    expect(req.url.queryParameters['search'], 'ana');
    expect(req.headers['Authorization'], 'Bearer $token');
  });

  test('findOrCreateConversation manda solo userId al espejo', () async {
    api = buildApi(jsonEncode({'id': 'c1', 'createdAt': '2026-07-10T00:00:00Z'}));
    await api.findOrCreateConversation(
      accessToken: token,
      subscriberId: subscriberId,
      userId: 'u2',
    );

    final req = captured.single;
    expect(req.method, 'POST');
    expect(req.url.path, '/vendor/tenants/$subscriberId/chat/conversations');
    expect(jsonDecode(req.body), {'userId': 'u2'});
  });

  test('getMessages incluye conversationId y paginación', () async {
    api = buildApi(jsonEncode({'data': [], 'meta': {}}));
    await api.getMessages(
      accessToken: token,
      subscriberId: subscriberId,
      conversationId: 'c1',
      page: 2,
    );

    final req = captured.single;
    expect(
      req.url.path,
      '/vendor/tenants/$subscriberId/chat/conversations/c1/messages',
    );
    expect(req.url.queryParameters['page'], '2');
  });

  test('presignUploads pega al espejo de uploads', () async {
    api = buildApi(jsonEncode({'files': []}));
    await api.presignUploads(
      accessToken: token,
      subscriberId: subscriberId,
      files: const [
        ChatUploadFileRequest(
          filename: 'foto.jpg',
          contentType: 'image/jpeg',
          size: 1024,
        ),
      ],
    );

    final req = captured.single;
    expect(req.url.path, '/vendor/tenants/$subscriberId/chat/uploads/presign');
  });
}
