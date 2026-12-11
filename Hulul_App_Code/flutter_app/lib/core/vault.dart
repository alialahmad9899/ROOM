import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart' show sha256;
import 'package:cryptography/cryptography.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Encryption of "أوراقي" on the phone (AES-256-GCM). The key comes from the
/// client's PIN (see PinStore) and lives only in memory while the wallet is
/// open; it is never stored. Without the PIN nobody can read the papers,
/// not even Hulul.

/// Marks encrypted text in storage.
const _textTag = 'enc1:';

final _aes = AesGcm.with256bits();

/// 32-byte key for the data, from the PBKDF2 result of the PIN.
Uint8List dataKeyFrom(List<int> master) =>
    Uint8List.fromList(sha256.convert([...utf8.encode('hulul-vault-key'), ...master]).bytes);

/// Check value stored instead of the PBKDF2 result itself.
String verifierFrom(List<int> master) =>
    base64Encode(sha256.convert([...utf8.encode('hulul-vault-check'), ...master]).bytes);

/// nonce (12) + cipher text + tag (16).
Future<Uint8List> encryptBytes(List<int> clear, Uint8List key) async {
  final box = await _aes.encrypt(clear, secretKey: SecretKey(key));
  return Uint8List.fromList(box.concatenation());
}

/// Throws when the key is wrong or the data was changed.
Future<Uint8List> decryptBytes(List<int> data, Uint8List key) async {
  final box = SecretBox.fromConcatenation(data, nonceLength: 12, macLength: 16);
  return Uint8List.fromList(await _aes.decrypt(box, secretKey: SecretKey(key)));
}

Future<String> encryptText(String clear, Uint8List key) async =>
    _textTag + base64Encode(await encryptBytes(utf8.encode(clear), key));

bool isEncryptedText(String s) => s.startsWith(_textTag);

Future<String> decryptText(String stored, Uint8List key) async =>
    utf8.decode(await decryptBytes(base64Decode(stored.substring(_textTag.length)), key));

/// The open wallet's key; null = locked. Locks itself after [idle]
/// without a tap anywhere in the app (owner 2026-11-24: the timer only
/// counted taps on the wallet page, so a family member typed on its own
/// page was lost when the wallet locked meanwhile).
DateTime? _pickingSince;

/// True while the phone's camera, scanner or file chooser is open for us.
/// The app counts as "paused" then; the vault must not lock mid-way.
/// Left open for longer than five minutes it locks as usual.
bool get pickingNow =>
    _pickingSince != null && DateTime.now().difference(_pickingSince!) < const Duration(minutes: 5);

Future<T> whilePicking<T>(Future<T> Function() pick) async {
  _pickingSince = DateTime.now();
  try {
    return await pick();
  } finally {
    // One frame later: the lifecycle events of coming back arrive first.
    Future<void>.delayed(const Duration(milliseconds: 500), () => _pickingSince = null);
  }
}

class VaultKey extends Notifier<Uint8List?> {
  /// Round 18 (owner): lock after 5 minutes without a tap, also when the
  /// app was in the background (was: at once when leaving the screen).
  static const idle = Duration(minutes: 5);
  Timer? _timer;

  /// Tests set a fake clock here (round 20); the real app uses the time.
  static DateTime Function() clock = DateTime.now;
  DateTime _last = clock();

  /// Back in the app: locked if the idle time passed meanwhile (timers do
  /// not run while the phone sleeps).
  void checkIdle() {
    if (state != null && clock().difference(_last) >= idle) close();
  }

  @override
  Uint8List? build() {
    ref.onDispose(() => _timer?.cancel());
    return null;
  }

  void open(Uint8List key) {
    state = key;
    touch();
  }

  void close() {
    _timer?.cancel();
    _timer = null;
    state = null;
  }

  /// Any tap while open starts the idle time again.
  void touch() {
    if (state == null) return;
    _last = clock();
    _timer?.cancel();
    _timer = Timer(idle, () => pickingNow ? touch() : close());
  }
}

final vaultKeyProvider = NotifierProvider<VaultKey, Uint8List?>(VaultKey.new);
