import 'dart:typed_data';

import 'package:crypto/crypto.dart';

/// "أوراقي" rules (owner spec 2026-11-22, prototype wallet). Pure Dart.

/// PIN = exactly 6 digits 0-9.
bool pinValid(String pin) => RegExp(r'^\d{6}$').hasMatch(pin);

/// 5 wrong PINs -> wallet closed for 5 minutes.
const pinTries = 5;
const pinWait = Duration(minutes: 5);

/// PBKDF2 rounds; the server version may use more.
const pinIterations = 20000;

/// PBKDF2-HMAC-SHA256, one 32-byte block. Only this hash is stored, never
/// the PIN itself.
Uint8List pbkdf2(String secret, List<int> salt, {int iterations = pinIterations}) {
  final mac = Hmac(sha256, Uint8List.fromList(secret.codeUnits));
  var u = mac.convert([...salt, 0, 0, 0, 1]).bytes;
  final out = Uint8List.fromList(u);
  for (var i = 1; i < iterations; i++) {
    u = mac.convert(u).bytes;
    for (var j = 0; j < out.length; j++) {
      out[j] ^= u[j];
    }
  }
  return out;
}

/// Compare without stopping at the first difference.
bool sameBytes(List<int> a, List<int> b) {
  if (a.length != b.length) return false;
  var diff = 0;
  for (var i = 0; i < a.length; i++) {
    diff |= a[i] ^ b[i];
  }
  return diff == 0;
}

enum ExpiryState { none, ok, soon, expired }

/// Reminder window: 90 days before the end (residence permits need time).
const expirySoonDays = 90;

/// Whole days from today to [expiry] (negative = already over).
int daysLeft(DateTime expiry, DateTime now) {
  final a = DateTime.utc(now.year, now.month, now.day);
  final b = DateTime.utc(expiry.year, expiry.month, expiry.day);
  return b.difference(a).inDays;
}

ExpiryState expiryOf(DateTime? expiry, DateTime now) {
  if (expiry == null) return ExpiryState.none;
  final d = daysLeft(expiry, now);
  if (d < 0) return ExpiryState.expired;
  if (d <= expirySoonDays) return ExpiryState.soon;
  return ExpiryState.ok;
}
