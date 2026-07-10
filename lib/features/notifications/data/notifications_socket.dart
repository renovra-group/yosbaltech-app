import 'package:flutter/foundation.dart';
import 'package:socket_io_client/socket_io_client.dart' as io;

import '../domain/vendor_link_notification.dart';

/// Cliente WebSocket (Socket.IO v4) del namespace `/notifications`.
///
/// Recibe en vivo los eventos `vendor-link` mientras la app está abierta. La
/// autenticación va en el handshake como `auth: { token }` con el mismo
/// `accessToken` del login; el servidor une el socket a su sala según el JWT.
class NotificationsSocket {
  io.Socket? _socket;

  /// Abre (o reabre) la conexión. Cierra cualquier socket previo para evitar
  /// duplicados al re-loguear o tras refrescar el token.
  void connect({
    required String baseUrl,
    required String accessToken,
    required void Function(VendorLinkNotification) onEvent,
  }) {
    disconnect();

    final socket = io.io(
      '$baseUrl/notifications',
      io.OptionBuilder()
          .setTransports(['websocket'])
          .setAuth({'token': accessToken})
          .build(),
    );

    socket.on('vendor-link', (data) {
      if (data is Map) {
        onEvent(
          VendorLinkNotification.fromJson(Map<String, dynamic>.from(data)),
        );
      }
    });

    if (kDebugMode) {
      socket.onConnect((_) => debugPrint('NotificationsSocket: conectado'));
      socket.onConnectError(
        (err) => debugPrint('NotificationsSocket: error de conexión $err'),
      );
      socket.onDisconnect((_) => debugPrint('NotificationsSocket: desconectado'));
    }

    _socket = socket;
  }

  /// Cierra y libera el socket actual, si existe.
  void disconnect() {
    _socket?.dispose();
    _socket = null;
  }
}
