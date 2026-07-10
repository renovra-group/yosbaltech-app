/// Evento de dominio `vendor-link` emitido por el backend tanto por WebSocket
/// como por push (ver notificaciones-clientes.md §1).
///
/// `title` y `body` vienen listos para mostrar (en español); `action` permite
/// reaccionar en la UI (refrescar listas, navegar, etc.).
class VendorLinkNotification {
  const VendorLinkNotification({
    required this.action,
    required this.linkId,
    required this.title,
    required this.body,
    this.vendorAccountId,
    this.subscriberId,
    this.vendorName,
    this.companyName,
    this.message,
  });

  final String action;
  final String linkId;
  final String title;
  final String body;
  final String? vendorAccountId;
  final String? subscriberId;
  final String? vendorName;
  final String? companyName;
  final String? message;

  factory VendorLinkNotification.fromJson(Map<String, dynamic> json) {
    return VendorLinkNotification(
      action: json['action'] as String? ?? '',
      linkId: json['linkId'] as String? ?? '',
      title: json['title'] as String? ?? '',
      body: json['body'] as String? ?? '',
      vendorAccountId: json['vendorAccountId'] as String?,
      subscriberId: json['subscriberId'] as String?,
      vendorName: json['vendorName'] as String?,
      companyName: json['companyName'] as String?,
      message: json['message'] as String?,
    );
  }
}
