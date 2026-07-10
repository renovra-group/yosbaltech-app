import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../../../core/config/app_config.dart';
import '../domain/vendor_contract_models.dart';
import '../domain/vendor_dashboard_models.dart';

/// Cliente REST del dashboard operativo del vendor por empresa.
class VendorDashboardApi {
  VendorDashboardApi({http.Client? client, String? baseUrl})
    : _client = client ?? http.Client(),
      _baseUrl = baseUrl ?? AppConfig.apiBaseUrl;

  final http.Client _client;
  final String _baseUrl;

  static const _timeout = Duration(seconds: 20);

  Future<VendorDashboard> getDashboard({
    required String accessToken,
    required String subscriberId,
  }) async {
    final json = await _send(
      () => _client.get(
        _uri('/vendor/tenants/$subscriberId/dashboard'),
        headers: _authHeaders(accessToken),
      ),
    );
    return VendorDashboard.fromJson(json);
  }

  Future<VendorContractsPage> getContracts({
    required String accessToken,
    required String subscriberId,
    VendorContractsQuery query = const VendorContractsQuery(),
  }) async {
    final json = await _send(
      () => _client.get(
        _uri(
          '/vendor/tenants/$subscriberId/contracts',
          query.toQueryParameters(),
        ),
        headers: _authHeaders(accessToken),
      ),
    );
    return VendorContractsPage.fromJson(json);
  }

  Future<VendorContract> getContract({
    required String accessToken,
    required String subscriberId,
    required String contractId,
  }) async {
    final json = await _send(
      () => _client.get(
        _uri('/vendor/tenants/$subscriberId/contracts/$contractId'),
        headers: _authHeaders(accessToken),
      ),
    );
    return VendorContract.fromJson(json);
  }

  Future<List<VendorExtraServiceCatalogItem>> getExtraServices({
    required String accessToken,
    required String subscriberId,
  }) async {
    final json = await _sendList(
      () => _client.get(
        _uri('/vendor/tenants/$subscriberId/extra-services'),
        headers: _authHeaders(accessToken),
      ),
    );
    return json
        .whereType<Map<String, dynamic>>()
        .map(VendorExtraServiceCatalogItem.fromJson)
        .toList(growable: false);
  }

  /// Cambia el estado de un contrato del vendor (§6.4).
  Future<VendorContract> updateContractStatus({
    required String accessToken,
    required String subscriberId,
    required String contractId,
    required String status,
  }) async {
    final json = await _send(
      () => _client.post(
        _uri('/vendor/tenants/$subscriberId/contracts/$contractId/status'),
        headers: _authHeaders(accessToken),
        body: jsonEncode({'status': status}),
      ),
    );
    return VendorContract.fromJson(json);
  }

  Future<VendorContract> updateDetailStatus({
    required String accessToken,
    required String subscriberId,
    required String contractId,
    required String detailId,
    required String status,
  }) async {
    final json = await _send(
      () => _client.patch(
        _uri(
          '/vendor/tenants/$subscriberId/contracts/$contractId/details/$detailId/status',
        ),
        headers: _authHeaders(accessToken),
        body: jsonEncode({'status': status}),
      ),
    );
    return VendorContract.fromJson(json);
  }

  Future<VendorContract> updateDetailPrice({
    required String accessToken,
    required String subscriberId,
    required String contractId,
    required String detailId,
    required double unitPrice,
  }) async {
    final json = await _send(
      () => _client.patch(
        _uri(
          '/vendor/tenants/$subscriberId/contracts/$contractId/details/$detailId/price',
        ),
        headers: _authHeaders(accessToken),
        body: jsonEncode({'unitPrice': unitPrice}),
      ),
    );
    return VendorContract.fromJson(json);
  }

  Future<VendorContract> updateDetailEvidence({
    required String accessToken,
    required String subscriberId,
    required String contractId,
    required String detailId,
    List<String>? beforeImages,
    List<String>? afterImages,
    String? comments,
    List<VendorContractExtraService>? extraServices,
  }) async {
    final body = <String, dynamic>{
      'beforeImages': ?beforeImages,
      'afterImages': ?afterImages,
      'comments': ?comments,
      if (extraServices != null)
        'extraServices': extraServices
            .map((extraService) => extraService.toJson())
            .toList(growable: false),
    };
    final json = await _send(
      () => _client.patch(
        _uri(
          '/vendor/tenants/$subscriberId/contracts/$contractId/details/$detailId/evidence',
        ),
        headers: _authHeaders(accessToken),
        body: jsonEncode(body),
      ),
    );
    return VendorContract.fromJson(json);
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
    final decoded = await _sendDecoded(request);
    return decoded is Map<String, dynamic> ? decoded : const {};
  }

  Future<List<dynamic>> _sendList(
    Future<http.Response> Function() request,
  ) async {
    final decoded = await _sendDecoded(request);
    return decoded is List ? decoded : const [];
  }

  Future<dynamic> _sendDecoded(Future<http.Response> Function() request) async {
    http.Response res;
    try {
      res = await request().timeout(_timeout);
    } on SocketException {
      throw const VendorDashboardException(VendorDashboardErrorType.network);
    } on TimeoutException {
      throw const VendorDashboardException(VendorDashboardErrorType.network);
    } on http.ClientException {
      throw const VendorDashboardException(VendorDashboardErrorType.network);
    }

    if (res.statusCode >= 200 && res.statusCode < 300) {
      if (res.body.isEmpty) return const {};
      return jsonDecode(res.body);
    }

    throw _mapError(res.statusCode, res.body);
  }

  VendorDashboardException _mapError(int status, String rawBody) {
    final message = _extractMessage(rawBody);
    return switch (status) {
      400 => VendorDashboardException(
        VendorDashboardErrorType.badRequest,
        message,
      ),
      401 => VendorDashboardException(
        VendorDashboardErrorType.unauthorized,
        message,
      ),
      403 => VendorDashboardException(
        VendorDashboardErrorType.forbidden,
        message,
      ),
      404 => VendorDashboardException(
        VendorDashboardErrorType.notFound,
        message,
      ),
      _ => VendorDashboardException(VendorDashboardErrorType.unknown, message),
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
