import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../auth/auth_repository.dart';
import '../../settings/locale_controller.dart';
import 'attachment.dart';
import 'supabase_attachment_store.dart';

/// Thrown when the device has no room left for the file.
class StorageFullException implements Exception {}

/// Where attachment bytes are kept. Today on the device (temporary, owner
/// 2026-11-23); later server storage replaces this class.
abstract interface class AttachmentStore {
  Future<Attachment> save(PickedFile file);
  Future<Uint8List?> read(String id);
  Future<void> delete(String id);
}

class LocalAttachmentStore implements AttachmentStore {
  LocalAttachmentStore(this._prefs, {DateTime Function()? clock})
      : _clock = clock ?? DateTime.now;

  static const _prefix = 'file_v1_';
  final SharedPreferences _prefs;
  final DateTime Function() _clock;

  @override
  Future<Attachment> save(PickedFile file) async {
    final now = _clock();
    final a = Attachment(
      id: '${now.microsecondsSinceEpoch}-${Random().nextInt(1 << 20)}',
      name: file.name,
      sizeBytes: file.bytes.length,
      createdAt: now,
    );
    try {
      final ok = await _prefs.setString('$_prefix${a.id}', base64Encode(file.bytes));
      if (!ok) throw StorageFullException();
    } on StorageFullException {
      rethrow;
    } catch (_) {
      throw StorageFullException();
    }
    return a;
  }

  @override
  Future<Uint8List?> read(String id) async {
    final raw = _prefs.getString('$_prefix$id');
    return raw == null ? null : base64Decode(raw);
  }

  @override
  Future<void> delete(String id) async => _prefs.remove('$_prefix$id');

  bool has(String id) => _prefs.containsKey('$_prefix$id');
}

/// Signed in: new files go to the server; files already on this device
/// (wallet papers, encrypted, and anything saved before sign-in) are still
/// read and deleted here.
class RoutingAttachmentStore implements AttachmentStore {
  RoutingAttachmentStore(this._server, this._device);

  final AttachmentStore _server;
  final LocalAttachmentStore _device;

  @override
  Future<Attachment> save(PickedFile file) => _server.save(file);

  @override
  Future<Uint8List?> read(String id) =>
      _device.has(id) ? _device.read(id) : _server.read(id);

  @override
  Future<void> delete(String id) =>
      _device.has(id) ? _device.delete(id) : _server.delete(id);
}

/// Signed in with a server: files go to the server (the office sees them).
/// Else on the device, as before. The wallet ("أوراقي") keeps its own
/// encrypted device store and never uses this one for its papers.
final attachmentStoreProvider = Provider<AttachmentStore>((ref) {
  final device = ref.watch(deviceAttachmentStoreProvider);
  return ref.watch(serverSignedInProvider)
      ? RoutingAttachmentStore(SupabaseAttachmentStore(), device)
      : device;
});

/// Always this phone (the wallet "أوراقي" stays on the device, encrypted).
final deviceAttachmentStoreProvider = Provider<LocalAttachmentStore>(
    (ref) => LocalAttachmentStore(ref.watch(sharedPreferencesProvider)));
