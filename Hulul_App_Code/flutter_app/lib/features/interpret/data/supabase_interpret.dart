import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../../documents/data/attachment.dart';
import '../../requests/data/supabase_requests_repository.dart' show dateOnly, fileFromRow;
import 'interpret_request.dart';

/// Interpreter / translation requests on the server (owner 2026-11-24).
/// RLS decides who sees what: the client their own, an approved partner the
/// open ones in his languages and his own, staff all (but never the papers:
/// 0004). Steps the client may take go through client_interpret_step, a
/// partner takes a request through partner_take.
sb.SupabaseClient get _db => sb.Supabase.instance.client;

const _fileCols = 'id, name, size_bytes, created_at';
const _select = 'id, user_id, kind, language, starts_at, minutes, place, plz, medical, certified, '
    'note, status, offer_name, offer_phone, offer_note, created_at, pages, wanted_provider, '
    'share_consent_at, price, due_date, finished_at, interpret_files(files($_fileCols)), '
    'interpret_messages(by_role, body, created_at, interpret_message_files(files($_fileCols)))';

DateTime? _t(Object? v) => v == null ? null : DateTime.parse(v as String).toLocal();

/// Server row -> request. [partnerNames]: partner id -> name (public list),
/// for "the client asked for this translator".
InterpretRequest interpretFromRow(Map<String, dynamic> r,
    {required String? me, Map<String, String> partnerNames = const {}}) {
  final thread = [
    for (final m in (r['interpret_messages'] as List? ?? const []))
      InterpretMessage(
        at: DateTime.parse(m['created_at'] as String).toLocal(),
        by: InterpretBy.values.asNameMap()[m['by_role']] ?? InterpretBy.client,
        text: m['body'] as String? ?? '',
        files: [
          for (final l in (m['interpret_message_files'] as List? ?? const []))
            if (l['files'] != null) fileFromRow(l['files'] as Map<String, dynamic>),
        ],
      ),
  ]..sort((a, b) => a.at.compareTo(b.at));
  final wanted = r['wanted_provider'] as String?;
  return InterpretRequest(
    id: r['id'] as String,
    kind: InterpretKind.values.asNameMap()[r['kind']] ?? InterpretKind.appointment,
    language: r['language'] as String? ?? 'ar',
    createdAt: DateTime.parse(r['created_at'] as String).toLocal(),
    when: _t(r['starts_at']),
    minutes: r['minutes'] as int? ?? 0,
    place: r['place'] as String? ?? '',
    plz: r['plz'] as String? ?? '',
    medical: r['medical'] as bool? ?? false,
    certified: r['certified'] as bool? ?? false,
    pages: r['pages'] as int? ?? 0,
    note: r['note'] as String? ?? '',
    files: [
      for (final l in (r['interpret_files'] as List? ?? const []))
        if (l['files'] != null) fileFromRow(l['files'] as Map<String, dynamic>),
    ],
    wantedTranslator: wanted == null ? '' : (partnerNames[wanted] ?? ''),
    wantedProviderId: wanted ?? '',
    shareConsentAt: _t(r['share_consent_at']),
    status: InterpretStatus.values.asNameMap()[r['status']] ?? InterpretStatus.searching,
    offerName: r['offer_name'] as String? ?? '',
    offerPhone: r['offer_phone'] as String? ?? '',
    offerNote: r['offer_note'] as String? ?? '',
    price: r['price'] as String? ?? '',
    dueDate: r['due_date'] == null ? null : DateTime.parse(r['due_date'] as String),
    thread: thread,
    finishedAt: _t(r['finished_at']),
    mine: me != null && r['user_id'] == me,
    userId: r['user_id'] as String?,
  );
}

/// Every request this person may see, newest first.
Future<List<InterpretRequest>> loadInterpret(Map<String, String> partnerNames) async {
  final me = _db.auth.currentUser?.id;
  final rows = await _db
      .from('interpret_requests')
      .select(_select)
      .order('created_at', ascending: false);
  return [for (final r in rows) interpretFromRow(r, me: me, partnerNames: partnerNames)];
}

Future<void> insertInterpret(InterpretRequest r) async {
  final row = await _db
      .from('interpret_requests')
      .insert({
        'user_id': _db.auth.currentUser!.id,
        'kind': r.kind.name,
        'language': r.language,
        'starts_at': r.when?.toUtc().toIso8601String(),
        'minutes': r.minutes,
        'place': r.place,
        'plz': r.plz,
        'medical': r.medical,
        'certified': r.certified,
        'pages': r.pages,
        'note': r.note,
        'wanted_provider': r.wantedProviderId.isEmpty ? null : r.wantedProviderId,
        'share_consent_at': r.shareConsentAt?.toUtc().toIso8601String(),
      })
      .select('id')
      .single();
  for (final Attachment f in r.files) {
    await _db.from('interpret_files').insert({'request_id': row['id'], 'file_id': f.id});
  }
}

/// Approved partner takes an open request (name and phone from his file).
Future<void> partnerTake(String id, {String price = '', DateTime? due, String note = ''}) =>
    _db.rpc('partner_take', params: {
      'req': id,
      'p_price': price.trim(),
      'p_due': due == null ? null : dateOnly(due),
      'p_note': note.trim(),
    });

/// Office (staff) offers a translator it found itself.
Future<void> officeOffer(String id,
        {required String name,
        required String phone,
        String note = '',
        String price = '',
        DateTime? due}) =>
    _db.from('interpret_requests').update({
      'status': 'offered',
      'offer_name': name.trim(),
      'offer_phone': phone.trim(),
      'offer_note': note.trim(),
      'price': price.trim(),
      'due_date': due == null ? null : dateOnly(due),
    }).eq('id', id).eq('status', 'searching');

/// Office (staff): nobody found.
Future<void> officeNotFound(String id) => _db
    .from('interpret_requests')
    .update({'status': 'notFound', 'finished_at': DateTime.now().toUtc().toIso8601String()})
    .eq('id', id);

/// Client: accept the offer ('confirmed') or cancel ('cancelled').
Future<void> clientStep(String id, String step) =>
    _db.rpc('client_interpret_step', params: {'req': id, 'step': step});

/// A line in the request thread; a translator's files on a confirmed
/// document request mark it delivered (server trigger).
Future<void> addInterpretMessage(String id,
    {required InterpretBy by, String text = '', List<Attachment> files = const []}) async {
  final row = await _db
      .from('interpret_messages')
      .insert({
        'request_id': id,
        'author_id': _db.auth.currentUser!.id,
        'by_role': by.name,
        'body': text.trim(),
      })
      .select('id')
      .single();
  for (final f in files) {
    await _db.from('interpret_message_files').insert({'message_id': row['id'], 'file_id': f.id});
  }
}
