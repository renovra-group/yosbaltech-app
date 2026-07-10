import 'package:flutter/foundation.dart';
import 'package:onesignal_flutter/onesignal_flutter.dart';

import '../config/app_config.dart';

/// Datos de deep-link que llegan en el `additionalData` del push
/// (`{ action, linkId }`, ver notificaciones-clientes.md §1).
typedef NotificationOpenHandler = void Function(String? action, String? linkId);

/// Inicialización y manejo de notificaciones push con OneSignal.
///
/// El backend dirige cada push por *external id* (`vendor:<vendorAccountId>`),
/// así que tras el login se debe llamar a [setExternalUserId] y a
/// [clearExternalUserId] al cerrar sesión. No se sincroniza ningún token con el
/// backend: el targeting es 100% por external id.
abstract final class NotificationService {
  /// Callback invocado al tocar una notificación. Lo registra la capa de UI
  /// (`app.dart`) cuando el router ya está disponible para navegar.
  static NotificationOpenHandler? onOpenLink;

  /// Deep-link recibido antes de que [onOpenLink] estuviera registrado
  /// (p. ej. la app se abre desde cero al tocar un push). Se drena una vez que
  /// la UI está lista.
  static ({String? action, String? linkId})? _pendingLink;

  /// Indica si OneSignal quedó inicializado (App ID válido).
  static bool _initialized = false;

  static bool get _hasCredentials =>
      AppConfig.oneSignalAppId != AppConfig.oneSignalPlaceholder;

  /// Inicializa OneSignal. Llamar una sola vez al arrancar la app.
  ///
  /// No hace nada si el App ID sigue siendo el placeholder, para que la app
  /// funcione en desarrollo sin credenciales.
  static Future<void> init() async {
    if (!_hasCredentials) {
      debugPrint(
        'OneSignal: App ID no configurado, se omite la inicialización. '
        'Defínelo en .env.<entorno> o con --dart-define=ONESIGNAL_APP_ID=xxxx',
      );
      return;
    }

    if (kDebugMode) {
      OneSignal.Debug.setLogLevel(OSLogLevel.verbose);
    }

    OneSignal.initialize(AppConfig.oneSignalAppId);
    _initialized = true;

    // Solicita permiso de notificaciones (iOS y Android 13+).
    await OneSignal.Notifications.requestPermission(false);

    OneSignal.Notifications.addClickListener(_onNotificationClick);
    OneSignal.Notifications.addForegroundWillDisplayListener(
      _onForegroundWillDisplay,
    );
  }

  /// Vincula la identidad del vendor en OneSignal para recibir push dirigidos.
  /// El external id sigue la convención del backend: `vendor:<vendorAccountId>`.
  static void setExternalUserId(String vendorAccountId) {
    if (!_initialized || vendorAccountId.isEmpty) return;
    OneSignal.login('vendor:$vendorAccountId');
  }

  /// Desvincula la identidad al cerrar sesión para dejar de recibir push.
  static void clearExternalUserId() {
    if (!_initialized) return;
    OneSignal.logout();
  }

  /// Registra el handler de deep-link y drena cualquier click pendiente que
  /// haya llegado durante el arranque en frío.
  static void registerOpenHandler(NotificationOpenHandler handler) {
    onOpenLink = handler;
    final pending = _pendingLink;
    if (pending != null) {
      _pendingLink = null;
      handler(pending.action, pending.linkId);
    }
  }

  static void _onNotificationClick(OSNotificationClickEvent event) {
    final data = event.notification.additionalData;
    final action = data?['action'] as String?;
    final linkId = data?['linkId'] as String?;
    debugPrint('OneSignal: push abierto -> action=$action linkId=$linkId');

    final handler = onOpenLink;
    if (handler != null) {
      handler(action, linkId);
    } else {
      // La UI aún no registró el handler (cold-start): lo guardamos.
      _pendingLink = (action: action, linkId: linkId);
    }
  }

  static void _onForegroundWillDisplay(OSNotificationWillDisplayEvent event) {
    // Por defecto se muestra la notificación también en primer plano.
    event.notification.display();
  }
}
