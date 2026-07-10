import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../../../core/config/app_config.dart';
import '../domain/vendor_session.dart';

/// Cliente REST para la autenticación del vendor (`/vendor-auth/*`).
///
/// Mapea los endpoints descritos en `VENDOR-ONBOARDING-GUIDE.md` §2:
/// register → verify-email → login, más resend-otp. Traduce los errores HTTP
/// a [VendorAuthException] con un [VendorAuthErrorType] para que la UI muestre
/// mensajes localizados.
class VendorAuthApi {
  VendorAuthApi({http.Client? client, String? baseUrl})
    : _client = client ?? http.Client(),
      _baseUrl = baseUrl ?? AppConfig.apiBaseUrl;

  final http.Client _client;
  final String _baseUrl;

  static const _timeout = Duration(seconds: 20);
  static const _jsonHeaders = {'Content-Type': 'application/json'};

  /// §2.1 — Crea la `VendorAccount` y envía el OTP por correo.
  Future<VendorRegistrationResult> register({
    required String email,
    required String password,
    required String contactFirstName,
    required String contactLastName,
    required String phone,
  }) async {
    final body = <String, dynamic>{
      'email': email,
      'password': password,
      'contactFirstName': contactFirstName,
      'contactLastName': contactLastName,
      'phone': phone,
    };
    final json = await _post('/vendor-auth/register', body);
    return VendorRegistrationResult.fromJson(json);
  }

  /// §2.2 — Verifica el OTP y devuelve los tokens (auto-login).
  Future<VendorSession> verifyEmail({
    required String vendorAccountId,
    required String code,
  }) async {
    final json = await _post('/vendor-auth/verify-email', {
      'vendorAccountId': vendorAccountId,
      'code': code,
    });
    return VendorSession.fromJson(json);
  }

  /// §2.3 — Reenvía el OTP (cooldown de 60 s, máx. 10/día).
  Future<VendorRegistrationResult> resendOtp({
    required String vendorAccountId,
  }) async {
    final json = await _post('/vendor-auth/resend-otp', {
      'vendorAccountId': vendorAccountId,
    });
    return VendorRegistrationResult.fromJson(json);
  }

  /// §2.4 — Login con email + contraseña. Devuelve tokens + perfil.
  Future<VendorSession> login({
    required String email,
    required String password,
  }) async {
    final json = await _post('/vendor-auth/login', {
      'email': email,
      'password': password,
    });
    return VendorSession.fromJson(json);
  }

  /// §2.5 — Renueva el `accessToken` a partir del `refreshToken`.
  ///
  /// El backend puede rotar el `refreshToken` y/o omitir el objeto `vendor`
  /// en la respuesta; el controlador se encarga de conservar el perfil actual
  /// cuando no llega. Un 400/401/403 aquí significa que la sesión terminó.
  Future<VendorSession> refresh({required String refreshToken}) async {
    final json = await _post('/vendor-auth/refresh', {
      'refreshToken': refreshToken,
    });
    return VendorSession.fromJson(json);
  }

  /// Realiza un POST JSON y devuelve el body decodificado, o lanza
  /// [VendorAuthException] con el tipo de error correspondiente.
  Future<Map<String, dynamic>> _post(
    String path,
    Map<String, dynamic> body,
  ) async {
    final uri = Uri.parse('$_baseUrl$path');
    http.Response res;
    try {
      res = await _client
          .post(uri, headers: _jsonHeaders, body: jsonEncode(body))
          .timeout(_timeout);
    } on SocketException {
      throw const VendorAuthException(VendorAuthErrorType.network);
    } on TimeoutException {
      throw const VendorAuthException(VendorAuthErrorType.network);
    } on http.ClientException {
      throw const VendorAuthException(VendorAuthErrorType.network);
    }

    if (res.statusCode >= 200 && res.statusCode < 300) {
      if (res.body.isEmpty) return const {};
      final decoded = jsonDecode(res.body);
      return decoded is Map<String, dynamic> ? decoded : const {};
    }

    throw _mapError(path, res.statusCode, res.body);
  }

  /// Traduce un error HTTP a [VendorAuthException] según el endpoint y el código.
  VendorAuthException _mapError(String path, int status, String rawBody) {
    final message = _extractMessage(rawBody);

    if (status == 429) {
      return VendorAuthException(VendorAuthErrorType.rateLimited, message);
    }

    if (path.endsWith('/verify-email') &&
        (status == 400 || status == 410 || status == 422)) {
      return VendorAuthException(VendorAuthErrorType.invalidOtp, message);
    }

    if (path.endsWith('/login') && (status == 400 || status == 401)) {
      return VendorAuthException(
        VendorAuthErrorType.invalidCredentials,
        message,
      );
    }

    if (path.endsWith('/refresh') &&
        (status == 400 || status == 401 || status == 403)) {
      return VendorAuthException(VendorAuthErrorType.sessionExpired, message);
    }

    if (path.endsWith('/register') && status == 409) {
      return VendorAuthException(VendorAuthErrorType.emailTaken, message);
    }

    return VendorAuthException(VendorAuthErrorType.unknown, message);
  }

  /// Intenta extraer `message` del body de error (NestJS suele devolver
  /// `{ "message": "..." }` o `{ "message": ["..."] }`).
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
      // Body no-JSON: lo devolvemos tal cual (truncado por seguridad).
    }
    return rawBody.length > 200 ? rawBody.substring(0, 200) : rawBody;
  }

  void dispose() => _client.close();
}
