import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import '../domain/legal_document.dart';
import 'privacy_policy_en.dart';
import 'privacy_policy_es.dart';

/// Devuelve el documento de Política de Privacidad según el locale activo.
LegalDocument privacyPolicyForLocale(Locale locale) {
  return locale.languageCode == 'es' ? privacyPolicyEs : privacyPolicyEn;
}

/// Atajo que usa el locale de [AppLocalizations].
LegalDocument privacyPolicyForL10n(AppLocalizations l10n) {
  return privacyPolicyForLocale(Locale(l10n.localeName));
}
