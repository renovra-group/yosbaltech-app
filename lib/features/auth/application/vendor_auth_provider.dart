import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/services/notification_service.dart';
import '../../vendor_dashboard/application/selected_company_provider.dart';
import '../data/token_storage.dart';
import '../data/vendor_auth_api.dart';
import '../domain/vendor_session.dart';

/// Cliente REST de autenticación del vendor.
final vendorAuthApiProvider = Provider<VendorAuthApi>((ref) {
  final api = VendorAuthApi();
  ref.onDispose(api.dispose);
  return api;
});

/// Almacenamiento seguro de tokens.
final tokenStorageProvider = Provider<TokenStorage>((ref) => TokenStorage());

/// Registro pendiente entre `register` y `verify-email` (guarda el
/// `vendorAccountId` y el email a los que se les envió el OTP).
class PendingRegistrationNotifier extends Notifier<VendorRegistrationResult?> {
  @override
  VendorRegistrationResult? build() => null;

  void set(VendorRegistrationResult value) => state = value;

  void clear() => state = null;
}

final pendingRegistrationProvider =
    NotifierProvider<PendingRegistrationNotifier, VendorRegistrationResult?>(
      PendingRegistrationNotifier.new,
    );

/// Controla la sesión del vendor: orquesta register → verify → login, restaura
/// la sesión persistida al arrancar y mantiene el `accessToken` vigente
/// refrescándolo antes de que expire. Expone el estado de autenticación
/// (`null` = sin sesión).
class VendorAuthController extends AsyncNotifier<VendorSession?> {
  Timer? _refreshTimer;

  /// Margen con el que se refresca de forma anticipada antes de que el
  /// `accessToken` expire.
  static const _refreshLeadTime = Duration(minutes: 1);

  @override
  FutureOr<VendorSession?> build() async {
    ref.onDispose(() => _refreshTimer?.cancel());
    // Restaura la sesión guardada para mantener al usuario autenticado entre
    // ejecuciones y programa el próximo refresco del token.
    final session = await _storage.readSession();
    if (session != null) {
      _scheduleRefresh(session);
      // Revincula la identidad de push (external id) al restaurar la sesión.
      NotificationService.setExternalUserId(session.vendor.id);
    }
    return session;
  }

  VendorAuthApi get _api => ref.read(vendorAuthApiProvider);
  TokenStorage get _storage => ref.read(tokenStorageProvider);

  /// Login real contra el backend; persiste la sesión al autenticar.
  Future<VendorSession> login({
    required String email,
    required String password,
  }) async {
    state = const AsyncValue.loading();
    try {
      final session = await _api.login(email: email, password: password);
      await _storage.saveSession(session);
      ref.read(selectedCompanyProvider.notifier).clear();
      state = AsyncValue.data(session);
      _scheduleRefresh(session);
      NotificationService.setExternalUserId(session.vendor.id);
      return session;
    } catch (error, stack) {
      state = AsyncValue.error(error, stack);
      rethrow;
    }
  }

  /// Registro de la cuenta; envía el OTP y guarda el registro pendiente.
  /// No autentica todavía (eso ocurre tras verificar el email).
  Future<VendorRegistrationResult> register({
    required String email,
    required String password,
    required String contactFirstName,
    required String contactLastName,
    required String phone,
  }) async {
    final result = await _api.register(
      email: email,
      password: password,
      contactFirstName: contactFirstName,
      contactLastName: contactLastName,
      phone: phone,
    );
    ref.read(pendingRegistrationProvider.notifier).set(result);
    return result;
  }

  /// Verifica el OTP; al éxito obtiene tokens (auto-login) y los persiste.
  Future<VendorSession> verifyEmail({
    required String vendorAccountId,
    required String code,
  }) async {
    state = const AsyncValue.loading();
    try {
      final session = await _api.verifyEmail(
        vendorAccountId: vendorAccountId,
        code: code,
      );
      await _storage.saveSession(session);
      ref.read(pendingRegistrationProvider.notifier).clear();
      ref.read(selectedCompanyProvider.notifier).clear();
      state = AsyncValue.data(session);
      _scheduleRefresh(session);
      NotificationService.setExternalUserId(session.vendor.id);
      return session;
    } catch (error, stack) {
      state = AsyncValue.error(error, stack);
      rethrow;
    }
  }

  /// Reenvía el OTP de verificación.
  Future<VendorRegistrationResult> resendOtp({
    required String vendorAccountId,
  }) {
    return _api.resendOtp(vendorAccountId: vendorAccountId);
  }

  /// Devuelve un `accessToken` vigente, refrescándolo de forma anticipada si
  /// está por expirar. Devuelve `null` si no hay sesión.
  ///
  /// Ante un error de red durante el refresco anticipado, devuelve el token
  /// actual y deja que la petición real (o el siguiente 401) decida, para no
  /// cerrar la sesión por una desconexión momentánea.
  Future<String?> validAccessToken() async {
    final session = state.value;
    if (session == null) return null;
    if (session.willExpireWithin(const Duration(seconds: 30))) {
      try {
        return (await refresh()).accessToken;
      } on VendorAuthException catch (error) {
        if (error.type == VendorAuthErrorType.network) {
          return session.accessToken;
        }
        rethrow;
      }
    }
    return session.accessToken;
  }

  /// Renueva la sesión usando el `refreshToken` almacenado.
  ///
  /// - Conserva el perfil actual si el backend no lo reenvía.
  /// - Ante error de red, relanza sin cerrar sesión (permite reintentar).
  /// - Si el `refreshToken` es inválido/expiró, cierra la sesión y relanza
  ///   [VendorAuthException] con [VendorAuthErrorType.sessionExpired].
  Future<VendorSession> refresh() async {
    final current = state.value ?? await _storage.readSession();
    final refreshToken = current?.refreshToken;
    if (refreshToken == null || refreshToken.isEmpty) {
      await logout();
      throw const VendorAuthException(VendorAuthErrorType.sessionExpired);
    }

    try {
      final response = await _api.refresh(refreshToken: refreshToken);
      // El endpoint puede omitir el perfil y/o no rotar el refreshToken:
      // conservamos los valores actuales cuando no llegan en la respuesta.
      final session = response.copyWith(
        refreshToken: response.refreshToken.isNotEmpty
            ? response.refreshToken
            : refreshToken,
        vendor: response.vendor.id.isNotEmpty
            ? response.vendor
            : current?.vendor,
      );
      await _storage.saveSession(session);
      state = AsyncValue.data(session);
      _scheduleRefresh(session);
      return session;
    } on VendorAuthException catch (error) {
      // Sin conexión: mantenemos la sesión para reintentar más tarde.
      if (error.type == VendorAuthErrorType.network) rethrow;
      // refreshToken inválido/expirado (u otro error del backend): fin de sesión.
      await logout();
      rethrow;
    }
  }

  /// Programa un refresco anticipado según el `exp` del `accessToken`.
  void _scheduleRefresh(VendorSession session) {
    _refreshTimer?.cancel();
    final expiresAt = session.accessTokenExpiresAt;
    if (expiresAt == null) return;

    final remaining = expiresAt.difference(DateTime.now().toUtc());
    var delay = remaining - _refreshLeadTime;
    if (delay.isNegative) delay = const Duration(seconds: 1);

    _refreshTimer = Timer(delay, () async {
      try {
        await refresh();
      } catch (_) {
        // Silencioso: un fallo aquí lo resolverá el próximo 401 o el arranque.
      }
    });
  }

  /// Cierra la sesión y borra la sesión persistida.
  Future<void> logout() async {
    _refreshTimer?.cancel();
    await _storage.clear();
    ref.read(selectedCompanyProvider.notifier).clear();
    // Desvincula la identidad de push para dejar de recibir notificaciones.
    NotificationService.clearExternalUserId();
    state = const AsyncValue.data(null);
  }
}

final vendorAuthControllerProvider =
    AsyncNotifierProvider<VendorAuthController, VendorSession?>(
      VendorAuthController.new,
    );
