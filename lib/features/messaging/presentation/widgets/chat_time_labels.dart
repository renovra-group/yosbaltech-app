// Formateo de fechas del chat: hora relativa en la lista de conversaciones y
// etiquetas de separadores de día en la conversación.

import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';

import '../../../../l10n/app_localizations.dart';

bool _isSameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

/// Hora relativa para la lista de conversaciones: `HH:mm` hoy, "Ayer",
/// día de la semana dentro de la última semana, `dd/MM/yy` para lo demás.
String chatRelativeTime(BuildContext context, DateTime date) {
  final l10n = AppLocalizations.of(context)!;
  final locale = Localizations.localeOf(context).toString();
  final now = DateTime.now();

  if (_isSameDay(date, now)) return DateFormat.Hm(locale).format(date);
  if (_isSameDay(date, now.subtract(const Duration(days: 1)))) {
    return l10n.chatYesterday;
  }
  if (now.difference(date) < const Duration(days: 7)) {
    return toBeginningOfSentenceCase(DateFormat.E(locale).format(date));
  }
  return DateFormat('dd/MM/yy').format(date);
}

/// Etiqueta del separador de día dentro de la conversación: "Hoy", "Ayer" o
/// la fecha completa.
String chatDayLabel(BuildContext context, DateTime date) {
  final l10n = AppLocalizations.of(context)!;
  final locale = Localizations.localeOf(context).toString();
  final now = DateTime.now();

  if (_isSameDay(date, now)) return l10n.chatToday;
  if (_isSameDay(date, now.subtract(const Duration(days: 1)))) {
    return l10n.chatYesterday;
  }
  return toBeginningOfSentenceCase(DateFormat.yMMMMEEEEd(locale).format(date));
}

/// Hora corta de un mensaje (`HH:mm`).
String chatMessageTime(BuildContext context, DateTime date) {
  final locale = Localizations.localeOf(context).toString();
  return DateFormat.Hm(locale).format(date);
}

/// Indica si dos mensajes consecutivos pertenecen a días distintos (para
/// intercalar el separador).
bool chatNeedsDaySeparator(DateTime newer, DateTime older) =>
    !_isSameDay(newer, older);
