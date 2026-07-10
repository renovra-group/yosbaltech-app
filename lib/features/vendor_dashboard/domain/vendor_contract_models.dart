// Modelos para contratos del vendor por tenant (`VENDOR-ONBOARDING-GUIDE.md` §6).

class VendorContractsPage {
  const VendorContractsPage({
    required this.contracts,
    required this.page,
    required this.limit,
    required this.total,
    required this.totalPages,
  });

  final List<VendorContract> contracts;
  final int page;
  final int limit;
  final int total;
  final int totalPages;

  bool get hasMore => page < totalPages;

  factory VendorContractsPage.fromJson(Map<String, dynamic> json) {
    final meta = _map(json['meta']);
    final rawData = json['data'];
    final contracts = rawData is List
        ? rawData
              .whereType<Map<String, dynamic>>()
              .map(VendorContract.fromJson)
              .toList(growable: false)
        : const <VendorContract>[];

    return VendorContractsPage(
      contracts: contracts,
      page: _int(meta['page'], fallback: 1),
      limit: _int(meta['limit'], fallback: contracts.length),
      total: _int(meta['total']),
      totalPages: _int(meta['totalPages'], fallback: 1),
    );
  }
}

class VendorContract {
  const VendorContract({
    required this.id,
    required this.number,
    required this.status,
    this.notes,
    this.startDate,
    this.endDate,
    this.total,
    this.progressPct,
    this.pdfUrl,
    this.quote,
    this.details = const [],
  });

  final String id;
  final String number;
  final String status;
  final String? notes;
  final DateTime? startDate;
  final DateTime? endDate;
  final double? total;
  final int? progressPct;
  final String? pdfUrl;
  final VendorContractQuote? quote;
  final List<VendorContractDetail> details;

  String get displayName {
    final customerName = quote?.customer?.name;
    if (customerName != null && customerName.isNotEmpty) return customerName;
    if (notes != null && notes!.trim().isNotEmpty) return notes!.trim();
    return number;
  }

  /// Direcciones de los servicios (housing) concatenadas por comas, sin
  /// duplicados. Vacío si ningún servicio tiene dirección.
  String get serviceAddresses {
    final seen = <String>{};
    final result = <String>[];
    for (final detail in details) {
      final address = detail.detailQuote?.quoteHousing?.address?.trim();
      if (address == null || address.isEmpty) continue;
      if (seen.add(address.toLowerCase())) result.add(address);
    }
    return result.join(', ');
  }

  /// Nombres de los productos/servicios del contrato, sin duplicados.
  String get serviceNames {
    final seen = <String>{};
    final result = <String>[];
    for (final detail in details) {
      final name = detail.product?.name.trim();
      if (name == null || name.isEmpty) continue;
      if (seen.add(name.toLowerCase())) result.add(name);
    }
    return result.join(', ');
  }

  /// Avance del contrato: usa `progressPct` si viene del API (§6.1) o lo
  /// calcula desde las líneas de servicio (§6.2), igual que el backend.
  int get computedProgressPct {
    if (progressPct != null) return progressPct!.clamp(0, 100);
    final billable = details.where((detail) {
      final status = detail.status.toUpperCase();
      return status != 'CANCELLED' && status != 'CANCELED';
    }).length;
    if (billable == 0) return 0;
    final delivered = details
        .where((detail) => detail.status.toUpperCase() == 'DELIVERED')
        .length;
    return ((delivered / billable) * 100).round().clamp(0, 100);
  }

  double get progress => computedProgressPct / 100;

  /// Agrupa las líneas de servicio por propiedad/cliente de ejecución.
  ///
  /// El API expone un `quote.customer` por contrato y una propiedad
  /// (`detailQuote.quoteHousing`) por línea; cada propiedad se trata como un
  /// "sitio/cliente" seleccionable en la UI.
  List<VendorContractSite> get sites {
    final groups = <String, List<VendorContractDetail>>{};
    final order = <String>[];

    for (final detail in details) {
      final key = detail.siteKey;
      final bucket = groups.putIfAbsent(key, () {
        order.add(key);
        return <VendorContractDetail>[];
      });
      bucket.add(detail);
    }

    return [
      for (final key in order)
        VendorContractSite(
          id: key,
          customer: quote?.customer,
          housing: groups[key]!.first.detailQuote?.quoteHousing,
          details: List.unmodifiable(groups[key]!),
        ),
    ];
  }

  VendorContractSite? siteById(String siteId) {
    for (final site in sites) {
      if (site.id == siteId) return site;
    }
    return null;
  }

  VendorContract copyWith({
    String? id,
    String? number,
    String? status,
    String? notes,
    DateTime? startDate,
    DateTime? endDate,
    double? total,
    int? progressPct,
    String? pdfUrl,
    VendorContractQuote? quote,
    List<VendorContractDetail>? details,
  }) {
    return VendorContract(
      id: id ?? this.id,
      number: number ?? this.number,
      status: status ?? this.status,
      notes: notes ?? this.notes,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      total: total ?? this.total,
      progressPct: progressPct ?? this.progressPct,
      pdfUrl: pdfUrl ?? this.pdfUrl,
      quote: quote ?? this.quote,
      details: details ?? this.details,
    );
  }

  factory VendorContract.fromJson(Map<String, dynamic> json) {
    final quote = json['quote'];
    final details = json['details'];
    return VendorContract(
      id: _string(json['id']),
      number: _string(json['number']),
      status: _string(json['status']),
      notes: json['notes'] as String?,
      startDate: _date(json['startDate']),
      endDate: _date(json['endDate']),
      total: _double(json['total']),
      progressPct: json['progressPct'] == null
          ? null
          : _int(json['progressPct']),
      pdfUrl: json['pdfUrl'] as String?,
      quote: quote is Map<String, dynamic>
          ? VendorContractQuote.fromJson(quote)
          : null,
      details: details is List
          ? details
                .whereType<Map<String, dynamic>>()
                .map(VendorContractDetail.fromJson)
                .toList(growable: false)
          : const [],
    );
  }
}

/// Transiciones de estado que el vendor puede disparar (§6.4).
///
/// Solo estas son válidas en el backend:
/// - `PENDING_APPROVAL` → `ACTIVE` | `CANCELLED`
/// - `ACTIVE` → `IN_PROGRESS`
/// - `IN_PROGRESS` → `COMPLETED`
///
/// `DRAFT` es exclusivo del subscriber: el vendor lo ve, pero no puede
/// aceptarlo ni rechazarlo hasta que pase a `PENDING_APPROVAL`.
abstract final class VendorContractStatusTransitions {
  /// Estados desde los que el vendor aún puede avanzar o rechazar.
  static bool canChange(String status) {
    final normalized = status.toUpperCase();
    return normalized == 'PENDING_APPROVAL' ||
        normalized == 'ACTIVE' ||
        normalized == 'IN_PROGRESS';
  }

  /// Pendiente de decisión del vendor (aceptar / rechazar).
  static bool isAwaitingDecision(String status) {
    return status.toUpperCase() == 'PENDING_APPROVAL';
  }

  /// Borrador: visible, pero aún no accionable por el vendor.
  static bool isDraft(String status) => status.toUpperCase() == 'DRAFT';

  /// Contrato rechazado (`CANCELLED`) — ya no se puede modificar.
  static bool isRejected(String status) {
    final normalized = status.toUpperCase();
    return normalized == 'CANCELLED' || normalized == 'CANCELED';
  }

  /// Aceptar / avanzar (gesto endToStart).
  static String? forwardStatus(String current) {
    return switch (current.toUpperCase()) {
      'PENDING_APPROVAL' => 'ACTIVE',
      'ACTIVE' => 'IN_PROGRESS',
      'IN_PROGRESS' => 'COMPLETED',
      _ => null,
    };
  }

  /// Rechazar (gesto startToEnd) — solo desde `PENDING_APPROVAL`.
  static String? rejectStatus(String current) {
    return isAwaitingDecision(current) ? 'CANCELLED' : null;
  }
}

class VendorContractQuote {
  const VendorContractQuote({this.id, this.number, this.customer});

  final String? id;
  final String? number;
  final VendorContractCustomer? customer;

  factory VendorContractQuote.fromJson(Map<String, dynamic> json) {
    final customer = json['customer'];
    return VendorContractQuote(
      id: json['id'] as String?,
      number: json['number'] as String?,
      customer: customer is Map<String, dynamic>
          ? VendorContractCustomer.fromJson(customer)
          : null,
    );
  }
}

class VendorContractCustomer {
  const VendorContractCustomer({
    required this.id,
    required this.name,
    this.code,
    this.type,
    this.firstName,
    this.lastName,
    this.companyName,
    this.taxId,
    this.email,
    this.phone,
    this.address,
    this.latitude,
    this.longitude,
    this.city,
    this.country,
  });

  final String id;
  final String name;
  final String? code;
  final String? type;
  final String? firstName;
  final String? lastName;
  final String? companyName;
  final String? taxId;
  final String? email;
  final String? phone;
  final String? address;
  final double? latitude;
  final double? longitude;
  final VendorGeoLabel? city;
  final VendorGeoLabel? country;

  bool get hasLocation => latitude != null && longitude != null;

  factory VendorContractCustomer.fromJson(Map<String, dynamic> json) {
    final firstName = json['firstName'] as String?;
    final lastName = json['lastName'] as String?;
    final companyName = json['companyName'] as String?;
    final fullName = [
      firstName,
      lastName,
    ].where((part) => part != null && part.trim().isNotEmpty).join(' ');
    final fallbackName = companyName?.trim().isNotEmpty == true
        ? companyName!.trim()
        : fullName;
    final city = json['city'];
    final country = json['country'];

    return VendorContractCustomer(
      id: _string(json['id']),
      name: _string(json['name']).isNotEmpty
          ? _string(json['name'])
          : fallbackName,
      code: json['code'] as String?,
      type: json['type'] as String?,
      firstName: firstName,
      lastName: lastName,
      companyName: companyName,
      taxId: json['taxId'] as String?,
      email: json['email'] as String?,
      phone: json['phone'] as String?,
      address: json['address'] as String?,
      latitude: _double(json['latitude']),
      longitude: _double(json['longitude']),
      city: city is Map<String, dynamic> ? VendorGeoLabel.fromJson(city) : null,
      country: country is Map<String, dynamic>
          ? VendorGeoLabel.fromJson(country)
          : null,
    );
  }
}

class VendorGeoLabel {
  const VendorGeoLabel({
    required this.id,
    required this.name,
    this.code,
    this.stateCode,
    this.stateName,
  });

  final String id;
  final String name;
  final String? code;
  final String? stateCode;
  final String? stateName;

  factory VendorGeoLabel.fromJson(Map<String, dynamic> json) {
    return VendorGeoLabel(
      id: _string(json['id']),
      name: _string(json['name']),
      code: json['code'] as String?,
      stateCode: json['stateCode'] as String?,
      stateName: json['stateName'] as String?,
    );
  }
}

class VendorContractDetail {
  const VendorContractDetail({
    required this.id,
    required this.status,
    this.quantity,
    this.unitPrice,
    this.subtotal,
    this.product,
    this.detailQuote,
    this.evidence,
    this.extraServices = const [],
  });

  final String id;
  final String status;
  final double? quantity;
  final double? unitPrice;
  final double? subtotal;
  final VendorContractProduct? product;
  final VendorContractDetailQuote? detailQuote;
  final VendorServiceEvidence? evidence;
  final List<VendorContractExtraService> extraServices;

  bool get isTerminal {
    final normalized = status.toUpperCase();
    return normalized == 'DELIVERED' ||
        normalized == 'CANCELLED' ||
        normalized == 'CANCELED';
  }

  bool get isPendingWork {
    final normalized = status.toUpperCase();
    return normalized == 'PENDING' || normalized == 'IN_PROGRESS';
  }

  /// Clave estable para agrupar por propiedad; cae al cliente o a un bucket
  /// genérico cuando la línea no trae `quoteHousing`.
  String get siteKey {
    final housingId = detailQuote?.quoteHousing?.id.trim();
    if (housingId != null && housingId.isNotEmpty) return 'housing:$housingId';
    return 'customer';
  }

  factory VendorContractDetail.fromJson(Map<String, dynamic> json) {
    final product = json['product'];
    final detailQuote = json['detailQuote'];
    final evidence = json['evidence'];
    final extraServices = json['extraServices'];
    return VendorContractDetail(
      id: _string(json['id']),
      status: _string(json['status']),
      quantity: _double(json['quantity']),
      unitPrice: _double(json['unitPrice']),
      subtotal: _double(json['subtotal']),
      product: product is Map<String, dynamic>
          ? VendorContractProduct.fromJson(product)
          : null,
      detailQuote: detailQuote is Map<String, dynamic>
          ? VendorContractDetailQuote.fromJson(detailQuote)
          : null,
      evidence: evidence is Map<String, dynamic>
          ? VendorServiceEvidence.fromJson(evidence)
          : null,
      extraServices: extraServices is List
          ? extraServices
                .whereType<Map<String, dynamic>>()
                .map(VendorContractExtraService.fromJson)
                .toList(growable: false)
          : const [],
    );
  }
}

/// Sitio/cliente de ejecución dentro de un contrato (propiedad o cliente).
class VendorContractSite {
  const VendorContractSite({
    required this.id,
    required this.details,
    this.customer,
    this.housing,
  });

  final String id;
  final VendorContractCustomer? customer;
  final VendorQuoteHousing? housing;
  final List<VendorContractDetail> details;

  String get title {
    final address = housing?.address?.trim();
    if (address != null && address.isNotEmpty) return address;
    final type = housing?.typeHousing?.description?.trim();
    if (type != null && type.isNotEmpty) return type;
    final customerName = customer?.name.trim();
    if (customerName != null && customerName.isNotEmpty) return customerName;
    return 'Cliente';
  }

  String? get subtitle {
    final customerName = customer?.name.trim();
    final type = housing?.typeHousing?.description?.trim();
    final address = housing?.address?.trim();

    if (customerName != null &&
        customerName.isNotEmpty &&
        customerName.toLowerCase() != title.toLowerCase()) {
      if (type != null &&
          type.isNotEmpty &&
          type.toLowerCase() != title.toLowerCase()) {
        return '$customerName · $type';
      }
      return customerName;
    }

    if (type != null &&
        type.isNotEmpty &&
        type.toLowerCase() != title.toLowerCase()) {
      return type;
    }

    if (address != null &&
        address.isNotEmpty &&
        address.toLowerCase() != title.toLowerCase()) {
      return address;
    }

    return customer?.address?.trim().isNotEmpty == true
        ? customer!.address!.trim()
        : null;
  }

  List<VendorContractDetail> get pendingDetails =>
      details.where((detail) => detail.isPendingWork).toList(growable: false);

  int get pendingCount => pendingDetails.length;

  int get totalCount => details.length;
}

class VendorExtraServiceCatalogItem {
  const VendorExtraServiceCatalogItem({
    required this.id,
    required this.name,
    this.curPrice,
  });

  final String id;
  final String name;
  final double? curPrice;

  factory VendorExtraServiceCatalogItem.fromJson(Map<String, dynamic> json) {
    return VendorExtraServiceCatalogItem(
      id: _string(json['id']),
      name: _string(json['name']),
      curPrice: _double(json['curPrice']),
    );
  }
}

class VendorContractExtraService {
  const VendorContractExtraService({
    required this.extraServiceId,
    this.description,
    this.beforeImages = const [],
    this.afterImages = const [],
    this.price,
    this.updatedAt,
  });

  final String extraServiceId;
  final String? description;
  final List<String> beforeImages;
  final List<String> afterImages;
  final double? price;
  final DateTime? updatedAt;

  String get displayDescription => description?.trim() ?? '';

  VendorContractExtraService copyWith({
    String? extraServiceId,
    String? description,
    List<String>? beforeImages,
    List<String>? afterImages,
    double? price,
    DateTime? updatedAt,
  }) {
    return VendorContractExtraService(
      extraServiceId: extraServiceId ?? this.extraServiceId,
      description: description ?? this.description,
      beforeImages: beforeImages ?? this.beforeImages,
      afterImages: afterImages ?? this.afterImages,
      price: price ?? this.price,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() {
    final trimmedDescription = description?.trim();
    return {
      'extraServiceId': extraServiceId,
      if (trimmedDescription != null && trimmedDescription.isNotEmpty)
        'description': trimmedDescription,
      'beforeImages': beforeImages,
      'afterImages': afterImages,
      if (price != null) 'price': price,
    };
  }

  factory VendorContractExtraService.fromJson(Map<String, dynamic> json) {
    return VendorContractExtraService(
      extraServiceId: _string(json['extraServiceId']),
      description: json['description'] as String?,
      beforeImages: _stringList(json['beforeImages']),
      afterImages: _stringList(json['afterImages']),
      price: _double(json['price']),
      updatedAt: _date(json['updatedAt']),
    );
  }
}

class VendorContractProduct {
  const VendorContractProduct({
    required this.id,
    required this.name,
    this.sku,
    this.type,
  });

  final String id;
  final String name;
  final String? sku;
  final String? type;

  factory VendorContractProduct.fromJson(Map<String, dynamic> json) {
    return VendorContractProduct(
      id: _string(json['id']),
      name: _string(json['name']),
      sku: json['sku'] as String?,
      type: json['type'] as String?,
    );
  }
}

class VendorContractDetailQuote {
  const VendorContractDetailQuote({this.quoteHousing});

  final VendorQuoteHousing? quoteHousing;

  factory VendorContractDetailQuote.fromJson(Map<String, dynamic> json) {
    final quoteHousing = json['quoteHousing'];
    return VendorContractDetailQuote(
      quoteHousing: quoteHousing is Map<String, dynamic>
          ? VendorQuoteHousing.fromJson(quoteHousing)
          : null,
    );
  }
}

class VendorQuoteHousing {
  const VendorQuoteHousing({
    required this.id,
    this.address,
    this.notes,
    this.typeHousing,
  });

  final String id;
  final String? address;
  final String? notes;
  final VendorTypeHousing? typeHousing;

  factory VendorQuoteHousing.fromJson(Map<String, dynamic> json) {
    final typeHousing = json['typeHousing'];
    return VendorQuoteHousing(
      id: _string(json['id']),
      address: json['address'] as String?,
      notes: json['notes'] as String?,
      typeHousing: typeHousing is Map<String, dynamic>
          ? VendorTypeHousing.fromJson(typeHousing)
          : null,
    );
  }
}

class VendorTypeHousing {
  const VendorTypeHousing({this.description});

  final String? description;

  factory VendorTypeHousing.fromJson(Map<String, dynamic> json) {
    return VendorTypeHousing(description: json['description'] as String?);
  }
}

class VendorServiceEvidence {
  const VendorServiceEvidence({
    this.beforeImages = const [],
    this.afterImages = const [],
    this.comments,
    this.updatedAt,
  });

  final List<String> beforeImages;
  final List<String> afterImages;
  final String? comments;
  final DateTime? updatedAt;

  factory VendorServiceEvidence.fromJson(Map<String, dynamic> json) {
    return VendorServiceEvidence(
      beforeImages: _stringList(json['beforeImages']),
      afterImages: _stringList(json['afterImages']),
      comments: json['comments'] as String?,
      updatedAt: _date(json['updatedAt']),
    );
  }
}

/// Transiciones de una línea de servicio que el vendor puede ejecutar (§6.6).
abstract final class VendorServiceStatusTransitions {
  /// Evidencia, extras y fotos en contratos aceptados (§6.5).
  /// `COMPLETED` queda abierto para subir fotos del "después" al cerrar.
  static bool canDocumentEvidence(String contractStatus) {
    return switch (contractStatus.toUpperCase()) {
      'ACTIVE' || 'IN_PROGRESS' || 'ON_HOLD' || 'COMPLETED' => true,
      _ => false,
    };
  }

  static bool isContractClosed(String contractStatus) {
    final normalized = contractStatus.toUpperCase();
    return normalized == 'COMPLETED' ||
        normalized == 'DONE' ||
        normalized == 'CANCELLED' ||
        normalized == 'CANCELED';
  }

  static bool canChange({
    required String contractStatus,
    required String detailStatus,
  }) {
    final contract = contractStatus.toUpperCase();
    if (contract != 'ACTIVE' && contract != 'IN_PROGRESS') return false;
    return nextStatuses(detailStatus).isNotEmpty;
  }

  static List<String> nextStatuses(String current) {
    return switch (current.toUpperCase()) {
      'PENDING' => const ['IN_PROGRESS', 'DELIVERED', 'CANCELLED'],
      'IN_PROGRESS' => const ['DELIVERED', 'CANCELLED'],
      _ => const [],
    };
  }

  static bool canEditPrice({
    required String contractStatus,
    required String detailStatus,
  }) {
    final contract = contractStatus.toUpperCase();
    final detail = detailStatus.toUpperCase();
    final editableContract =
        contract == 'PENDING_APPROVAL' ||
        contract == 'ACTIVE' ||
        contract == 'IN_PROGRESS';
    final terminalDetail =
        detail == 'DELIVERED' || detail == 'CANCELLED' || detail == 'CANCELED';
    return editableContract && !terminalDetail;
  }
}

class VendorContractsQuery {
  const VendorContractsQuery({
    this.page = 1,
    this.limit = 20,
    this.sortBy = 'updatedAt',
    this.order = 'desc',
    this.status,
    this.search,
  });

  final int page;
  final int limit;
  final String sortBy;
  final String order;
  final String? status;
  final String? search;

  Map<String, String> toQueryParameters() {
    return {
      'page': '$page',
      'limit': '$limit',
      'sortBy': sortBy,
      'order': order,
      if (status != null && status!.isNotEmpty) 'status': status!,
      if (search != null && search!.trim().isNotEmpty) 'search': search!.trim(),
    };
  }
}

class VendorContractsState {
  const VendorContractsState({
    required this.contracts,
    required this.page,
    required this.hasMore,
    this.isLoadingMore = false,
  });

  final List<VendorContract> contracts;
  final int page;
  final bool hasMore;
  final bool isLoadingMore;

  VendorContractsState copyWith({
    List<VendorContract>? contracts,
    int? page,
    bool? hasMore,
    bool? isLoadingMore,
  }) {
    return VendorContractsState(
      contracts: contracts ?? this.contracts,
      page: page ?? this.page,
      hasMore: hasMore ?? this.hasMore,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
    );
  }
}

Map<String, dynamic> _map(Object? value) {
  return value is Map<String, dynamic> ? value : const {};
}

String _string(Object? value) => value is String ? value : '';

List<String> _stringList(Object? value) {
  if (value is! List) return const [];
  return value.whereType<String>().toList(growable: false);
}

int _int(Object? value, {int fallback = 0}) {
  if (value is int) return value;
  if (value is num) return value.round();
  if (value is String) return int.tryParse(value) ?? fallback;
  return fallback;
}

double? _double(Object? value) {
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value);
  return null;
}

DateTime? _date(Object? value) {
  if (value is! String || value.isEmpty) return null;
  return DateTime.tryParse(value);
}
