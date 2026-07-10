import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

/// Configuración global de la app.
///
/// Las credenciales se resuelven en este orden de prioridad:
///   1. `--dart-define` (override en build/CI, gana siempre).
///   2. Archivo `.env.<entorno>` cargado en runtime con flutter_dotenv.
///   3. Placeholder por defecto (permite correr la app sin credenciales).
///
/// El entorno se elige al compilar:
///   flutter run --dart-define=ENV=dev    (por defecto)
///   flutter run --dart-define=ENV=prod
abstract final class AppConfig {
  static const String appName = 'YosbalTech App';

  /// Placeholder que indica "OneSignal sin configurar".
  static const String oneSignalPlaceholder = 'YOUR_ONESIGNAL_APP_ID';

  /// Entorno activo: `dev` (default) o `prod`. Se inyecta con --dart-define=ENV.
  static const String environment = String.fromEnvironment(
    'ENV',
    defaultValue: 'dev',
  );

  // Overrides opcionales por --dart-define (cadena vacía => no hay override).
  static const String _oneSignalDefine = String.fromEnvironment(
    'ONESIGNAL_APP_ID',
  );
  static const String _apiBaseUrlDefine = String.fromEnvironment(
    'API_BASE_URL',
  );

  /// Carga el archivo `.env` correspondiente al entorno activo.
  ///
  /// Llamar una sola vez en `main()` antes de usar cualquier credencial.
  /// Si el archivo no existe o falla, la app sigue funcionando con los
  /// valores de `--dart-define` o los placeholders por defecto.
  static Future<void> load() async {
    final fileName = environment == 'prod' ? '.env.prod' : '.env.dev';
    try {
      await dotenv.load(fileName: fileName);
    } catch (e) {
      // Sin archivo .env: degradamos a --dart-define / placeholders.
      dotenv.loadFromString(envString: '', isOptional: true);
      debugPrint('AppConfig: no se pudo cargar "$fileName" ($e).');
    }
  }

  /// Lee una clave del .env cargado, de forma segura si aún no se inicializó.
  static String? _env(String key) =>
      dotenv.isInitialized ? dotenv.maybeGet(key) : null;

  /// App ID de OneSignal. Devuelve el placeholder si no está configurado.
  static String get oneSignalAppId {
    if (_oneSignalDefine.isNotEmpty) return _oneSignalDefine;
    final value = _env('ONESIGNAL_APP_ID');
    return (value != null && value.isNotEmpty) ? value : oneSignalPlaceholder;
  }

  /// URL base del backend, garantizada sin barra final.
  static String get apiBaseUrl {
    final raw = _apiBaseUrlDefine.isNotEmpty
        ? _apiBaseUrlDefine
        : (_env('API_BASE_URL') ?? 'https://api.yosbaltech.com');
    return raw.endsWith('/') ? raw.substring(0, raw.length - 1) : raw;
  }
}
