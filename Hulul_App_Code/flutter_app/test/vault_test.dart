import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:hulul/core/vault.dart';
import 'package:hulul/features/wallet/data/family.dart';
import 'package:hulul/features/wallet/data/my_card_repository.dart';
import 'package:hulul/features/wallet/data/wallet_doc.dart';
import 'package:hulul/features/wallet/data/wallet_repository.dart';
import 'package:hulul/features/wallet/domain/card_fields.dart';
import 'package:hulul/features/wallet/domain/wallet_rules.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('AES-GCM: round trip; wrong key or changed data fails', () async {
    final key = Uint8List.fromList(List.filled(32, 1));
    final other = Uint8List.fromList(List.filled(32, 2));
    final box = await encryptBytes(utf8.encode('Reisepass N123'), key);
    expect(utf8.decode(await decryptBytes(box, key)), 'Reisepass N123');
    expect(() => decryptBytes(box, other), throwsA(anything));
    final changed = Uint8List.fromList(box)..[20] ^= 1;
    expect(() => decryptBytes(changed, key), throwsA(anything));
    // Same text twice gives different bytes (fresh nonce).
    expect(await encryptText('x', key), isNot(await encryptText('x', key)));
  });

  test('PIN gives the same key again; the PBKDF2 result is never stored', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final pins = PinStore(prefs);
    final key = await pins.setPin('482915');
    expect(await pins.unlock('482915'), key);
    expect(await pins.unlock('000000'), isNull);
    final stored = prefs.getString('wallet_lock_v1')!;
    expect(stored.contains('hash'), isFalse);
    expect(stored.contains(base64Encode(key)), isFalse);
  });

  test('older lock (stored hash) opens once and is upgraded', () async {
    final salt = List.filled(16, 3);
    final master = pbkdf2('482915', salt, iterations: 1000);
    SharedPreferences.setMockInitialValues({
      'wallet_lock_v1': jsonEncode(
          {'salt': base64Encode(salt), 'hash': base64Encode(master), 'it': 1000, 'tries': 0}),
    });
    final prefs = await SharedPreferences.getInstance();
    final pins = PinStore(prefs);
    expect(await pins.unlock('482915'), dataKeyFrom(master));
    final m = jsonDecode(prefs.getString('wallet_lock_v1')!) as Map;
    expect(m.containsKey('hash'), isFalse);
    expect(m['check'], verifierFrom(master));
    expect(await pins.unlock('482915'), dataKeyFrom(master));
  });

  test('papers, family and numbers are stored encrypted; locked = nothing readable', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final key = Uint8List.fromList(List.filled(32, 9));
    final t = DateTime(2026);
    await LocalWalletRepository(prefs, key).save(WalletDoc(
        id: 'p', type: WalletDocType.passport, updatedAt: t, number: 'N0SECRET', expiry: DateTime(2027, 1, 2)));
    await LocalFamilyRepository(prefs, key)
        .save(const FamilyMember(id: 'm', name: 'سارة', relation: Relation.child));
    await LocalMyCardRepository(prefs, key).write({CardField.iban: 'DE89370400440532013000'});

    final all = prefs.getKeys().map((k) => prefs.get(k).toString()).join('\n');
    expect(all, isNot(contains('N0SECRET')));
    expect(all, isNot(contains('سارة')));
    expect(all, isNot(contains('DE89')));

    expect(await LocalWalletRepository(prefs, null).list(), isEmpty);
    expect(await LocalFamilyRepository(prefs).list(), isEmpty);
    expect(() => LocalWalletRepository(prefs, null).save(WalletDoc(
        id: 'x', type: WalletDocType.other, updatedAt: t)), throwsStateError);

    expect((await LocalWalletRepository(prefs, key).list()).single.number, 'N0SECRET');
    // Only the end date is readable without the PIN (for the home warning).
    expect(readExpiryIndex(prefs), [DateTime(2027, 1, 2)]);
  });

  test('old unencrypted papers are read and then written back encrypted', () async {
    SharedPreferences.setMockInitialValues({
      'wallet_v1': jsonEncode([
        WalletDoc(id: 'o', type: WalletDocType.birth, updatedAt: DateTime(2026), number: 'OLD1').toJson()
      ]),
    });
    final prefs = await SharedPreferences.getInstance();
    final repo = LocalWalletRepository(prefs, Uint8List.fromList(List.filled(32, 4)));
    await repo.encryptOldData();
    expect(prefs.getString('wallet_v1')!.startsWith('enc1:'), isTrue);
    expect((await repo.list()).single.number, 'OLD1');
  });
}
