import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:local_auth/local_auth.dart';

/// Opening "أوراقي" with fingerprint / face (owner spec 2026-11-22: lock =
/// PIN, password or biometrics). The PIN stays the master: the wallet key
/// (derived from the PIN) is copied into the phone's Keystore/Keychain via
/// flutter_secure_storage and released only after a successful biometric
/// check. Changing the PIN or withdrawing consent turns it off.
abstract interface class BiometricUnlock {
  /// Phone can do it (hardware + something enrolled). Web: never.
  Future<bool> available();
  Future<bool> enabled();

  /// Asks for the fingerprint once, then stores [key]. False if refused.
  Future<bool> enable(Uint8List key, String reason);
  Future<void> disable();

  /// Fingerprint, then the stored key; null if refused or not set.
  Future<Uint8List?> unlock(String reason);
}

class DeviceBiometricUnlock implements BiometricUnlock {
  DeviceBiometricUnlock({LocalAuthentication? auth, FlutterSecureStorage? storage})
      : _auth = auth ?? LocalAuthentication(),
        _storage = storage ?? const FlutterSecureStorage();

  static const _key = 'wallet_bio_key_v1';
  final LocalAuthentication _auth;
  final FlutterSecureStorage _storage;

  @override
  Future<bool> available() async {
    if (kIsWeb) return false;
    try {
      return await _auth.isDeviceSupported() && (await _auth.getAvailableBiometrics()).isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> enabled() async {
    if (kIsWeb) return false;
    try {
      return await _storage.containsKey(key: _key);
    } catch (_) {
      return false;
    }
  }

  Future<bool> _check(String reason) async {
    try {
      return await _auth.authenticate(localizedReason: reason, biometricOnly: true);
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> enable(Uint8List key, String reason) async {
    if (!await _check(reason)) return false;
    await _storage.write(key: _key, value: base64Encode(key));
    return true;
  }

  @override
  Future<void> disable() async {
    if (kIsWeb) return;
    try {
      await _storage.delete(key: _key);
    } catch (_) {}
  }

  @override
  Future<Uint8List?> unlock(String reason) async {
    if (!await enabled() || !await _check(reason)) return null;
    final v = await _storage.read(key: _key);
    return v == null ? null : base64Decode(v);
  }
}

/// No biometrics (web, tests).
class NoBiometricUnlock implements BiometricUnlock {
  const NoBiometricUnlock();
  @override
  Future<bool> available() async => false;
  @override
  Future<bool> enabled() async => false;
  @override
  Future<bool> enable(Uint8List key, String reason) async => false;
  @override
  Future<void> disable() async {}
  @override
  Future<Uint8List?> unlock(String reason) async => null;
}

final biometricUnlockProvider = Provider<BiometricUnlock>(
    (ref) => kIsWeb ? const NoBiometricUnlock() : DeviceBiometricUnlock());
