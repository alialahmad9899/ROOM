import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hulul/core/vault.dart';
import 'package:hulul/core/widgets/phone_field.dart';

void main() {
  test('phone: code + number, old numbers, search', () {
    expect(joinPhone(dials.first, '0151 2345678'), '+49 151 2345678');
    expect(joinPhone(dials.first, ''), '');
    final (d, rest) = splitPhone('+963 944 123456');
    expect(d.iso, 'SY');
    expect(rest, '944 123456');
    final (d2, rest2) = splitPhone('0151 2345678');
    expect(d2.iso, 'DE');
    expect(rest2, '0151 2345678');
    expect(splitPhone('+4915112345').$1.iso, 'DE');
    expect(searchDials('سوريا').single.code, '963');
    expect(searchDials('türk').single.iso, 'TR');
    expect(searchDials('+49').first.iso, 'DE');
  });

  // Round 18 (owner): 5 minutes (was 2).
  testWidgets('wallet locks after 5 idle minutes; any tap starts again', (tester) async {
    final c = ProviderContainer();
    addTearDown(c.dispose);
    final key = c.read(vaultKeyProvider.notifier);
    key.open(Uint8List(32));
    await tester.pump(const Duration(seconds: 240));
    key.touch();
    await tester.pump(const Duration(seconds: 240));
    expect(c.read(vaultKeyProvider), isNotNull, reason: 'tap reset the time');
    await tester.pump(const Duration(seconds: 70));
    expect(c.read(vaultKeyProvider), isNull);
  });
}
