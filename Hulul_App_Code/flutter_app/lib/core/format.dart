import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import 'western_digits_l10n.dart';

/// Owner rule (2026-11-23): every number in the app uses the normal digits
/// 0-9, also in Arabic (dates, times, prices, counts). intl writes ٠-٩ for
/// Arabic, so every date / time / price goes through these helpers.

const _arabicIndic = '٠١٢٣٤٥٦٧٨٩';
const _persian = '۰۱۲۳۴۵۶۷۸۹';

/// Maps Arabic-Indic and Persian digits (and the Arabic decimal and
/// thousands signs) to plain 0-9 / "." / ",".
String westernDigits(String s) {
  final b = StringBuffer();
  for (final ch in s.runes) {
    final c = String.fromCharCode(ch);
    final i = _arabicIndic.indexOf(c);
    final j = _persian.indexOf(c);
    if (i >= 0) {
      b.write(i);
    } else if (j >= 0) {
      b.write(j);
    } else if (c == '٫') {
      b.write('.');
    } else if (c == '٬') {
      b.write(',');
    } else {
      b.write(c);
    }
  }
  return b.toString();
}

String localeTag(BuildContext context) => Localizations.localeOf(context).toLanguageTag();

/// Formats [d] with an intl pattern builder, e.g. `fmtDate(c, DateFormat.yMMMd, d)`.
String fmtDate(BuildContext context, DateFormat Function(String locale) pattern, DateTime d) =>
    formatDateIn(localeTag(context), pattern, d);

/// Owner 2026-11-26: dates as numbers, "26/11/2026" (German "26.11.2026"),
/// never month names ("نوفمبر" is not what Syrians say).
DateFormat numericDate(String locale) =>
    DateFormat(locale.startsWith('de') ? 'dd.MM.yyyy' : 'dd/MM/yyyy', locale);

/// Day and month only, "26/11" (German "26.11."), for day boxes.
DateFormat numericDayMonth(String locale) =>
    DateFormat(locale.startsWith('de') ? 'dd.MM.' : 'dd/MM', locale);

/// Weekday + numbers: "الخميس 26/11/2026" / "Donnerstag, 26.11.2026".
DateFormat weekdayDate(String locale) => DateFormat(
    locale.startsWith('de') ? 'EEEE, dd.MM.yyyy' : 'EEEE dd/MM/yyyy', locale);

/// Weekday + day/month: "الخميس 26/11" / "Donnerstag, 26.11.".
DateFormat weekdayDayMonth(String locale) =>
    DateFormat(locale.startsWith('de') ? 'EEEE, dd.MM.' : 'EEEE dd/MM', locale);

String formatDateIn(String locale, DateFormat Function(String locale) pattern, DateTime d) {
  useWesternDigits();
  return westernDigits(pattern(locale).format(d));
}

/// Whole euros, e.g. "15 €" / "€15".
String formatEuroIn(String locale, int amount) => westernDigits(
    NumberFormat.simpleCurrency(locale: locale, name: 'EUR', decimalDigits: 0).format(amount));

/// A phone number, IBAN or code inside Arabic text: kept left-to-right as
/// one piece (Unicode isolate), so neighbouring digits never mix with it.
String ltrIsolate(String s) => s.isEmpty ? s : '\u2066$s\u2069';

/// A price the translator typed: "60" or "45,50" gets " €"; any other text
/// ("45 Euro für 2 Seiten") stays as written.
String priceLabel(String p) {
  final v = p.trim();
  return RegExp(r'^\d+([.,]\d{1,2})?$').hasMatch(v) ? '$v €' : v;
}
