import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';
import '../../auth/application/vendor_auth_provider.dart';
import '../../vendor_links/application/vendor_links_provider.dart';
import '../data/notifications_socket.dart';
import '../domain/vendor_link_notification.dart';

/// Cliente WebSocket compartido (una sola instancia por app).
final _notificationsSocketProvider = Provider<NotificationsSocket>((ref) {
  final socket = NotificationsSocket();
  ref.onDispose(socket.disconnect);
  return socket;
});

/// Gestiona la conexión WebSocket ligada a la sesión y expone el último evento
/// `vendor-link` recibido (para que la UI muestre el modal global de feedback).
///
/// Se (re)conecta automáticamente cuando cambia el `accessToken` de la sesión
/// (login o refresh) y se desconecta al cerrar sesión. Al recibir un evento
/// invalida las listas de vinculación para que la UI se refresque sola.
class NotificationsController extends Notifier<VendorLinkNotification?> {
  @override
  VendorLinkNotification? build() {
    final socket = ref.watch(_notificationsSocketProvider);

    // Se reejecuta al cambiar el token: conecta con sesión, desconecta sin ella.
    final token = ref.watch(
      vendorAuthControllerProvider.select((s) => s.value?.accessToken),
    );

    if (token == null || token.isEmpty) {
      socket.disconnect();
      return null;
    }

    socket.connect(
      baseUrl: AppConfig.apiBaseUrl,
      accessToken: token,
      onEvent: _handleEvent,
    );
    return null;
  }

  void _handleEvent(VendorLinkNotification notification) {
    // Refresca las listas afectadas por el cambio de estado del vínculo.
    ref
      ..invalidate(vendorLinksProvider)
      ..invalidate(pendingVendorInvitesProvider)
      ..invalidate(subscribersDirectoryProvider)
      ..invalidate(hasActiveLinkProvider);
    // Publica el evento para que un listener de UI muestre el feedback global.
    state = notification;
  }
}

final notificationsControllerProvider =
    NotifierProvider<NotificationsController, VendorLinkNotification?>(
      NotificationsController.new,
    );
