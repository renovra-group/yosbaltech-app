import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import '../domain/legal_document.dart';
import 'terms_of_use_en.dart';
import 'terms_of_use_es.dart';

/// Devuelve el documento de Términos de Uso según el locale activo.
LegalDocument termsOfUseForLocale(Locale locale) {
  return locale.languageCode == 'es' ? termsOfUseEs : termsOfUseEn;
}

/// Atajo que usa el locale de [AppLocalizations].
LegalDocument termsOfUseForL10n(AppLocalizations l10n) {
  return termsOfUseForLocale(Locale(l10n.localeName));
}
