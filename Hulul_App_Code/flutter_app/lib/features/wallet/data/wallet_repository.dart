import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/vault.dart';
import '../../documents/data/attachment.dart';
import '../../documents/data/attachments_repository.dart';
import '../../settings/locale_controller.dart';
import '../domain/wallet_rules.dart';
import 'wallet_doc.dart';

/// Wallet storage on the phone, encrypted with the key of the open wallet.
/// Reading while locked gives nothing; writing while locked is refused.
/// Old unencrypted data (before 2026-11-24) is still read, and written back
/// encrypted on the next change.
class VaultPrefs {
  VaultPrefs(this._prefs, this._key);

  final SharedPreferences _prefs;
  final Uint8List? _key;

  bool get open => _key != null;

  Future<String?> read(String k) async {
    final raw = _prefs.getString(k);
    if (raw == null) return null;
    if (!isEncryptedText(raw)) return raw;
    if (_key == null) return null;
    return decryptText(raw, _key);
  }

  Future<void> write(String k, String clear) async {
    if (_key == null) throw StateError('wallet is locked');
    await _prefs.setString(k, await encryptText(clear, _key));
  }
}

/// Only the end dates, without any paper details: lets the home page and
/// the reminders know "a paper ends soon" while the wallet is locked.
const walletExpiryIndexKey = 'wallet_expiry_v1';

List<DateTime> readExpiryIndex(SharedPreferences prefs) => [
      for (final s in (jsonDecode(prefs.getString(walletExpiryIndexKey) ?? '[]') as List))
        DateTime.parse(s as String),
    ];

/// "أوراقي": on the device only, encrypted (owner 2026-11-23/24).
abstract interface class WalletRepository {
  Future<List<WalletDoc>> list();
  Future<void> save(WalletDoc doc);
  Future<void> delete(String id);
}

class LocalWalletRepository implements WalletRepository {
  LocalWalletRepository(SharedPreferences prefs, Uint8List? key)
      : _prefs = prefs,
        _vault = VaultPrefs(prefs, key);

  static const _key = 'wallet_v1';
  final SharedPreferences _prefs;
  final VaultPrefs _vault;

  Future<List<WalletDoc>> _read() async {
    final raw = await _vault.read(_key);
    if (raw == null) return [];
    return (jsonDecode(raw) as List)
        .map((e) => WalletDoc.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> _write(List<WalletDoc> all) async {
    await _vault.write(_key, jsonEncode([for (final d in all) d.toJson()]));
    await _prefs.setString(walletExpiryIndexKey,
        jsonEncode([for (final d in all) if (d.expiry != null) d.expiry!.toIso8601String()]));
  }

  /// Papers that end first come first; papers without an end date last.
  @override
  Future<List<WalletDoc>> list() async => (await _read())..sort(compareDocs);

  @override
  Future<void> save(WalletDoc doc) async =>
      _write([...(await _read()).where((d) => d.id != doc.id), doc]);

  @override
  Future<void> delete(String id) async =>
      _write((await _read()).where((d) => d.id != id).toList());

  /// Writes old unencrypted data back encrypted (first open after update).
  Future<void> encryptOldData() async {
    final raw = _prefs.getString(_key);
    if (raw != null && !isEncryptedText(raw) && _vault.open) await _write(await _read());
  }
}

int compareDocs(WalletDoc a, WalletDoc b) {
  if (a.expiry == null && b.expiry == null) return b.updatedAt.compareTo(a.updatedAt);
  if (a.expiry == null) return 1;
  if (b.expiry == null) return -1;
  return a.expiry!.compareTo(b.expiry!);
}

/// The wallet PIN: salt + a check value, wrong tries and wait time. The
/// PBKDF2 result itself is never stored: it gives the data key.
class PinStore {
  PinStore(this._prefs, {DateTime Function()? clock}) : _clock = clock ?? DateTime.now;

  static const _key = 'wallet_lock_v1';
  final SharedPreferences _prefs;
  final DateTime Function() _clock;

  Map<String, dynamic>? get _data {
    final raw = _prefs.getString(_key);
    return raw == null ? null : jsonDecode(raw) as Map<String, dynamic>;
  }

  Future<void> _put(Map<String, dynamic> m) => _prefs.setString(_key, jsonEncode(m));

  bool get hasPin => _data != null;

  /// While closed after too many wrong PINs.
  DateTime? get waitUntil {
    final w = _data?['waitUntil'] as String?;
    final d = w == null ? null : DateTime.parse(w);
    return d != null && d.isAfter(_clock()) ? d : null;
  }

  int get triesLeft => pinTries - (_data?['tries'] as int? ?? 0);

  /// New PIN; returns the data key for the open wallet.
  Future<Uint8List> setPin(String pin) async {
    if (!pinValid(pin)) throw ArgumentError('PIN must be 6 digits');
    final r = Random.secure();
    final salt = [for (var i = 0; i < 16; i++) r.nextInt(256)];
    final master = pbkdf2(pin, salt);
    await _put({
      'salt': base64Encode(salt),
      'check': verifierFrom(master),
      'it': pinIterations,
      'tries': 0,
    });
    return dataKeyFrom(master);
  }

  /// The data key for the right PIN, else null. Wrong PINs count; the 5th
  /// closes it for 5 minutes.
  Future<Uint8List?> unlock(String pin) async {
    final m = _data;
    if (m == null || waitUntil != null) return null;
    final salt = base64Decode(m['salt'] as String);
    final master = pbkdf2(pin, salt, iterations: m['it'] as int);
    final ok = m['check'] != null
        ? m['check'] == verifierFrom(master)
        // Older lock (stored the PBKDF2 result): accept once, then upgrade.
        : sameBytes(master, base64Decode(m['hash'] as String));
    if (ok) {
      await _put({...m, 'tries': 0, 'check': verifierFrom(master)}
        ..remove('waitUntil')
        ..remove('hash'));
      return dataKeyFrom(master);
    }
    final tries = (m['tries'] as int? ?? 0) + 1;
    await _put(tries >= pinTries
        ? ({...m, 'tries': 0, 'waitUntil': _clock().add(pinWait).toIso8601String()})
        : ({...m, 'tries': tries}..remove('waitUntil')));
    return null;
  }

  Future<bool> check(String pin) async => await unlock(pin) != null;
}

final walletRepositoryProvider = Provider<WalletRepository>((ref) => LocalWalletRepository(
    ref.watch(sharedPreferencesProvider), ref.watch(vaultKeyProvider)));

final pinStoreProvider =
    Provider<PinStore>((ref) => PinStore(ref.watch(sharedPreferencesProvider)));

final walletProvider =
    AsyncNotifierProvider<WalletController, List<WalletDoc>>(WalletController.new);

class WalletController extends AsyncNotifier<List<WalletDoc>> {
  @override
  Future<List<WalletDoc>> build() async {
    final repo = ref.watch(walletRepositoryProvider);
    if (repo is LocalWalletRepository) await repo.encryptOldData();
    return repo.list();
  }

  /// Saves the paper; new photos/PDFs are encrypted and stored first.
  Future<void> save({
    String? id,
    required WalletDocType type,
    required String memberId,
    required String number,
    required DateTime? expiry,
    required String note,
    String title = '',
    required List<Attachment> keptFiles,
    List<PickedFile> newFiles = const [],
  }) async {
    final key = ref.read(vaultKeyProvider);
    if (key == null) throw StateError('wallet is locked');
    // Wallet papers never leave the phone (owner decision), even signed in.
    final store = ref.read(deviceAttachmentStoreProvider);
    final saved = <Attachment>[];
    for (final f in newFiles) {
      final a = await store.save(PickedFile(f.name, await encryptBytes(f.bytes, key)));
      saved.add(a.asEncrypted(f.bytes.length));
    }
    final now = DateTime.now();
    final repo = ref.read(walletRepositoryProvider);
    await repo.save(WalletDoc(
      id: id ?? '${now.microsecondsSinceEpoch}-${Random().nextInt(1 << 20)}',
      type: type,
      memberId: memberId,
      number: number.trim(),
      expiry: expiry,
      note: note.trim(),
      title: type == WalletDocType.other ? title.trim() : '',
      files: [...keptFiles, ...saved],
      updatedAt: now,
    ));
    state = AsyncData(await repo.list());
  }

  Future<void> delete(String id) async {
    final repo = ref.read(walletRepositoryProvider);
    await repo.delete(id);
    state = AsyncData(await repo.list());
  }
}

/// Open = the key is in memory. Starts closed; closes again when the app
/// goes to the background or after 2 idle minutes.
final walletOpenProvider = Provider<bool>((ref) => ref.watch(vaultKeyProvider) != null);
