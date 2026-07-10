// Modelos de dominio para el panel operativo del vendor por tenant.
// Ver `VENDOR-ONBOARDING-GUIDE.md` §6.1 — shape alineado con el backend.

class VendorDashboard {
  const VendorDashboard({
    required this.company,
    required this.vendor,
    required this.projects,
    required this.recentProjects,
  });

  final DashboardCompany company;
  final DashboardVendor vendor;
  final DashboardProjects projects;
  final List<DashboardProject> recentProjects;

  factory VendorDashboard.fromJson(Map<String, dynamic> json) {
    return VendorDashboard(
      company: DashboardCompany.fromJson(_map(json['company'])),
      vendor: DashboardVendor.fromJson(_map(json['vendor'])),
      projects: DashboardProjects.fromJson(_map(json['projects'])),
      recentProjects: _list(json['recentProjects'], DashboardProject.fromJson),
    );
  }
}

class DashboardCompany {
  const DashboardCompany({required this.id, required this.name, this.logoUrl});

  final String id;
  final String name;
  final String? logoUrl;

  factory DashboardCompany.fromJson(Map<String, dynamic> json) {
    return DashboardCompany(
      id: _string(json['id']),
      name: _string(json['name']),
      logoUrl: json['logoUrl'] as String?,
    );
  }
}

class DashboardVendor {
  const DashboardVendor({
    required this.id,
    required this.code,
    required this.name,
  });

  final String id;
  final String code;
  final String name;

  factory DashboardVendor.fromJson(Map<String, dynamic> json) {
    return DashboardVendor(
      id: _string(json['id']),
      code: _string(json['code']),
      name: _string(json['name']),
    );
  }
}

class DashboardProjects {
  const DashboardProjects({
    required this.pending,
    required this.active,
    required this.completed,
    required this.rejected,
    required this.total,
    required this.newThisMonth,
  });

  /// Contratos en `DRAFT` o `PENDING_APPROVAL`.
  final int pending;

  /// Contratos en `ACTIVE`, `IN_PROGRESS` u `ON_HOLD`.
  final int active;

  /// Contratos en `COMPLETED`.
  final int completed;

  /// Contratos en `CANCELLED`.
  final int rejected;

  /// Suma de los cuatro grupos (incluye `CANCELLED`).
  final int total;
  final int newThisMonth;

  /// Avance operativo: completados / (total − rechazados). 0 si no hay
  /// contratos accionables.
  double get progress {
    final actionable = pending + active + completed;
    if (actionable <= 0) return 0;
    return (completed / actionable).clamp(0.0, 1.0);
  }

  factory DashboardProjects.fromJson(Map<String, dynamic> json) {
    return DashboardProjects(
      pending: _int(json['pending']),
      active: _int(json['active']),
      completed: _int(json['completed']),
      rejected: _int(json['rejected']),
      total: _int(json['total']),
      newThisMonth: _int(json['newThisMonth']),
    );
  }
}

class DashboardProject {
  const DashboardProject({
    required this.id,
    required this.number,
    required this.name,
    required this.status,
    required this.totalServices,
    required this.deliveredServices,
    required this.progressPct,
    this.startDate,
    this.endDate,
  });

  final String id;
  final String number;
  final String name;
  final String status;
  final DateTime? startDate;
  final DateTime? endDate;

  /// Líneas de servicio facturables (excluye `CANCELLED`).
  final int totalServices;

  /// De esas, las ya entregadas (`DELIVERED`).
  final int deliveredServices;
  final int progressPct;

  double get progress => (progressPct.clamp(0, 100)) / 100;

  factory DashboardProject.fromJson(Map<String, dynamic> json) {
    // Compat: builds antiguos usaban totalTasks/completedTasks.
    final totalServices = json.containsKey('totalServices')
        ? _int(json['totalServices'])
        : _int(json['totalTasks']);
    final deliveredServices = json.containsKey('deliveredServices')
        ? _int(json['deliveredServices'])
        : _int(json['completedTasks']);

    return DashboardProject(
      id: _string(json['id']),
      number: _string(json['number']),
      name: _string(json['name']),
      status: _string(json['status']),
      startDate: _date(json['startDate']),
      endDate: _date(json['endDate']),
      totalServices: totalServices,
      deliveredServices: deliveredServices,
      progressPct: _int(json['progressPct']),
    );
  }
}

enum VendorDashboardErrorType {
  unauthorized,
  forbidden,
  notFound,
  badRequest,
  network,
  unknown,
}

class VendorDashboardException implements Exception {
  const VendorDashboardException(this.type, [this.message]);

  final VendorDashboardErrorType type;
  final String? message;

  @override
  String toString() => 'VendorDashboardException($type, $message)';
}

Map<String, dynamic> _map(Object? value) {
  return value is Map<String, dynamic> ? value : const {};
}

List<T> _list<T>(Object? value, T Function(Map<String, dynamic>) fromJson) {
  if (value is! List) return const [];
  return value
      .whereType<Map<String, dynamic>>()
      .map(fromJson)
      .toList(growable: false);
}

String _string(Object? value) => value is String ? value : '';

int _int(Object? value) {
  if (value is int) return value;
  if (value is num) return value.round();
  if (value is String) return int.tryParse(value) ?? 0;
  return 0;
}

DateTime? _date(Object? value) {
  if (value is! String || value.isEmpty) return null;
  return DateTime.tryParse(value);
}
