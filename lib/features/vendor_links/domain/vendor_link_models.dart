// Modelos de dominio para la vinculación entre una cuenta vendor y los
// subscribers de YosbalTech. Ver `VENDOR-ONBOARDING-GUIDE.md` §2.5 y §3.3.

/// Estado de una relación `VendorSubscriberLink`.
///
/// Refleja el enum del backend: PENDING, ACTIVE, SUSPENDED, REVOKED, REJECTED.
enum LinkStatus {
  pending,
  active,
  suspended,
  revoked,
  rejected,
  unknown;

  factory LinkStatus.fromJson(String? value) {
    return switch (value?.toUpperCase()) {
      'PENDING' => LinkStatus.pending,
      'ACTIVE' => LinkStatus.active,
      'SUSPENDED' => LinkStatus.suspended,
      'REVOKED' => LinkStatus.revoked,
      'REJECTED' => LinkStatus.rejected,
      _ => LinkStatus.unknown,
    };
  }

  String get apiValue {
    return switch (this) {
      LinkStatus.pending => 'PENDING',
      LinkStatus.active => 'ACTIVE',
      LinkStatus.suspended => 'SUSPENDED',
      LinkStatus.revoked => 'REVOKED',
      LinkStatus.rejected => 'REJECTED',
      LinkStatus.unknown => '',
    };
  }
}

/// Actor que originó la solicitud de vínculo. `PROVIDER` = la empresa/subscriber.
enum RequestedBy {
  vendor,
  provider,
  unknown;

  factory RequestedBy.fromJson(String? value) {
    return switch (value?.toUpperCase()) {
      'VENDOR' => RequestedBy.vendor,
      'PROVIDER' => RequestedBy.provider,
      _ => RequestedBy.unknown,
    };
  }
}

/// Subscriber visible en el directorio del vendor, anotado con el estado del
/// vínculo existente para esta cuenta.
class SubscriberDirectoryItem {
  const SubscriberDirectoryItem({
    required this.id,
    required this.companyName,
    required this.canRequest,
    this.linkId,
    this.linkStatus,
  });

  final String id;
  final String companyName;
  final String? linkId;
  final LinkStatus? linkStatus;
  final bool canRequest;

  factory SubscriberDirectoryItem.fromJson(Map<String, dynamic> json) {
    final rawStatus = json['linkStatus'] as String?;
    return SubscriberDirectoryItem(
      id: json['id'] as String? ?? '',
      companyName: json['companyName'] as String? ?? '',
      linkId: json['linkId'] as String?,
      linkStatus: rawStatus == null ? null : LinkStatus.fromJson(rawStatus),
      canRequest: json['canRequest'] as bool? ?? false,
    );
  }
}

/// Resumen del subscriber embebido en un link.
class VendorLinkSubscriber {
  const VendorLinkSubscriber({
    required this.id,
    required this.companyName,
    this.email,
  });

  final String id;
  final String companyName;
  final String? email;

  factory VendorLinkSubscriber.fromJson(Map<String, dynamic> json) {
    return VendorLinkSubscriber(
      id: json['id'] as String? ?? '',
      companyName: json['companyName'] as String? ?? '',
      email: json['email'] as String?,
    );
  }
}

/// Link entre la cuenta master del vendor y un subscriber.
class VendorLink {
  const VendorLink({
    required this.id,
    required this.subscriberId,
    required this.status,
    required this.requestedBy,
    this.message,
    this.subscriber,
  });

  final String id;
  final String subscriberId;
  final LinkStatus status;
  final RequestedBy requestedBy;
  final String? message;
  final VendorLinkSubscriber? subscriber;

  bool get isActive => status == LinkStatus.active;

  bool get isPendingSubscriberInvite =>
      status == LinkStatus.pending && requestedBy == RequestedBy.provider;

  factory VendorLink.fromJson(Map<String, dynamic> json) {
    final subscriber = json['subscriber'];
    return VendorLink(
      id: json['id'] as String? ?? '',
      subscriberId: json['subscriberId'] as String? ?? '',
      status: LinkStatus.fromJson(json['status'] as String?),
      requestedBy: RequestedBy.fromJson(json['requestedBy'] as String?),
      message: json['message'] as String?,
      subscriber: subscriber is Map<String, dynamic>
          ? VendorLinkSubscriber.fromJson(subscriber)
          : null,
    );
  }
}

enum VendorLinksErrorType {
  unauthorized,
  network,
  conflict,
  forbidden,
  unknown,
}

/// Excepción tipada para acciones de vinculación vendor-subscriber.
class VendorLinksException implements Exception {
  const VendorLinksException(this.type, [this.message]);

  final VendorLinksErrorType type;
  final String? message;

  @override
  String toString() => 'VendorLinksException($type, $message)';
}
