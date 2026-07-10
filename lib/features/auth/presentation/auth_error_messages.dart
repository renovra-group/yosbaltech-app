import '../../../l10n/app_localizations.dart';
import '../../vendor_links/domain/vendor_link_models.dart';
import '../../vendor_profile/domain/vendor_profile_models.dart';
import '../domain/vendor_session.dart';

/// Traduce errores conocidos a mensajes localizados para mostrar al usuario.
String authErrorMessage(AppLocalizations l10n, Object error) {
  if (error is VendorAuthException) {
    return switch (error.type) {
      VendorAuthErrorType.invalidCredentials => l10n.errorInvalidCredentials,
      VendorAuthErrorType.invalidOtp => l10n.errorInvalidOtp,
      VendorAuthErrorType.rateLimited => l10n.errorRateLimited,
      VendorAuthErrorType.emailTaken => l10n.errorEmailTaken,
      VendorAuthErrorType.sessionExpired => l10n.errorSessionExpired,
      VendorAuthErrorType.network => l10n.errorNetwork,
      VendorAuthErrorType.unknown => l10n.errorUnknown,
    };
  }
  if (error is VendorLinksException) {
    return switch (error.type) {
      VendorLinksErrorType.unauthorized => l10n.vendorLinksErrorUnauthorized,
      VendorLinksErrorType.network => l10n.errorNetwork,
      VendorLinksErrorType.conflict => l10n.vendorLinksErrorConflict,
      VendorLinksErrorType.forbidden => l10n.vendorLinksErrorForbidden,
      VendorLinksErrorType.unknown => l10n.errorUnknown,
    };
  }
  if (error is VendorProfileException) {
    return switch (error.type) {
      VendorProfileErrorType.unauthorized => l10n.errorSessionExpired,
      VendorProfileErrorType.network => l10n.errorNetwork,
      VendorProfileErrorType.forbidden => l10n.vendorProfileErrorForbidden,
      VendorProfileErrorType.taxIdConflict =>
        l10n.vendorProfileErrorTaxIdConflict,
      VendorProfileErrorType.invalidFile => l10n.vendorProfileErrorInvalidFile,
      VendorProfileErrorType.unknown => l10n.errorUnknown,
    };
  }
  return l10n.errorUnknown;
}
