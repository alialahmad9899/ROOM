import 'dart:convert';
import 'dart:io' show Directory, File, Platform;
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:path_provider/path_provider.dart';

import 'vault.dart' show decryptBytes, encryptBytes;

/// Round 18 (owner 2026-12-08): a client who leaves the app in the middle
/// of a form finds everything again (text, choices, files, voice). Stored
/// ENCRYPTED on the phone only (AES-256-GCM, same as "أوراقي"); the key is
/// random and sits in the phone's secure key store (Android Keystore / iOS
/// Keychain), never on a server. Sending the form deletes the draft.
///
/// Without the secure store (tests, some browsers) drafts live in memory
/// only, so nothing readable is ever written to disk.
class DraftStore {
  DraftStore({FlutterSecureStorage? storage})
      : _secure = storage ?? const FlutterSecureStorage(),
        _memoryOnly = false;

  /// Tests (and places without a secure store): memory only.
  DraftStore.memory()
      : _secure = const FlutterSecureStorage(),
        _memoryOnly = true;

  static const _keyName = 'draft_key_v1';
  final FlutterSecureStorage _secure;
  final bool _memoryOnly;

  /// Fallback while no secure store / file system is reachable.
  static final Map<String, Map<String, dynamic>> _memory = {};

  Uint8List? _key;

  Future<Uint8List?> _ensureKey() async {
    if (_memoryOnly) return null;
    if (_key != null) return _key;
    try {
      final stored = await _secure.read(key: _keyName);
      if (stored != null) return _key = base64Decode(stored);
      final rnd = Random.secure();
      final k = Uint8List.fromList([for (var i = 0; i < 32; i++) rnd.nextInt(256)]);
      await _secure.write(key: _keyName, value: base64Encode(k));
      return _key = k;
    } catch (_) {
      return null; // no secure store here: memory only
    }
  }

  Future<File?> _file(String form) async {
    if (kIsWeb || _memoryOnly) return null;
    try {
      final dir = Directory('${(await getApplicationSupportDirectory()).path}/drafts');
      if (!dir.existsSync()) dir.createSync(recursive: true);
      return File('${dir.path}/$form.bin');
    } catch (_) {
      return null;
    }
  }

  Future<Map<String, dynamic>?> read(String form) async {
    final key = await _ensureKey();
    final f = key == null ? null : await _file(form);
    if (f == null || key == null) return _memory[form];
    try {
      if (!f.existsSync()) return null;
      final clear = await decryptBytes(await f.readAsBytes(), key);
      return jsonDecode(utf8.decode(clear)) as Map<String, dynamic>;
    } catch (_) {
      return null; // damaged or old key: start empty
    }
  }

  Future<void> write(String form, Map<String, dynamic> data) async {
    final key = await _ensureKey();
    final f = key == null ? null : await _file(form);
    if (f == null || key == null) {
      _memory[form] = data;
      return;
    }
    try {
      await f.writeAsBytes(await encryptBytes(utf8.encode(jsonEncode(data)), key), flush: true);
    } catch (_) {
      _memory[form] = data;
    }
  }

  Future<void> clear(String form) async {
    _memory.remove(form);
    final f = await _file(form);
    try {
      if (f != null && f.existsSync()) await f.delete();
    } catch (_) {}
  }

  /// Sign-out / account deleted: no draft stays behind for the next person.
  Future<void> clearAll() async {
    _memory.clear();
    if (kIsWeb || _memoryOnly) return;
    try {
      final dir = Directory('${(await getApplicationSupportDirectory()).path}/drafts');
      if (dir.existsSync()) await dir.delete(recursive: true);
    } catch (_) {}
  }
}

/// Under `flutter test` there is no key store: memory only.
final draftStoreProvider = Provider<DraftStore>((ref) =>
    !kIsWeb && Platform.environment.containsKey('FLUTTER_TEST') ? DraftStore.memory() : DraftStore());
