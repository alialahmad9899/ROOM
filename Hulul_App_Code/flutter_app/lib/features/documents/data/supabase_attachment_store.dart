import 'dart:math';
import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../domain/attachment_rules.dart';
import 'attachment.dart';
import 'attachments_repository.dart';

/// Files on the server (owner 2026-11-24: the office must see them):
/// private bucket "files", folder = the person's id, a row in public.files.
/// Who may read what is decided by the server (RLS), not by the app.
class SupabaseAttachmentStore implements AttachmentStore {
  sb.SupabaseClient get _db => sb.Supabase.instance.client;

  @override
  Future<Attachment> save(PickedFile file) async {
    final uid = _db.auth.currentUser?.id;
    if (uid == null) throw StateError('not signed in');
    if (file.bytes.length > maxAttachmentBytes) throw ArgumentError('file too big');
    final path = '$uid/${DateTime.now().microsecondsSinceEpoch}-'
        '${Random().nextInt(1 << 30)}-${safeStorageName(file.name)}';
    await _db.storage.from('files').uploadBinary(
          path,
          file.bytes,
          fileOptions: sb.FileOptions(contentType: contentTypeFor(file.name)),
        );
    final Map<String, dynamic> row;
    try {
      row = await _db
          .from('files')
          .insert({'user_id': uid, 'path': path, 'name': file.name, 'size_bytes': file.bytes.length})
          .select('id, created_at')
          .single();
    } catch (_) {
      // No row = nobody could ever find or delete this file (DSGVO): remove it.
      try {
        await _db.storage.from('files').remove([path]);
      } catch (_) {}
      rethrow;
    }
    return Attachment(
      id: row['id'] as String,
      name: file.name,
      sizeBytes: file.bytes.length,
      createdAt: DateTime.parse(row['created_at'] as String).toLocal(),
    );
  }

  Future<String?> _path(String id) async {
    final row = await _db.from('files').select('path').eq('id', id).maybeSingle();
    return row?['path'] as String?;
  }

  @override
  Future<Uint8List?> read(String id) async {
    final path = await _path(id);
    if (path == null) return null;
    return _db.storage.from('files').download(path);
  }

  @override
  Future<void> delete(String id) async {
    final path = await _path(id);
    if (path == null) return;
    await _db.storage.from('files').remove([path]);
    await _db.from('files').delete().eq('id', id);
  }
}

/// Storage keys: Latin letters, digits, dot, dash, underscore only (Arabic
/// names stay in the row, the path only has to be unique).
String safeStorageName(String name) {
  final s = name.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
  final cut = s.length > 60 ? s.substring(s.length - 60) : s;
  return cut.isEmpty ? 'file' : cut;
}

String contentTypeFor(String name) {
  final n = name.toLowerCase();
  if (n.endsWith('.pdf')) return 'application/pdf';
  if (n.endsWith('.png')) return 'image/png';
  if (n.endsWith('.webp')) return 'image/webp';
  if (n.endsWith('.heic')) return 'image/heic';
  if (n.endsWith('.m4a')) return 'audio/mp4';
  if (n.endsWith('.webm')) return 'audio/webm';
  if (n.endsWith('.jpg') || n.endsWith('.jpeg')) return 'image/jpeg';
  return 'application/octet-stream';
}
