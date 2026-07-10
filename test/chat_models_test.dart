import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:yosbaltech_app/features/auth/domain/vendor_session.dart';
import 'package:yosbaltech_app/features/messaging/domain/chat_models.dart';

String _fakeJwt(Map<String, dynamic> payload) {
  String encode(Map<String, dynamic> json) =>
      base64Url.encode(utf8.encode(jsonEncode(json))).replaceAll('=', '');
  return '${encode({'alg': 'HS256'})}.${encode(payload)}.firma';
}

void main() {
  test('ChatUser.fromJson mapea el shape de §2.1 y deriva nombre/iniciales', () {
    final user = ChatUser.fromJson({
      'id': 'clxuser02',
      'firstName': 'Ana',
      'lastName': 'Gómez',
      'email': 'ana@acme.com',
      'avatarUrl': null,
      'isActive': true,
    });

    expect(user.id, 'clxuser02');
    expect(user.displayName, 'Ana Gómez');
    expect(user.initials, 'AG');
    expect(user.avatarUrl, isNull);
    expect(user.isActive, isTrue);
  });

  test('ChatUser sin nombre cae al email y a una sola inicial', () {
    final user = ChatUser.fromJson({
      'id': 'u1',
      'firstName': '',
      'lastName': '',
      'email': 'solo@acme.com',
    });

    expect(user.displayName, 'solo@acme.com');
    expect(user.initials, 'S');
  });

  test('ChatUser.fromJson mapea un vendor del directorio (§2.1)', () {
    final vendor = ChatUser.fromJson({
      'type': 'vendor',
      'id': 'clxvendacc01',
      'firstName': 'Mario',
      'lastName': 'Pérez',
      'email': 'vendor@mpa.com',
      'businessName': 'Servicios MPA',
      'isActive': true,
    });

    expect(vendor.type, ChatActorType.vendor);
    expect(vendor.businessName, 'Servicios MPA');
    expect(vendor.id, 'clxvendacc01');
  });

  test('ChatUser.fromJson asume type user cuando falta (§2.6)', () {
    final user = ChatUser.fromJson({'id': 'u1', 'email': 'a@acme.com'});
    expect(user.type, ChatActorType.user);
    expect(user.businessName, isNull);
  });

  test('ChatMessage.fromJson mapea el shape de §2.4', () {
    final message = ChatMessage.fromJson({
      'id': 'clxmsg09',
      'conversationId': 'clxconv01',
      'senderId': 'clxuser02',
      'content': '¿Viste el contrato nuevo?',
      'imageUrls': ['https://cdn.yosbal.com/foto.jpg'],
      'createdAt': '2026-07-10T02:31:44.307Z',
    });

    expect(message.id, 'clxmsg09');
    expect(message.senderId, 'clxuser02');
    expect(message.imageUrls, hasLength(1));
    expect(message.status, ChatSendStatus.sent);
    expect(message.localId, isNull);
    expect(message.hasImages, isTrue);
    // Sin `senderType` explícito se asume usuario.
    expect(message.senderType, ChatActorType.user);
  });

  test('ChatMessage.fromJson lee senderType vendor (§3.2)', () {
    final message = ChatMessage.fromJson({
      'id': 'clxmsg10',
      'conversationId': 'clxconv01',
      'senderId': 'clxvendacc01',
      'senderType': 'vendor',
      'content': 'hola',
      'imageUrls': <String>[],
      'createdAt': '2026-07-10T02:31:44.307Z',
    });

    expect(message.senderType, ChatActorType.vendor);
    expect(message.senderId, 'clxvendacc01');
  });

  test('ChatConversation.fromJson mapea el shape de §2.3', () {
    final conversation = ChatConversation.fromJson({
      'id': 'clxconv01',
      'otherParticipant': {
        'id': 'clxuser02',
        'firstName': 'Ana',
        'lastName': 'Gómez',
        'email': 'ana@acme.com',
      },
      'lastMessage': {
        'id': 'clxmsg09',
        'conversationId': 'clxconv01',
        'senderId': 'clxuser02',
        'content': 'hola',
        'imageUrls': <String>[],
        'createdAt': '2026-07-10T02:31:44.307Z',
      },
      'unreadCount': 3,
      'lastMessageAt': '2026-07-10T02:31:44.191Z',
      'createdAt': '2026-07-10T02:31:41.154Z',
    });

    expect(conversation.id, 'clxconv01');
    expect(conversation.otherParticipant.displayName, 'Ana Gómez');
    expect(conversation.lastMessage?.content, 'hola');
    expect(conversation.unreadCount, 3);
    expect(conversation.lastMessageAt, isNotNull);
  });

  test('ChatConversation.fromJson tolera conversación sin mensajes', () {
    final conversation = ChatConversation.fromJson({
      'id': 'clxconv02',
      'otherParticipant': {'id': 'u2', 'email': 'x@acme.com'},
      'lastMessage': null,
      'unreadCount': 0,
      'lastMessageAt': null,
      'createdAt': '2026-07-10T02:31:41.154Z',
    });

    expect(conversation.lastMessage, isNull);
    expect(conversation.lastMessageAt, isNull);
    expect(conversation.unreadCount, 0);
  });

  test('ChatConversationsPage.fromJson lee data y meta con hasMore', () {
    final page = ChatConversationsPage.fromJson({
      'data': [
        {
          'id': 'c1',
          'otherParticipant': {'id': 'u1', 'email': 'a@acme.com'},
          'createdAt': '2026-07-10T02:31:41.154Z',
        },
      ],
      'meta': {'total': 45, 'page': 1, 'limit': 20, 'totalPages': 3},
    });

    expect(page.data, hasLength(1));
    expect(page.meta.total, 45);
    expect(page.meta.hasMore, isTrue);
  });

  test('ChatPageMeta.hasMore es falso en la última página', () {
    const meta = ChatPageMeta(total: 5, page: 1, limit: 20, totalPages: 1);
    expect(meta.hasMore, isFalse);
  });

  test('VendorSession.accessTokenSubject lee el claim sub del JWT', () {
    final session = VendorSession(
      accessToken: _fakeJwt({'sub': 'clxuser01', 'exp': 1893456000}),
      refreshToken: 'r',
      vendor: VendorProfile.fromJson(const {}),
    );

    expect(session.accessTokenSubject, 'clxuser01');
  });

  test('VendorSession.accessTokenSubject devuelve null si no es un JWT', () {
    final session = VendorSession(
      accessToken: 'no-es-un-jwt',
      refreshToken: 'r',
      vendor: VendorProfile.fromJson(const {}),
    );

    expect(session.accessTokenSubject, isNull);
  });
}
