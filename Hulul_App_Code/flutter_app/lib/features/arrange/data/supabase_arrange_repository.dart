import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../../documents/data/attachment.dart';
import '../domain/arrange_rules.dart';
import 'appointment_request.dart';
import 'arrange_repository.dart';

/// "احجزلي موعد" on the server (owner 2026-11-24). The fee is set by the
/// server (0011); a client may later only add the referral (trigger).
class SupabaseArrangeRepository implements ArrangeRepository {
  SupabaseArrangeRepository({this.everyone = false});

  /// Office board of a staff member: every client's requests (RLS).
  final bool everyone;
  sb.SupabaseClient get _db => sb.Supabase.instance.client;

  String get _uid {
    final id = _db.auth.currentUser?.id;
    if (id == null) throw StateError('not signed in');
    return id;
  }

  static const _select = 'id, category, specialty, wished_place, city, plz, arabic_wish, '
      'insurance, insurance_name, referral, reason, urgency, windows, avoid, alternative, '
      'fee_euro, status, created_at, user_id, '
      'rfile:files!appointment_requests_referral_file_fkey(id, name, size_bytes, created_at)';

  @override
  Future<List<AppointmentRequest>> list() async {
    var q = _db.from('appointment_requests').select(_select);
    if (!everyone) q = q.eq('user_id', _uid);
    final rows = await q.order('created_at', ascending: false);
    return [for (final r in rows) arrangeFromRow(r)];
  }

  @override
  Future<AppointmentRequest> create(ArrangeDraft draft,
      {Attachment? referralFile, bool subscriber = false}) async {
    // Same building rules as on the device; the server then sets the fee.
    final a = requestFromDraft(draft,
        id: '', now: DateTime.now(), referralFile: referralFile, subscriber: subscriber);
    final row = await _db
        .from('appointment_requests')
        .insert({
          'user_id': _uid,
          'category': a.category.name,
          'specialty': a.specialty,
          'wished_place': a.wishedPlace,
          'city': a.city,
          'plz': a.plz,
          'arabic_wish': a.arabicWish,
          'insurance': a.insurance?.name,
          'insurance_name': a.insuranceName,
          'referral': a.referral?.name,
          'referral_file': a.referralFile?.id,
          'reason': a.reason,
          'urgency': a.urgency.name,
          'windows': [for (final w in a.windows) w.name],
          'avoid': a.avoid,
          'alternative': a.alternative.name,
          'fee_euro': a.feeEuro,
          'status': a.status.name,
        })
        .select(_select)
        .single();
    return arrangeFromRow(row);
  }

  @override
  Future<void> attachReferral(String id, Attachment file) async {
    await _db.from('appointment_requests').update({
      'referral': Referral.have.name,
      'referral_file': file.id,
      'status': ArrangeStatus.searching.name,
    }).eq('id', id);
  }
}

/// Server row -> the app's request (through the device JSON shape, so both
/// stores read the same way).
AppointmentRequest arrangeFromRow(Map<String, dynamic> r) {
  final f = r['rfile'] as Map<String, dynamic>?;
  return AppointmentRequest.fromJson({
    'userId': r['user_id'],
    'id': r['id'],
    'category': r['category'],
    'specialty': r['specialty'],
    'city': r['city'],
    'plz': r['plz'],
    'arabicWish': r['arabic_wish'],
    'insurance': r['insurance'],
    'insuranceName': r['insurance_name'],
    'referral': r['referral'],
    'reason': r['reason'],
    'urgency': r['urgency'],
    'windows': r['windows'],
    'avoid': r['avoid'],
    'alternative': r['alternative'],
    'fee': r['fee_euro'],
    'createdAt': DateTime.parse(r['created_at'] as String).toLocal().toIso8601String(),
    'status': r['status'],
    'wishedPlace': r['wished_place'],
    'referralFile': f == null
        ? null
        : {
            'id': f['id'],
            'name': f['name'],
            'size': f['size_bytes'],
            'createdAt': DateTime.parse(f['created_at'] as String).toLocal().toIso8601String(),
          },
  });
}
