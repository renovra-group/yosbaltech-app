import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../../../core/config/app_config.dart';
import '../domain/vendor_profile_models.dart';

/// Cliente REST para el perfil del vendor (`/vendor/me`).
class VendorProfileApi {
  VendorProfileApi({http.Client? client, String? baseUrl})
    : _client = client ?? http.Client(),
      _baseUrl = baseUrl ?? AppConfig.apiBaseUrl;

  final http.Client _client;
  final String _baseUrl;

  static const _timeout = Duration(seconds: 20);

  Future<VendorMeProfile> getProfile({required String accessToken}) async {
    final json = await _send(
      () => _client.get(_uri('/vendor/me'), headers: _authHeaders(accessToken)),
    );
    return VendorMeProfile.fromJson(json);
  }

  Future<VendorMeProfile> updateProfile({
    required String accessToken,
    String? contactFirstName,
    String? contactLastName,
    String? phone,
    String? businessName,
    String? taxId,
    String? avatarUrl,
  }) async {
    final body = <String, dynamic>{
      'contactFirstName': ?contactFirstName,
      'contactLastName': ?contactLastName,
      'phone': ?phone,
      'businessName': ?businessName,
      'taxId': ?taxId,
      'avatarUrl': ?avatarUrl,
    };

    final json = await _send(
      () => _client.patch(
        _uri('/vendor/me'),
        headers: _authHeaders(accessToken),
        body: jsonEncode(body),
      ),
    );
    return VendorMeProfile.fromJson(json);
  }

  Future<List<PresignedUpload>> presignUploads({
    required String accessToken,
    required UploadPurpose purpose,
    required List<UploadFileRequest> files,
  }) async {
    final json = await _send(
      () => _client.post(
        _uri('/vendor/me/uploads/presign'),
        headers: _authHeaders(accessToken),
        body: jsonEncode({
          'purpose': purpose.apiValue,
          'files': files.map((file) => file.toJson()).toList(growable: false),
        }),
      ),
    );

    final rawList = json['data'] ?? json['files'] ?? json['uploads'];
    if (rawList is! List) return const [];
    return rawList
        .whereType<Map<String, dynamic>>()
        .map(PresignedUpload.fromJson)
        .toList(growable: false);
  }

  Future<void> uploadFile({
    required PresignedUpload upload,
    required File file,
    required String contentType,
  }) async {
    await uploadBytes(
      upload: upload,
      bytes: await file.readAsBytes(),
      contentType: contentType,
    );
  }

  Future<void> uploadBytes({
    required PresignedUpload upload,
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
      throw const VendorProfileException(VendorProfileErrorType.network);
    } on TimeoutException {
      throw const VendorProfileException(VendorProfileErrorType.network);
    } on http.ClientException {
      throw const VendorProfileException(VendorProfileErrorType.network);
    }

    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw VendorProfileException(
        VendorProfileErrorType.unknown,
        res.body.isEmpty ? 'Upload failed' : res.body,
      );
    }
  }

  Future<VendorAttachment> addAttachment({
    required String accessToken,
    required String fileName,
    required String key,
    required String url,
    required String contentType,
    required int size,
  }) async {
    final json = await _send(
      () => _client.post(
        _uri('/vendor/me/attachments'),
        headers: _authHeaders(accessToken),
        body: jsonEncode({
          'fileName': fileName,
          'key': key,
          'url': url,
          'contentType': contentType,
          'size': size,
        }),
      ),
    );
    return VendorAttachment.fromJson(json);
  }

  Future<List<VendorAttachment>> removeAttachment({
    required String accessToken,
    required String attachmentId,
  }) async {
    final json = await _send(
      () => _client.delete(
        _uri('/vendor/me/attachments/$attachmentId'),
        headers: _authHeaders(accessToken),
      ),
    );
    final rawAttachments = json['attachments'];
    if (rawAttachments is! List) return const [];
    return rawAttachments
        .whereType<Map<String, dynamic>>()
        .map(VendorAttachment.fromJson)
        .toList(growable: false);
  }

  Future<void> deleteUploads({
    required String accessToken,
    required List<String> keys,
  }) async {
    if (keys.isEmpty) return;
    await _send(
      () => _client.post(
        _uri('/vendor/me/uploads/delete'),
        headers: _authHeaders(accessToken),
        body: jsonEncode({'keys': keys}),
      ),
    );
  }

  Uri _uri(String path) => Uri.parse('$_baseUrl$path');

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
      throw const VendorProfileException(VendorProfileErrorType.network);
    } on TimeoutException {
      throw const VendorProfileException(VendorProfileErrorType.network);
    } on http.ClientException {
      throw const VendorProfileException(VendorProfileErrorType.network);
    }

    if (res.statusCode >= 200 && res.statusCode < 300) {
      if (res.body.isEmpty) return const {};
      final decoded = jsonDecode(res.body);
      return decoded is Map<String, dynamic> ? decoded : const {};
    }

    throw _mapError(res.statusCode, res.body);
  }

  VendorProfileException _mapError(int status, String rawBody) {
    final message = _extractMessage(rawBody);
    return switch (status) {
      401 => VendorProfileException(
        VendorProfileErrorType.unauthorized,
        message,
      ),
      403 => VendorProfileException(VendorProfileErrorType.forbidden, message),
      409 => VendorProfileException(
        VendorProfileErrorType.taxIdConflict,
        message,
      ),
      _ => VendorProfileException(VendorProfileErrorType.unknown, message),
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

/// Archivo que se enviará al endpoint de presign.
class UploadFileRequest {
  const UploadFileRequest({
    required this.filename,
    required this.contentType,
    required this.size,
  });

  final String filename;
  final String contentType;
  final int size;

  Map<String, dynamic> toJson() => {
    'filename': filename,
    'contentType': contentType,
    'size': size,
  };
}
