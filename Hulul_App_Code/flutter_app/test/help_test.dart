import 'package:flutter_test/flutter_test.dart';
import 'package:hulul/features/help/help_numbers.dart';

void main() {
  test('help numbers: every line has a number; dial = shown without spaces', () {
    expect(helpNumbers.length, HelpLine.values.length);
    for (final n in helpNumbers.values) {
      expect(n.dial, n.shown.replaceAll(' ', ''));
      expect(RegExp(r'^\d+$').hasMatch(n.dial), isTrue);
    }
    expect(helpNumbers[HelpLine.emergency]!.dial, '112');
    expect(helpNumbers[HelpLine.police]!.dial, '110');
    expect(helpNumbers[HelpLine.doctorOnCall]!.dial, '116117');
    expect(telUri(HelpLine.emergency).toString(), 'tel:112');
    expect(isUrgentLine(HelpLine.emergency), isTrue);
    expect(isUrgentLine(HelpLine.crisis), isFalse);
  });
}
