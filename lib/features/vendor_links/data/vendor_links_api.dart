import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../../../core/config/app_config.dart';
import '../domain/vendor_link_models.dart';

/// Cliente REST para los flujos de vinculación del vendor.
///
/// Consume `/vendor/directory/subscribers` y `/vendor/links/*` con el JWT del
/// vendor en `Authorization: Bearer <accessToken>`.
class VendorLinksApi {
  VendorLinksApi({http.Client? client, String? baseUrl})
    : _client = client ?? http.Client(),
      _baseUrl = baseUrl ?? AppConfig.apiBaseUrl;

  final http.Client _client;
  final String _baseUrl;

  static const _timeout = Duration(seconds: 20);

  Future<List<SubscriberDirectoryItem>> getSubscribers({
    required String accessToken,
    String? search,
  }) async {
    final uri = _uri('/vendor/directory/subscribers', {
      if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
    });
    final json = await _send(
      () => _client.get(uri, headers: _authHeaders(accessToken)),
    );
    return _parseList(json, SubscriberDirectoryItem.fromJson);
  }

  Future<VendorLink> requestLink({
    required String accessToken,
    required String subscriberId,
    String? message,
  }) async {
    final json = await _send(
      () => _client.post(
        _uri('/vendor/connections/request-by-subscriber'),
        headers: _authHeaders(accessToken),
        body: jsonEncode({
          'subscriberId': subscriberId,
          if (message != null && message.trim().isNotEmpty)
            'message': message.trim(),
        }),
      ),
    );
    return VendorLink.fromJson(json);
  }

  Future<List<VendorLink>> getLinks({
    required String accessToken,
    LinkStatus? status,
  }) async {
    final uri = _uri('/vendor/connections', {
      if (status != null && status != LinkStatus.unknown)
        'status': status.apiValue,
    });
    final json = await _send(
      () => _client.get(uri, headers: _authHeaders(accessToken)),
    );
    return _parseList(json, VendorLink.fromJson);
  }

  Future<VendorLink> acceptLink({
    required String accessToken,
    required String id,
  }) async {
    final json = await _send(
      () => _client.post(
        _uri('/vendor/connections/$id/accept'),
        headers: _authHeaders(accessToken),
      ),
    );
    return VendorLink.fromJson(json);
  }

  Future<VendorLink> cancelLink({
    required String accessToken,
    required String id,
  }) async {
    final json = await _send(
      () => _client.post(
        _uri('/vendor/connections/$id/cancel'),
        headers: _authHeaders(accessToken),
      ),
    );
    return VendorLink.fromJson(json);
  }

  Uri _uri(String path, [Map<String, String>? query]) {
    final uri = Uri.parse('$_baseUrl$path');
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
      throw const VendorLinksException(VendorLinksErrorType.network);
    } on TimeoutException {
      throw const VendorLinksException(VendorLinksErrorType.network);
    } on http.ClientException {
      throw const VendorLinksException(VendorLinksErrorType.network);
    }

    if (res.statusCode >= 200 && res.statusCode < 300) {
      if (res.body.isEmpty) return const {};
      final decoded = jsonDecode(res.body);
      return decoded is Map<String, dynamic> ? decoded : const {};
    }

    throw _mapError(res.statusCode, res.body);
  }

  List<T> _parseList<T>(
    Map<String, dynamic> json,
    T Function(Map<String, dynamic>) fromJson,
  ) {
    final rawData = json['data'];
    if (rawData is! List) return const [];
    return rawData
        .whereType<Map<String, dynamic>>()
        .map(fromJson)
        .toList(growable: false);
  }

  VendorLinksException _mapError(int status, String rawBody) {
    final message = _extractMessage(rawBody);
    return switch (status) {
      401 => VendorLinksException(VendorLinksErrorType.unauthorized, message),
      403 => VendorLinksException(VendorLinksErrorType.forbidden, message),
      409 => VendorLinksException(VendorLinksErrorType.conflict, message),
      _ => VendorLinksException(VendorLinksErrorType.unknown, message),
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
