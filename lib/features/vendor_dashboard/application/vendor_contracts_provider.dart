import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/vendor_dashboard_api.dart';
import '../domain/vendor_contract_models.dart';
import 'selected_company_provider.dart';
import 'vendor_authorized_request.dart';
import 'vendor_dashboard_provider.dart';

/// Estado paginado de contratos asignados al vendor en la empresa seleccionada.
class VendorContractsController extends AsyncNotifier<VendorContractsState> {
  static const _pageSize = 20;

  VendorDashboardApi get _api => ref.read(vendorDashboardApiProvider);

  String? get _subscriberId => ref.read(selectedCompanyProvider)?.subscriberId;

  @override
  Future<VendorContractsState> build() async {
    final subscriberId = ref.watch(
      selectedCompanyProvider.select((company) => company?.subscriberId),
    );
    if (subscriberId == null || subscriberId.isEmpty) {
      return const VendorContractsState(contracts: [], page: 0, hasMore: false);
    }
    return _fetchPage(subscriberId, page: 1);
  }

  Future<void> loadMore() async {
    final subscriberId = _subscriberId;
    final current = state.value;
    if (subscriberId == null ||
        subscriberId.isEmpty ||
        current == null ||
        !current.hasMore ||
        current.isLoadingMore) {
      return;
    }

    state = AsyncData(current.copyWith(isLoadingMore: true));
    try {
      final nextPage = await _fetchPage(subscriberId, page: current.page + 1);
      state = AsyncData(
        VendorContractsState(
          contracts: [...current.contracts, ...nextPage.contracts],
          page: nextPage.page,
          hasMore: nextPage.hasMore,
        ),
      );
    } catch (error, stack) {
      state = AsyncData(current.copyWith(isLoadingMore: false));
      Error.throwWithStackTrace(error, stack);
    }
  }

  Future<void> refresh() async {
    final subscriberId = _subscriberId;
    if (subscriberId == null || subscriberId.isEmpty) return;
    state = const AsyncLoading();
    state = AsyncData(await _fetchPage(subscriberId, page: 1));
  }

  void replaceContract(VendorContract updated) {
    final current = state.value;
    if (current == null) return;
    final contracts = current.contracts
        .map((contract) => contract.id == updated.id ? updated : contract)
        .toList(growable: false);
    state = AsyncData(current.copyWith(contracts: contracts));
  }

  /// Actualiza el estado de un contrato (§6.4) y refresca el dashboard.
  Future<VendorContract> updateStatus({
    required String contractId,
    required String status,
  }) async {
    final subscriberId = _subscriberId;
    if (subscriberId == null || subscriberId.isEmpty) {
      throw StateError('No hay empresa seleccionada');
    }

    final updated = await authorizedVendorRequest(
      ref,
      (token) => _api.updateContractStatus(
        accessToken: token,
        subscriberId: subscriberId,
        contractId: contractId,
        status: status,
      ),
    );

    replaceContract(updated);

    ref.invalidate(vendorDashboardProvider(subscriberId));
    return updated;
  }

  Future<VendorContractsState> _fetchPage(
    String subscriberId, {
    required int page,
  }) async {
    final response = await authorizedVendorRequest(
      ref,
      (token) => _api.getContracts(
        accessToken: token,
        subscriberId: subscriberId,
        query: VendorContractsQuery(page: page, limit: _pageSize),
      ),
    );

    return VendorContractsState(
      contracts: response.contracts,
      page: response.page,
      hasMore: response.hasMore,
    );
  }
}

final vendorContractsProvider =
    AsyncNotifierProvider.autoDispose<
      VendorContractsController,
      VendorContractsState
    >(VendorContractsController.new);
