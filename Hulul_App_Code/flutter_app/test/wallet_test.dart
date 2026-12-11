import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:hulul/features/wallet/data/wallet_doc.dart';
import 'package:hulul/features/wallet/data/wallet_repository.dart';
import 'package:hulul/features/wallet/domain/wallet_rules.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('PIN: 6 digits only', () {
    expect(pinValid('123456'), isTrue);
    expect(pinValid('12345'), isFalse);
    expect(pinValid('12345a'), isFalse);
    expect(pinValid('١٢٣٤٥٦'), isFalse);
  });

  test('PBKDF2-SHA256 matches the RFC 7914 test vector', () {
    // RFC 7914 section 11: P="passwd", S="salt", c=1, dkLen 64 (first 32 bytes).
    final out = pbkdf2('passwd', 'salt'.codeUnits, iterations: 1);
    final hex = out.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    expect(hex, '55ac046e56e3089fec1691c22544b605f94185216dde0465e68b9d57c20dacbc');
  });

  test('PIN store: only a hash, right PIN opens, 5 wrong = 5 minutes wait', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    var clock = DateTime(2026, 11, 23, 12);
    final pins = PinStore(prefs, clock: () => clock);
    expect(pins.hasPin, isFalse);
    await pins.setPin('482915');
    expect(prefs.getString('wallet_lock_v1')!.contains('482915'), isFalse);
    expect(await pins.check('482915'), isTrue);
    for (var i = 0; i < 4; i++) {
      expect(await pins.check('000000'), isFalse);
    }
    expect(pins.triesLeft, 1);
    expect(await pins.check('000000'), isFalse);
    expect(pins.waitUntil, DateTime(2026, 11, 23, 12, 5));
    expect(await pins.check('482915'), isFalse, reason: 'closed while waiting');
    clock = DateTime(2026, 11, 23, 12, 6);
    expect(pins.waitUntil, isNull);
    expect(await pins.check('482915'), isTrue);
    expect(pins.triesLeft, 5);
  });

  test('expiry: expired, soon (90 days), ok', () {
    final now = DateTime(2026, 11, 23, 18);
    expect(expiryOf(null, now), ExpiryState.none);
    expect(expiryOf(DateTime(2026, 11, 22), now), ExpiryState.expired);
    expect(expiryOf(DateTime(2026, 11, 23), now), ExpiryState.soon);
    expect(daysLeft(DateTime(2027, 2, 21), now), 90);
    expect(expiryOf(DateTime(2027, 2, 21), now), ExpiryState.soon);
    expect(expiryOf(DateTime(2027, 2, 22), now), ExpiryState.ok);
  });

  test('papers that end first come first; save replaces, delete removes', () async {
    SharedPreferences.setMockInitialValues({});
    final repo = LocalWalletRepository(
        await SharedPreferences.getInstance(), Uint8List.fromList(List.filled(32, 7)));
    final t = DateTime(2026);
    await repo.save(WalletDoc(id: 'a', type: WalletDocType.birth, updatedAt: t));
    await repo.save(WalletDoc(
        id: 'b', type: WalletDocType.passport, updatedAt: t, expiry: DateTime(2030)));
    await repo.save(WalletDoc(
        id: 'c', type: WalletDocType.residence, updatedAt: t, expiry: DateTime(2027), person: 'سارة'));
    expect((await repo.list()).map((d) => d.id), ['c', 'b', 'a']);
    await repo.save(WalletDoc(id: 'b', type: WalletDocType.passport, updatedAt: t, number: 'N123'));
    expect((await repo.list()).firstWhere((d) => d.id == 'b').number, 'N123');
    await repo.delete('a');
    expect((await repo.list()).length, 2);
  });
}
