import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/vendor_dashboard_api.dart';
import '../domain/vendor_dashboard_models.dart';
import 'vendor_authorized_request.dart';

/// Cliente REST del dashboard del vendor.
final vendorDashboardApiProvider = Provider<VendorDashboardApi>((ref) {
  final api = VendorDashboardApi();
  ref.onDispose(api.dispose);
  return api;
});

/// Dashboard operativo del vendor para una empresa/subscriber concreta.
final vendorDashboardProvider = FutureProvider.autoDispose
    .family<VendorDashboard, String>((ref, subscriberId) {
      final api = ref.watch(vendorDashboardApiProvider);
      return authorizedVendorRequest(
        ref,
        (token) =>
            api.getDashboard(accessToken: token, subscriberId: subscriberId),
      );
    });
