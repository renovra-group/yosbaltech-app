import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/vendor_dashboard_api.dart';
import '../domain/vendor_contract_models.dart';
import 'selected_company_provider.dart';
import 'vendor_authorized_request.dart';
import 'vendor_contracts_provider.dart';
import 'vendor_dashboard_provider.dart';

class VendorContractDetailController extends AsyncNotifier<VendorContract> {
  VendorContractDetailController(this._contractId);

  final String _contractId;

  VendorDashboardApi get _api => ref.read(vendorDashboardApiProvider);

  String? get _subscriberId => ref.read(selectedCompanyProvider)?.subscriberId;

  @override
  Future<VendorContract> build() async {
    final subscriberId = ref.watch(
      selectedCompanyProvider.select((company) => company?.subscriberId),
    );
    if (subscriberId == null || subscriberId.isEmpty) {
      throw StateError('No hay empresa seleccionada');
    }

    return authorizedVendorRequest(
      ref,
      (token) => _api.getContract(
        accessToken: token,
        subscriberId: subscriberId,
        contractId: _contractId,
      ),
    );
  }

  Future<VendorContract> updateContractStatus(String status) {
    return _mutate(
      (token, subscriberId, contractId) => _api.updateContractStatus(
        accessToken: token,
        subscriberId: subscriberId,
        contractId: contractId,
        status: status,
      ),
    );
  }

  Future<VendorContract> updateServiceStatus({
    required String detailId,
    required String status,
  }) {
    return _mutate(
      (token, subscriberId, contractId) => _api.updateDetailStatus(
        accessToken: token,
        subscriberId: subscriberId,
        contractId: contractId,
        detailId: detailId,
        status: status,
      ),
    );
  }

  Future<VendorContract> updateServicePrice({
    required String detailId,
    required double unitPrice,
  }) {
    return _mutate(
      (token, subscriberId, contractId) => _api.updateDetailPrice(
        accessToken: token,
        subscriberId: subscriberId,
        contractId: contractId,
        detailId: detailId,
        unitPrice: unitPrice,
      ),
    );
  }

  Future<VendorContract> saveEvidence({
    required String detailId,
    List<String>? beforeImages,
    List<String>? afterImages,
    String? comments,
    List<VendorContractExtraService>? extraServices,
  }) {
    return _mutate(
      (token, subscriberId, contractId) => _api.updateDetailEvidence(
        accessToken: token,
        subscriberId: subscriberId,
        contractId: contractId,
        detailId: detailId,
        beforeImages: beforeImages,
        afterImages: afterImages,
        comments: comments,
        extraServices: extraServices,
      ),
    );
  }

  Future<VendorContract> _mutate(
    Future<VendorContract> Function(
      String token,
      String subscriberId,
      String contractId,
    )
    request,
  ) async {
    final subscriberId = _subscriberId;
    if (subscriberId == null || subscriberId.isEmpty) {
      throw StateError('No hay empresa seleccionada');
    }

    final updated = await authorizedVendorRequest(
      ref,
      (token) => request(token, subscriberId, _contractId),
    );
    state = AsyncData(updated);
    ref.read(vendorContractsProvider.notifier).replaceContract(updated);
    ref.invalidate(vendorDashboardProvider(subscriberId));
    return updated;
  }
}

final vendorContractDetailProvider = AsyncNotifierProvider.autoDispose
    .family<VendorContractDetailController, VendorContract, String>(
      VendorContractDetailController.new,
    );

final vendorExtraServicesCatalogProvider =
    FutureProvider.autoDispose<List<VendorExtraServiceCatalogItem>>((ref) {
      final subscriberId = ref.watch(
        selectedCompanyProvider.select((company) => company?.subscriberId),
      );
      if (subscriberId == null || subscriberId.isEmpty) {
        return const <VendorExtraServiceCatalogItem>[];
      }

      final api = ref.watch(vendorDashboardApiProvider);
      return authorizedVendorRequest(
        ref,
        (token) => api.getExtraServices(
          accessToken: token,
          subscriberId: subscriberId,
        ),
      );
    });
