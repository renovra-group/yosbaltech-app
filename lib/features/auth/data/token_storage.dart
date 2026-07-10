import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../domain/vendor_session.dart';

/// Almacenamiento seguro de la sesión del vendor.
///
/// Usa `flutter_secure_storage` (Keychain en iOS, EncryptedSharedPreferences
/// en Android) para persistir la sesión completa (tokens + perfil) entre
/// ejecuciones de la app, de modo que se pueda restaurar y refrescar al
/// arrancar sin obligar al usuario a volver a iniciar sesión.
class TokenStorage {
  TokenStorage([FlutterSecureStorage? storage])
    : _storage =
          storage ??
          const FlutterSecureStorage(
            aOptions: AndroidOptions(encryptedSharedPreferences: true),
          );

  final FlutterSecureStorage _storage;

  static const _kSession = 'vendor_session';

  // Claves de versiones anteriores (solo tokens), se limpian en [clear].
  static const _kLegacyAccessToken = 'vendor_access_token';
  static const _kLegacyRefreshToken = 'vendor_refresh_token';

  /// Persiste la sesión completa recién autenticada o refrescada.
  Future<void> saveSession(VendorSession session) async {
    await _storage.write(key: _kSession, value: jsonEncode(session.toJson()));
  }

  /// Restaura la sesión persistida, o `null` si no hay ninguna guardada.
  ///
  /// Cualquier fallo (almacenamiento no disponible, JSON corrupto) se trata
  /// como "sin sesión" para no bloquear el arranque de la app.
  Future<VendorSession?> readSession() async {
    try {
      final raw = await _storage.read(key: _kSession);
      if (raw == null || raw.isEmpty) return null;
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return VendorSession.fromJson(decoded);
      }
    } catch (_) {
      // Almacenamiento no disponible o sesión corrupta: se ignora.
    }
    return null;
  }

  /// Atajo para leer solo el `refreshToken` persistido.
  Future<String?> readRefreshToken() async =>
      (await readSession())?.refreshToken;

  /// Borra la sesión (logout), incluidas las claves heredadas.
  Future<void> clear() async {
    await _storage.delete(key: _kSession);
    await _storage.delete(key: _kLegacyAccessToken);
    await _storage.delete(key: _kLegacyRefreshToken);
  }
}
