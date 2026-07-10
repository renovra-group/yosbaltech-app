import '../../../l10n/app_localizations.dart';
import '../domain/chat_exception.dart';

/// Traduce errores de la capa de chat a mensajes localizados para la UI.
String chatErrorMessage(AppLocalizations l10n, Object error) {
  if (error is ChatException) {
    return switch (error.type) {
      ChatErrorType.network => l10n.errorNetwork,
      ChatErrorType.unauthorized ||
      ChatErrorType.forbidden => l10n.chatUnavailable,
      ChatErrorType.notFound => l10n.chatConversationNotFound,
      _ => l10n.chatErrorLoading,
    };
  }
  return l10n.chatErrorLoading;
}
