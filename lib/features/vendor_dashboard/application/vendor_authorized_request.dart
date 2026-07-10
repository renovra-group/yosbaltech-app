import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/application/vendor_auth_provider.dart';
import '../domain/vendor_dashboard_models.dart';

/// Ejecuta una petición autenticada del vendor y refresca el token una vez
/// ante 401.
Future<T> authorizedVendorRequest<T>(
  Ref ref,
  Future<T> Function(String accessToken) request,
) async {
  final auth = ref.read(vendorAuthControllerProvider.notifier);
  final token = await auth.validAccessToken();
  if (token == null || token.isEmpty) {
    throw const VendorDashboardException(VendorDashboardErrorType.unauthorized);
  }

  try {
    return await request(token);
  } on VendorDashboardException catch (error) {
    if (error.type != VendorDashboardErrorType.unauthorized) rethrow;
    final refreshed = await auth.refresh();
    return request(refreshed.accessToken);
  }
}
