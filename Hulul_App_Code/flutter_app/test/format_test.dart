import 'package:flutter_test/flutter_test.dart';
import 'package:hulul/core/format.dart';
import 'package:hulul/core/western_digits_l10n.dart';
import 'package:material_ui/material_ui.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';

final _eastern = RegExp('[٠-٩۰-۹]');

void main() {
  setUpAll(() => initializeDateFormatting());

  test('westernDigits maps Arabic-Indic and Persian digits', () {
    expect(westernDigits('٢٠٢٦/١١/٢٣ ۱۴:۳۰ ٫ ٬'), '2026/11/23 14:30 . ,');
    expect(westernDigits('abc 123'), 'abc 123');
  });

  test('Arabic date, time and price have only normal digits', () {
    final d = DateTime(2026, 11, 23, 14, 30);
    final outs = [
      formatDateIn('ar', DateFormat.yMMMd, d),
      formatDateIn('ar', DateFormat.Hm, d),
      formatDateIn('ar', DateFormat.MMMEd, d),
      formatDateIn('ar', (l) => DateFormat.yMMMd(l).add_Hm(), d),
      formatEuroIn('ar', 25),
      formatDateIn('de', DateFormat.yMMMd, d),
      formatEuroIn('de', 15),
    ];
    for (final s in outs) {
      expect(_eastern.hasMatch(s), isFalse, reason: s);
    }
    expect(outs[1], contains('14:30'));
    expect(outs[4], contains('25'));
    expect(outs[0], contains('2026'));
  });

  test('Arabic date picker texts (Material) use 0-9', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final m = await const WesternDigitsMaterialDelegate().load(const Locale('ar'));
    final d = DateTime(1990, 5, 23);
    for (final s in [
      m.formatMediumDate(d),
      m.formatFullDate(d),
      m.formatYear(d),
      m.formatMonthYear(d),
      m.formatCompactDate(d),
      m.formatDecimal(23),
      m.formatTimeOfDay(const TimeOfDay(hour: 14, minute: 5)),
    ]) {
      expect(_eastern.hasMatch(s), isFalse, reason: s);
    }
    expect(m.formatDecimal(23), '23');
    expect(m.formatYear(d), contains('1990'));
  });
}
