import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hulul/core/vault.dart';
import 'package:hulul/features/documents/data/attachment.dart';
import 'package:hulul/features/settings/locale_controller.dart';
import 'package:hulul/features/wallet/data/profile_share.dart';
import 'package:hulul/features/wallet/data/wallet_doc.dart';
import 'package:hulul/features/wallet/data/wallet_repository.dart';
import 'package:hulul/l10n/app_localizations.dart';
import 'package:hulul/l10n/app_localizations_ar.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// "خلّي المكتب يشوف ملفي" (owner 2026-12-06): nothing leaves the phone while
/// off; on = one copy that follows the wallet; off = copy deleted.
class FakeBackend implements ProfileShareBackend {
  final files = <String, Uint8List>{};
  List<SharedPerson>? people;
  List<SharedFile>? shared;
  int uploads = 0;

  @override
  String? get uid => 'u1';

  @override
  Future<List<String>> storedPaths() async => files.keys.toList();

  @override
  Future<void> upload(String path, Uint8List bytes, String name) async {
    uploads++;
    files[path] = bytes;
  }

  @override
  Future<void> remove(List<String> paths) async => paths.forEach(files.remove);

  @override
  Future<void> put(List<SharedPerson> p, List<SharedFile> f) async {
    people = p;
    shared = f;
  }

  @override
  Future<void> deleteRow() async {
    people = null;
    shared = null;
  }

  @override
  Future<List<ProfileAccess>> accessLog() async => const [];
}

void main() {
  final AppLocalizations t = AppLocalizationsAr();

  Future<(ProviderContainer, FakeBackend)> setUp() async {
    SharedPreferences.setMockInitialValues({});
    final p = await SharedPreferences.getInstance();
    final b = FakeBackend();
    final c = ProviderContainer(overrides: [
      sharedPreferencesProvider.overrideWithValue(p),
      profileShareBackendProvider.overrideWithValue(b),
    ]);
    c.read(vaultKeyProvider.notifier).open(Uint8List(32));
    return (c, b);
  }

  Future<void> addPaper(ProviderContainer c, {String number = 'C01X00T47', bool photo = true}) =>
      c.read(walletProvider.notifier).save(
            type: WalletDocType.passport,
            memberId: '',
            number: number,
            expiry: DateTime(2030, 1, 1),
            note: '',
            keptFiles: const [],
            newFiles: photo ? [PickedFile('pass.jpg', Uint8List.fromList([7, 8, 9]))] : const [],
          );

  test('off by default: nothing is uploaded on a wallet change', () async {
    final (c, b) = await setUp();
    addTearDown(c.dispose);
    await addPaper(c);
    await c.read(profileShareProvider.notifier).refresh(t);
    expect(c.read(profileShareProvider), isFalse);
    expect(b.files, isEmpty);
    expect(b.people, isNull);
  });

  test('on: lines + the decrypted photo go up once; unchanged = no new upload', () async {
    final (c, b) = await setUp();
    addTearDown(c.dispose);
    await addPaper(c);
    await c.read(profileShareProvider.notifier).enable(t);
    expect(c.read(profileShareProvider), isTrue);
    expect(b.people, hasLength(1));
    expect(b.people!.single.text, contains('C01X00T47'));
    expect(b.files, hasLength(1));
    expect(b.files.keys.single, startsWith('u1/profile-'));
    // Plain bytes for the office, not the phone's encrypted copy.
    expect(b.files.values.single, Uint8List.fromList([7, 8, 9]));
    await c.read(profileShareProvider.notifier).refresh(t);
    expect(b.uploads, 1);
  });

  test('a deleted paper also leaves the server copy', () async {
    final (c, b) = await setUp();
    addTearDown(c.dispose);
    await addPaper(c);
    await c.read(profileShareProvider.notifier).enable(t);
    final id = (await c.read(walletProvider.future)).single.id;
    await c.read(walletProvider.notifier).delete(id);
    await c.read(profileShareProvider.notifier).refresh(t);
    expect(b.files, isEmpty);
    expect(b.people, isEmpty);
  });

  test('off: row and every profile file deleted', () async {
    final (c, b) = await setUp();
    addTearDown(c.dispose);
    await addPaper(c);
    await c.read(profileShareProvider.notifier).enable(t);
    await c.read(profileShareProvider.notifier).disable();
    expect(c.read(profileShareProvider), isFalse);
    expect(b.files, isEmpty);
    expect(b.people, isNull);
  });

  test('locked wallet: turning on fails and stays off', () async {
    final (c, b) = await setUp();
    addTearDown(c.dispose);
    await addPaper(c);
    c.read(vaultKeyProvider.notifier).close();
    await expectLater(c.read(profileShareProvider.notifier).enable(t), throwsStateError);
    expect(c.read(profileShareProvider), isFalse);
    expect(b.files, isEmpty);
  });

  test('office reads the server answer', () {
    final p = OfficeProfile.fromRpc({
      'data': [
        {'person': 'أحمد', 'text': '• Reisepass – Nr. X'},
      ],
      'files': [
        {'path': 'u1/profile-a-pass.jpg', 'name': 'pass.jpg', 'person': 'أحمد', 'doc': 'جواز السفر'},
      ],
      'updated_at': '2026-12-06T10:00:00Z',
    })!;
    expect(p.people.single.person, 'أحمد');
    expect(p.files.single.path, 'u1/profile-a-pass.jpg');
    expect(OfficeProfile.fromRpc(null), isNull);
  });
}
