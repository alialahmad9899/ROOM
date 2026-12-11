import '../partner_terms.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../../documents/data/attachment.dart';
import '../../requests/data/supabase_requests_repository.dart' show fileFromRow;
import 'provider_application.dart';

/// Translators / specialists on the server (owner 2026-11-24).
/// Own application: RLS own rows. Approved partners: view public_partners
/// (safe columns only). Office: staff read and decide every application.
sb.SupabaseClient get _db => sb.Supabase.instance.client;

const _fileCols = 'id, name, size_bytes, created_at';
const _appSelect = 'id, kind, name, languages, plz, phone, about, status, created_at, decided_at, '
    'city, address, sworn, code, german_level, provider_application_files(files($_fileCols))';

ProviderApplication applicationFromRow(Map<String, dynamic> r) => ProviderApplication(
      id: r['id'] as String? ?? '',
      kind: ProviderKind.values.asNameMap()[r['kind']] ?? ProviderKind.other,
      name: r['name'] as String? ?? '',
      languages: [for (final l in (r['languages'] as List? ?? const [])) l as String],
      plz: r['plz'] as String? ?? '',
      phone: r['phone'] as String? ?? '',
      about: r['about'] as String? ?? '',
      createdAt: DateTime.parse((r['created_at'] ?? r['decided_at'] ?? '2027-01-01') as String).toLocal(),
      city: r['city'] as String? ?? 'Leipzig',
      address: r['address'] as String? ?? '',
      sworn: r['sworn'] as bool? ?? false,
      level: GermanLevel.values.asNameMap()[r['german_level']],
      code: r['code'] as String? ?? '',
      files: [
        for (final l in (r['provider_application_files'] as List? ?? const []))
          if (l['files'] != null) fileFromRow(l['files'] as Map<String, dynamic>),
      ],
      status: ApplicationStatus.values.asNameMap()[r['status'] ?? 'approved'] ??
          ApplicationStatus.pending,
      decidedAt: r['decided_at'] == null ? null : DateTime.parse(r['decided_at'] as String).toLocal(),
    );

/// The signed-in person's own application (or null).
Future<ProviderApplication?> loadMyApplication() async {
  final uid = _db.auth.currentUser?.id;
  if (uid == null) return null;
  final row = await _db
      .from('provider_applications')
      .select(_appSelect)
      .eq('user_id', uid)
      .order('created_at', ascending: false)
      .limit(1)
      .maybeSingle();
  return row == null ? null : applicationFromRow(row);
}

Future<void> sendApplication(ProviderApplication a) async {
  final uid = _db.auth.currentUser!.id;
  final row = await _db
      .from('provider_applications')
      .insert({
        'user_id': uid,
        'kind': a.kind.name,
        'name': a.name,
        'languages': a.languages,
        'plz': a.plz,
        'phone': a.phone,
        'about': a.about,
        'city': a.city,
        'address': a.address,
        'sworn': a.sworn,
        'german_level': a.level?.name,
        'code': a.code,
        // The app only sends after the tick (0020: required on insert).
        'terms_version': partnerTermsVersion,
        'terms_accepted_at': DateTime.now().toUtc().toIso8601String(),
      })
      .select('id')
      .single();
  for (final Attachment f in a.files) {
    await _db
        .from('provider_application_files')
        .insert({'application_id': row['id'], 'file_id': f.id});
  }
}

Future<void> withdrawApplication(String id) =>
    _db.from('provider_applications').delete().eq('id', id);

/// Approved partners for everyone (also before sign-in).
Future<List<ProviderApplication>> loadPublicPartners() async {
  final rows = await _db
      .from('public_partners')
      .select('id, kind, name, city, address, plz, languages, sworn, german_level, code, phone, about, decided_at')
      .order('decided_at', ascending: true);
  return [for (final r in rows) applicationFromRow(r)];
}

/// Office (staff): applications waiting for a decision, oldest first.
Future<List<ProviderApplication>> loadPendingApplications() async {
  final rows = await _db
      .from('provider_applications')
      .select(_appSelect)
      .eq('status', 'pending')
      .order('created_at', ascending: true);
  return [for (final r in rows) applicationFromRow(r)];
}

/// Office (staff): approve or refuse; the note stays internal.
Future<void> decideApplication(String id, ApplicationStatus status, {String note = ''}) async {
  await _db.from('provider_applications').update({'status': status.name}).eq('id', id);
  if (note.trim().isNotEmpty) {
    await _db.from('provider_notes').insert(
        {'application_id': id, 'author_id': _db.auth.currentUser!.id, 'body': note.trim()});
  }
}
