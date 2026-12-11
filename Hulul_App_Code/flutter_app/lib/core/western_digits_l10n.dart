import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

/// Owner rule (2026-11-23): normal digits 0-9 everywhere, also in Arabic.
/// Call once at start: every DateFormat for Arabic then writes 0-9.
void useWesternDigits() {
  for (final l in ['ar', 'fa', 'ur']) {
    DateFormat.useNativeDigitsByDefaultFor(l, false);
  }
}

/// Arabic Material texts (date picker, time picker, page counters) with
/// 0-9 instead of ٠-٩. Must come before GlobalMaterialLocalizations.delegate.
class WesternDigitsMaterialDelegate extends LocalizationsDelegate<MaterialLocalizations> {
  const WesternDigitsMaterialDelegate();

  @override
  bool isSupported(Locale locale) => locale.languageCode == 'ar';

  @override
  Future<MaterialLocalizations> load(Locale locale) async {
    // Loads the Arabic date symbols.
    await GlobalMaterialLocalizations.delegate.load(locale);
    useWesternDigits();
    const l = 'ar';
    return SynchronousFuture(MaterialLocalizationAr(
      fullYearFormat: DateFormat.y(l),
      compactDateFormat: DateFormat.yMd(l),
      shortDateFormat: DateFormat.yMMMd(l),
      mediumDateFormat: DateFormat.MMMEd(l),
      longDateFormat: DateFormat.yMMMMEEEEd(l),
      yearMonthFormat: DateFormat.yMMMM(l),
      shortMonthDayFormat: DateFormat.MMMd(l),
      decimalFormat: NumberFormat.decimalPattern('en'),
      twoDigitZeroPaddedFormat: NumberFormat('00', 'en'),
    ));
  }

  @override
  bool shouldReload(WesternDigitsMaterialDelegate old) => false;
}
