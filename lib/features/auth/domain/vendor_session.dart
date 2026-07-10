// Modelos de dominio para la autenticación del vendor contra el backend
// (`/vendor-auth/*`). Ver `VENDOR-ONBOARDING-GUIDE.md` §2.

import 'dart:convert';

/// Perfil del vendor devuelto junto con los tokens tras login/verificación.
class VendorProfile {
  const VendorProfile({
    required this.id,
    required this.email,
    required this.businessName,
    required this.status,
    this.trialEndsAt,
  });

  final String id;
  final String email;
  final String businessName;

  /// Estado de la cuenta: TRIAL, ACTIVE, PAST_DUE, etc.
  final String status;

  /// Fin del periodo de prueba (si aplica).
  final DateTime? trialEndsAt;

  factory VendorProfile.fromJson(Map<String, dynamic> json) {
    final trial = json['trialEndsAt'] as String?;
    return VendorProfile(
      id: json['id'] as String? ?? '',
      email: json['email'] as String? ?? '',
      businessName: json['businessName'] as String? ?? '',
      status: json['status'] as String? ?? '',
      trialEndsAt: trial != null ? DateTime.tryParse(trial) : null,
    );
  }

  /// Serializa el perfil para persistirlo en el almacenamiento seguro.
  Map<String, dynamic> toJson() => {
    'id': id,
    'email': email,
    'businessName': businessName,
    'status': status,
    'trialEndsAt': trialEndsAt?.toIso8601String(),
  };
}

/// Sesión autenticada del vendor: tokens + perfil.
class VendorSession {
  const VendorSession({
    required this.accessToken,
    required this.refreshToken,
    required this.vendor,
  });

  final String accessToken;
  final String refreshToken;
  final VendorProfile vendor;

  factory VendorSession.fromJson(Map<String, dynamic> json) {
    return VendorSession(
      accessToken: json['accessToken'] as String? ?? '',
      refreshToken: json['refreshToken'] as String? ?? '',
      vendor: VendorProfile.fromJson(
        (json['vendor'] as Map<String, dynamic>?) ?? const {},
      ),
    );
  }

  /// Copia la sesión reemplazando los campos indicados. Útil al refrescar:
  /// el endpoint de refresh puede devolver solo los tokens, conservando el
  /// perfil actual.
  VendorSession copyWith({
    String? accessToken,
    String? refreshToken,
    VendorProfile? vendor,
  }) {
    return VendorSession(
      accessToken: accessToken ?? this.accessToken,
      refreshToken: refreshToken ?? this.refreshToken,
      vendor: vendor ?? this.vendor,
    );
  }

  /// Serializa la sesión completa (tokens + perfil) para persistirla.
  Map<String, dynamic> toJson() => {
    'accessToken': accessToken,
    'refreshToken': refreshToken,
    'vendor': vendor.toJson(),
  };

  /// Fecha de expiración del `accessToken` leída del claim `exp` del JWT
  /// (en UTC). Devuelve `null` si el token no es un JWT válido o no la incluye.
  DateTime? get accessTokenExpiresAt {
    final parts = accessToken.split('.');
    if (parts.length != 3) return null;
    try {
      final payload = jsonDecode(
        utf8.decode(base64Url.decode(base64Url.normalize(parts[1]))),
      );
      if (payload is! Map) return null;
      final exp = payload['exp'];
      if (exp is num) {
        return DateTime.fromMillisecondsSinceEpoch(
          (exp * 1000).round(),
          isUtc: true,
        );
      }
    } catch (_) {
      // Token no decodificable: se trata como sin expiración conocida.
    }
    return null;
  }

  /// Identidad del usuario autenticado leída del claim `sub` del JWT.
  /// Devuelve `null` si el token no es un JWT decodificable. El chat de
  /// usuarios lo usa como `userId` propio (mismo `sub` que usa el backend en
  /// los payloads de `/chat`).
  String? get accessTokenSubject {
    final parts = accessToken.split('.');
    if (parts.length != 3) return null;
    try {
      final payload = jsonDecode(
        utf8.decode(base64Url.decode(base64Url.normalize(parts[1]))),
      );
      if (payload is! Map) return null;
      final sub = payload['sub'];
      if (sub is String && sub.isNotEmpty) return sub;
    } catch (_) {
      // Token no decodificable: sin identidad conocida.
    }
    return null;
  }

  /// Indica si el `accessToken` expirará dentro de [window]. Si la expiración
  /// no se puede determinar, devuelve `false` (el refresco reactivo ante 401
  /// se encarga en ese caso).
  bool willExpireWithin(Duration window) {
    final expiresAt = accessTokenExpiresAt;
    if (expiresAt == null) return false;
    return DateTime.now().toUtc().add(window).isAfter(expiresAt);
  }
}

/// Resultado del registro (`POST /vendor-auth/register`): identifica la cuenta
/// pendiente de verificación de email.
class VendorRegistrationResult {
  const VendorRegistrationResult({
    required this.vendorAccountId,
    required this.email,
    this.expiresAt,
  });

  final String vendorAccountId;
  final String email;

  /// Expiración del OTP enviado por correo.
  final DateTime? expiresAt;

  factory VendorRegistrationResult.fromJson(Map<String, dynamic> json) {
    final expires = json['expiresAt'] as String?;
    return VendorRegistrationResult(
      vendorAccountId: json['vendorAccountId'] as String? ?? '',
      email: json['email'] as String? ?? '',
      expiresAt: expires != null ? DateTime.tryParse(expires) : null,
    );
  }
}

/// Tipos de error de autenticación, para mapear a mensajes localizados en la UI.
enum VendorAuthErrorType {
  /// Credenciales inválidas o cuenta no habilitada para login.
  invalidCredentials,

  /// OTP inválido o expirado.
  invalidOtp,

  /// Se superó el límite de intentos/registros.
  rateLimited,

  /// El email ya está registrado y verificado.
  emailTaken,

  /// El refreshToken es inválido o expiró: la sesión terminó.
  sessionExpired,

  /// Error de red / sin conexión.
  network,

  /// Cualquier otro error del backend.
  unknown,
}

/// Excepción de la capa de autenticación del vendor.
class VendorAuthException implements Exception {
  const VendorAuthException(this.type, [this.message]);

  final VendorAuthErrorType type;

  /// Mensaje crudo del backend (para logging/diagnóstico, no para mostrar).
  final String? message;

  @override
  String toString() => 'VendorAuthException($type, $message)';
}
