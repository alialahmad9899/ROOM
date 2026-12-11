import 'package:flutter_test/flutter_test.dart';
import 'package:hulul/features/wallet/domain/renewal_checklist.dart';

void main() {
  test('renewal list: what I have and what is missing, with German names', () {
    final text = renewSummary(
      have: {RenewItem.passport, RenewItem.rent},
      arabic: (i) => i.name,
      haveTitle: 'عندي:',
      missingTitle: 'ناقصني:',
    );
    final lines = text.split('\n');
    expect(lines.first, 'عندي:');
    expect(lines[1], '• passport');
    expect(lines[2], startsWith('• rent'));
    expect(lines[3], '');
    expect(lines[4], 'ناقصني:');
    expect(lines.where((l) => l.startsWith('•')).length, RenewItem.values.length);
    expect(renewGerman.length, RenewItem.values.length);
  });

  test('all ticked: no missing part', () {
    final text = renewSummary(
        have: RenewItem.values.toSet(), arabic: (i) => i.name, haveTitle: 'H', missingTitle: '##');
    expect(text.contains('##'), isFalse);
  });
}
