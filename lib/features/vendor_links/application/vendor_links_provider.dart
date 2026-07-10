import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/application/vendor_auth_provider.dart';
import '../data/vendor_links_api.dart';
import '../domain/vendor_link_models.dart';

/// Cliente REST de vinculación vendor-subscriber.
final vendorLinksApiProvider = Provider<VendorLinksApi>((ref) {
  final api = VendorLinksApi();
  ref.onDispose(api.dispose);
  return api;
});

/// Ejecuta una petición autenticada con manejo de expiración del token:
///
/// 1. Obtiene un `accessToken` vigente (refrescándolo de forma anticipada si
///    está por expirar) a través del controlador de auth.
/// 2. Si aun así el backend responde 401 (token expirado a mitad de vuelo),
///    refresca una vez y reintenta la petición.
///
/// Si no hay sesión o el refresco falla, propaga el error para que el router
/// redirija al login.
Future<T> _authorizedRequest<T>(
  Ref ref,
  Future<T> Function(String accessToken) request,
) async {
  final auth = ref.read(vendorAuthControllerProvider.notifier);
  final token = await auth.validAccessToken();
  if (token == null || token.isEmpty) {
    throw const VendorLinksException(VendorLinksErrorType.unauthorized);
  }

  try {
    return await request(token);
  } on VendorLinksException catch (error) {
    if (error.type != VendorLinksErrorType.unauthorized) rethrow;
    // Token expirado a mitad de la petición: refrescamos y reintentamos.
    final refreshed = await auth.refresh();
    return request(refreshed.accessToken);
  }
}

/// Directorio de subscribers visibles para el vendor autenticado.
final subscribersDirectoryProvider = FutureProvider.autoDispose
    .family<List<SubscriberDirectoryItem>, String>((ref, search) {
      final api = ref.watch(vendorLinksApiProvider);
      return _authorizedRequest(
        ref,
        (token) => api.getSubscribers(accessToken: token, search: search),
      );
    });

/// Links actuales del vendor autenticado.
final vendorLinksProvider = FutureProvider.autoDispose<List<VendorLink>>((ref) {
  final api = ref.watch(vendorLinksApiProvider);
  return _authorizedRequest(ref, (token) => api.getLinks(accessToken: token));
});

/// Invitaciones pendientes originadas por subscribers.
final pendingVendorInvitesProvider =
    FutureProvider.autoDispose<List<VendorLink>>((ref) async {
      final api = ref.watch(vendorLinksApiProvider);
      final links = await _authorizedRequest(
        ref,
        (token) => api.getLinks(accessToken: token, status: LinkStatus.pending),
      );
      return links
          .where((link) => link.isPendingSubscriberInvite)
          .toList(growable: false);
    });

/// Indica si el vendor puede entrar al home porque tiene al menos un vínculo
/// activo con un subscriber.
///
/// Se deriva de [vendorLinksProvider] para evitar una segunda petición HTTP y
/// para que el footer no vuelva al spinner en cada refresh.
final hasActiveLinkProvider = Provider<AsyncValue<bool>>((ref) {
  return ref.watch(vendorLinksProvider).when(
    data: (links) => AsyncData(links.any((link) => link.isActive)),
    loading: () => const AsyncLoading(),
    error: (error, stack) => AsyncError(error, stack),
  );
});

/// Orquesta acciones de vinculación y refresca las listas afectadas.
class VendorLinksController extends AsyncNotifier<void> {
  @override
  FutureOr<void> build() {}

  VendorLinksApi get _api => ref.read(vendorLinksApiProvider);

  Future<void> request({required String subscriberId, String? message}) async {
    state = const AsyncValue.loading();
    try {
      await _authorizedRequest(
        ref,
        (token) => _api.requestLink(
          accessToken: token,
          subscriberId: subscriberId,
          message: message,
        ),
      );
      _refresh();
      state = const AsyncValue.data(null);
    } catch (error, stack) {
      state = AsyncValue.error(error, stack);
      rethrow;
    }
  }

  Future<void> accept(String id) async {
    state = const AsyncValue.loading();
    try {
      await _authorizedRequest(
        ref,
        (token) => _api.acceptLink(accessToken: token, id: id),
      );
      _refresh();
      state = const AsyncValue.data(null);
    } catch (error, stack) {
      state = AsyncValue.error(error, stack);
      rethrow;
    }
  }

  Future<void> cancel(String id) async {
    state = const AsyncValue.loading();
    try {
      await _authorizedRequest(
        ref,
        (token) => _api.cancelLink(accessToken: token, id: id),
      );
      _refresh();
      state = const AsyncValue.data(null);
    } catch (error, stack) {
      state = AsyncValue.error(error, stack);
      rethrow;
    }
  }

  void _refresh() {
    ref
      ..invalidate(vendorLinksProvider)
      ..invalidate(pendingVendorInvitesProvider)
      ..invalidate(subscribersDirectoryProvider)
      ..invalidate(hasActiveLinkProvider);
  }
}

final vendorLinksControllerProvider =
    AsyncNotifierProvider<VendorLinksController, void>(
      VendorLinksController.new,
    );
