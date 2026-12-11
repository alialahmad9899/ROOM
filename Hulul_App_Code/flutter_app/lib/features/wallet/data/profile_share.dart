import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show debugPrint;

import 'package:crypto/crypto.dart' show sha256;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../../../core/app_flavor.dart';
import '../../../core/server_config.dart';
import '../../../core/vault.dart';
import '../../../l10n/app_localizations.dart';
import '../../auth/auth_repository.dart';
import '../../documents/data/attachments_repository.dart';
import '../../documents/data/supabase_attachment_store.dart' show contentTypeFor, safeStorageName;
import '../../profile/data/profile.dart';
import '../../profile/data/profile_repository.dart';
import '../../settings/locale_controller.dart' show sharedPreferencesProvider;
import '../domain/card_fields.dart';
import '../ui/my_card_screen.dart' show cardShareText, memberProfile;
import '../ui/share_office.dart' show docShareLine;
import '../ui/wallet_labels.dart';
import 'family.dart';
import 'my_card_repository.dart';
import 'wallet_doc.dart';
import 'wallet_repository.dart' show walletProvider;

/// "خلّي المكتب يشوف ملفي" (owner 2026-12-06): the wallet stays on the phone;
/// while this switch is on, ONE copy (text lines + photos/PDFs) is kept on the
/// server for the Hulul office only, so the office can fill the client's
/// forms. Off = the copy is deleted. Every opening by the office is logged
/// (server 0035, office_open_profile) and the client can see that log.

/// One person's part of the copy.
class SharedPerson {
  const SharedPerson(this.person, this.text);
  final String person;
  final String text;

  Map<String, dynamic> toJson() => {'person': person, 'text': text};
  static SharedPerson fromJson(Map<String, dynamic> j) =>
      SharedPerson(j['person'] as String? ?? '', j['text'] as String? ?? '');
}

/// One photo/PDF of the copy. [path] = storage path in bucket "files".
class SharedFile {
  const SharedFile({required this.path, required this.name, required this.person, required this.doc});
  final String path;
  final String name;
  final String person;
  final String doc;

  Map<String, dynamic> toJson() => {'path': path, 'name': name, 'person': person, 'doc': doc};
  static SharedFile fromJson(Map<String, dynamic> j) => SharedFile(
    path: j['path'] as String? ?? '',
    name: j['name'] as String? ?? '',
    person: j['person'] as String? ?? '',
    doc: j['doc'] as String? ?? '',
  );
}

/// A file of the wallet that belongs in the copy (bytes read when needed).
class LocalFileRef {
  const LocalFileRef({
    required this.attachmentId,
    required this.name,
    required this.encrypted,
    required this.person,
    required this.doc,
  });
  final String attachmentId;
  final String name;
  final bool encrypted;
  final String person;
  final String doc;

  /// Stable storage name: same file = same path, so it is uploaded once.
  String pathFor(String uid) => '$uid/profile-$attachmentId-${safeStorageName(name)}';
}

/// What the copy should be right now (pure, for tests).
class ProfileSnapshot {
  const ProfileSnapshot(this.people, this.files);
  final List<SharedPerson> people;
  final List<LocalFileRef> files;

  bool get isEmpty => people.isEmpty && files.isEmpty;

  /// Changes when anything shared changes; equal = nothing to upload.
  String get signature => sha256
      .convert(
        utf8.encode(
          jsonEncode([
            for (final p in people) p.toJson(),
            for (final f in files) '${f.attachmentId}|${f.person}|${f.doc}',
          ]),
        ),
      )
      .toString();
}

/// Builds the copy from the wallet: per person a header, every paper as a
/// German + Arabic line, and the filled numbers; all photos/PDFs of papers.
ProfileSnapshot buildSnapshot(
  AppLocalizations t, {
  required Profile me,
  required List<FamilyMember> family,
  required List<WalletDoc> docs,
  required Map<String, Map<CardField, String>> cards,
  DateTime? now,
}) {
  final people = <SharedPerson>[];
  final files = <LocalFileRef>[];
  final persons = <(String, String, Profile)>[
    ('', me.name.isEmpty ? t.walletMe : me.name, me),
    // Round 18 (owner, GDPR): the client's consent covers him and his
    // children under 18; an adult member only when "هو موافق" is ticked.
    for (final m in family)
      if (m.sharedWithOffice(now ?? DateTime.now())) (m.id, m.name, memberProfile(m, cards[m.id] ?? const {})),
  ];
  for (final (id, name, profile) in persons) {
    final mine = docsOf(id, docs, family);
    final numbers = cardShareText(t, profile, cards[id] ?? const {});
    if (mine.isEmpty && numbers.isEmpty) continue;
    people.add(
      SharedPerson(
        name,
        [
          if (mine.isNotEmpty) [for (final d in mine) docShareLine(t, d)].join('\n'),
          if (numbers.isNotEmpty) numbers,
        ].join('\n\n'),
      ),
    );
    for (final d in mine) {
      for (final a in d.files) {
        files.add(
          LocalFileRef(attachmentId: a.id, name: a.name, encrypted: a.encrypted, person: name, doc: docLabel(t, d)),
        );
      }
    }
  }
  return ProfileSnapshot(people, files);
}

/// Server side of the copy (fake in tests).
abstract interface class ProfileShareBackend {
  String? get uid;
  Future<List<String>> storedPaths();
  Future<void> upload(String path, Uint8List bytes, String name);
  Future<void> remove(List<String> paths);
  Future<void> put(List<SharedPerson> people, List<SharedFile> files);
  Future<void> deleteRow();
  Future<List<ProfileAccess>> accessLog();
}

class ProfileAccess {
  const ProfileAccess(this.at, this.staffName);
  final DateTime at;
  final String staffName;
}

class SupabaseProfileShareBackend implements ProfileShareBackend {
  sb.SupabaseClient get _db => sb.Supabase.instance.client;

  @override
  String? get uid => _db.auth.currentUser?.id;

  @override
  Future<List<String>> storedPaths() async {
    final u = uid!;
    final all = await _db.storage.from('files').list(path: u, searchOptions: const sb.SearchOptions(limit: 1000));
    return [
      for (final o in all)
        if (o.name.startsWith('profile-')) '$u/${o.name}',
    ];
  }

  @override
  Future<void> upload(String path, Uint8List bytes, String name) => _db.storage
      .from('files')
      .uploadBinary(path, bytes, fileOptions: sb.FileOptions(contentType: contentTypeFor(name), upsert: true));

  @override
  Future<void> remove(List<String> paths) async {
    if (paths.isNotEmpty) await _db.storage.from('files').remove(paths);
  }

  @override
  Future<void> put(List<SharedPerson> people, List<SharedFile> files) => _db.from('profile_shares').upsert({
    'client_id': uid,
    'data': [for (final p in people) p.toJson()],
    'files': [for (final f in files) f.toJson()],
    'updated_at': DateTime.now().toUtc().toIso8601String(),
  });

  @override
  Future<void> deleteRow() => _db.from('profile_shares').delete().eq('client_id', uid!);

  @override
  Future<List<ProfileAccess>> accessLog() async {
    final rows = await _db.from('profile_access_log').select('at, staff_name').order('at', ascending: false).limit(50);
    return [
      for (final r in rows)
        ProfileAccess(DateTime.parse(r['at'] as String).toLocal(), r['staff_name'] as String? ?? ''),
    ];
  }
}

final profileShareBackendProvider = Provider<ProfileShareBackend>((_) => SupabaseProfileShareBackend());

/// The switch can be shown: client app, server on, signed in.
final profileShareAvailableProvider = Provider<bool>(
  (ref) => !isAdminApp && serverConfigured && ref.watch(serverSignedInProvider),
);

const _onKey = 'profile_share_on_v1';
const _sigKey = 'profile_share_sig_v1';

final profileShareProvider = NotifierProvider<ProfileShareController, bool>(ProfileShareController.new);

class ProfileShareController extends Notifier<bool> {
  bool _busy = false;
  bool _again = false;

  @override
  bool build() => ref.watch(sharedPreferencesProvider).getBool(_onKey) ?? false;

  /// Turn on: upload the copy; only shown as on after it is really saved.
  Future<void> enable(AppLocalizations t) async {
    final prefs = ref.read(sharedPreferencesProvider);
    await prefs.remove(_sigKey);
    await _sync(t, force: true);
    await prefs.setBool(_onKey, true);
    state = true;
  }

  /// Turn off: delete the row and every profile file on the server.
  Future<void> disable() async {
    final b = ref.read(profileShareBackendProvider);
    await b.deleteRow();
    await b.remove(await b.storedPaths());
    final prefs = ref.read(sharedPreferencesProvider);
    await prefs.setBool(_onKey, false);
    await prefs.remove(_sigKey);
    state = false;
  }

  /// After a wallet change: brings the copy up to date (no-op when off,
  /// locked or unchanged). Failures stay silent; the next change retries.
  Future<void> refresh(AppLocalizations t) async {
    // Signed out: the backend has no user and this fails silently.
    if (!state) return;
    try {
      await _sync(t);
    } catch (_) {}
  }

  Future<void> _sync(AppLocalizations t, {bool force = false}) async {
    if (_busy) {
      _again = true;
      return;
    }
    _busy = true;
    try {
      do {
        _again = false;
        await _syncOnce(t, force: force);
      } while (_again);
    } finally {
      _busy = false;
    }
  }

  Future<void> _syncOnce(AppLocalizations t, {required bool force}) async {
    final key = ref.read(vaultKeyProvider);
    if (key == null) throw StateError('wallet is locked');
    final b = ref.read(profileShareBackendProvider);
    final uid = b.uid;
    if (uid == null) throw StateError('not signed in');
    final family = await ref.read(familyProvider.future);
    final cards = <String, Map<CardField, String>>{
      '': await ref.read(cardOfProvider('').future),
      for (final m in family) m.id: await ref.read(cardOfProvider(m.id).future),
    };
    final snap = buildSnapshot(
      t,
      me: await ref.read(profileProvider.future),
      family: family,
      docs: await ref.read(walletProvider.future),
      cards: cards,
    );
    final prefs = ref.read(sharedPreferencesProvider);
    if (!force && prefs.getString(_sigKey) == snap.signature) return;

    final stored = (await b.storedPaths()).toSet();
    final device = ref.read(deviceAttachmentStoreProvider);
    final shared = <SharedFile>[];
    for (final f in snap.files) {
      final path = f.pathFor(uid);
      if (!stored.contains(path)) {
        var bytes = await device.read(f.attachmentId);
        if (bytes == null) continue;
        if (f.encrypted) bytes = await decryptBytes(bytes, key);
        await b.upload(path, bytes, f.name);
      }
      shared.add(SharedFile(path: path, name: f.name, person: f.person, doc: f.doc));
    }
    await b.put(snap.people, shared);
    final keep = {for (final s in shared) s.path};
    await b.remove([
      for (final p in stored)
        if (!keep.contains(p)) p,
    ]);
    await prefs.setString(_sigKey, snap.signature);
  }
}

/// What the office gets from office_open_profile (logged on the server).
class OfficeProfile {
  const OfficeProfile(this.people, this.files, this.updatedAt);
  final List<SharedPerson> people;
  final List<SharedFile> files;
  final DateTime? updatedAt;

  static OfficeProfile? fromRpc(Object? raw) {
    if (raw is! Map) return null;
    final at = raw['updated_at'] as String?;
    return OfficeProfile(
      [for (final p in (raw['data'] as List? ?? const [])) SharedPerson.fromJson(Map<String, dynamic>.from(p as Map))],
      [for (final f in (raw['files'] as List? ?? const [])) SharedFile.fromJson(Map<String, dynamic>.from(f as Map))],
      at == null ? null : DateTime.parse(at).toLocal(),
    );
  }
}

/// Office: clients (of [ids]) whose file is shared. No log line.
final officeProfileFlagsProvider = FutureProvider.family<Set<String>, String>((ref, clientId) async {
  if (!serverConfigured) return const {};
  final rows = await sb.Supabase.instance.client.rpc(
    'office_profile_flags',
    params: {
      'p_clients': [clientId],
    },
  );
  return {for (final r in (rows as List)) r is Map ? r.values.first.toString() : r.toString()};
});

/// Office: open the file (writes a log line the client can see).
Future<OfficeProfile?> officeOpenProfile(String clientId) async {
  final raw = await sb.Supabase.instance.client.rpc('office_open_profile', params: {'p_client': clientId});
  return OfficeProfile.fromRpc(raw);
}

Future<Uint8List> officeProfileFile(String path) async {
  try {
    return await sb.Supabase.instance.client.storage.from('files').download(path);
  } catch (e) {
    // Round 20: the real reason is kept for the logs (before, every error
    // looked like "check the internet").
    debugPrint('office profile file "$path" failed: ${describeStorageError(e)}');
    rethrow;
  }
}

/// The server answered and said no / not found (policy, file gone, share
/// switched off) - not a network problem.
bool isStorageRefusal(Object e) => e is sb.StorageException;

String describeStorageError(Object e) => e is sb.StorageException
    ? 'StorageException status=${e.statusCode} message=${e.message} error=${e.error}'
    : e.toString();
