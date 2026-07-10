import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../vendor_links/domain/vendor_link_models.dart';

/// Empresa activa elegida por el vendor para consultar el tenant operativo.
class SelectedCompanyNotifier extends Notifier<VendorLink?> {
  @override
  VendorLink? build() => null;

  void select(VendorLink link) => state = link;

  void clear() => state = null;
}

final selectedCompanyProvider =
    NotifierProvider<SelectedCompanyNotifier, VendorLink?>(
      SelectedCompanyNotifier.new,
    );
