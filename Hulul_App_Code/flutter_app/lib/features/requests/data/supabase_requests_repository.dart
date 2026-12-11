import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../../documents/data/attachment.dart';
import '../domain/request_rules.dart';
import 'requests_repository.dart';
import 'service_request.dart';

/// Requests on the server (owner 2026-11-24: the office must see them).
/// [everyone]: the office board of a staff member (RLS lets staff read all);
/// otherwise only the signed-in person's own requests.
class SupabaseRequestsRepository implements RequestsRepository {
  SupabaseRequestsRepository({this.everyone = false});

  final bool everyone;
  sb.SupabaseClient get _db => sb.Supabase.instance.client;

  String get _uid {
    final id = _db.auth.currentUser?.id;
    if (id == null) throw StateError('not signed in');
    return id;
  }

  static const _fileCols = 'id, name, size_bytes, created_at';
  static const _select = 'id, user_id, kind, title, details, urgent, deadline, status, agency, '
      'created_at, rating, client_seen_at, office_seen_at, deleted_at, profiles(name, phone, city), files($_fileCols), '
      'request_entries(id, kind, body, status, created_at, amount_cents, answer, paid_at, reply_to, request_entry_files(files($_fileCols)))';

  /// Newest columns first; older servers (0038 / 0036 not applied yet) get
  /// the same request without them, so nothing breaks before the owner
  /// runs the migration.
  static final _selects = [
    _select,
    _select
        .replaceFirst('client_seen_at, office_seen_at, deleted_at, ', '')
        .replaceFirst('paid_at, reply_to,', 'paid_at,'),
    _select
        .replaceFirst('client_seen_at, office_seen_at, deleted_at, ', '')
        .replaceFirst('paid_at, reply_to,', 'paid_at,')
        .replaceFirst('profiles(name, phone, city)', 'profiles(name, phone)'),
  ];
  static int _from = 0;

  Future<T> _tryEach<T>(Future<T> Function(String cols) run) async {
    for (var i = _from; i < _selects.length; i++) {
      try {
        final r = await run(_selects[i]);
        _from = i;
        return r;
      } on sb.PostgrestException {
        if (i == _selects.length - 1) rethrow;
      }
    }
    throw StateError('unreachable');
  }

  @override
  Future<List<ServiceRequest>> list() async {
    final rows = await _tryEach((cols) {
      var q = _db.from('requests').select(cols);
      if (!everyone) q = q.eq('user_id', _uid);
      return q.order('created_at', ascending: false);
    });
    return sortRequests([
      for (final r in rows)
        // The client's own list hides what he deleted; the office keeps it.
        if (everyone || r['deleted_at'] == null) requestFromRow(r, withClient: everyone)
    ]);
  }

  Future<ServiceRequest> _one(String id) async {
    final row = await _tryEach((cols) => _db.from('requests').select(cols).eq('id', id).single());
    return requestFromRow(row, withClient: everyone);
  }

  @override
  Future<void> markSeen(String requestId, {required bool office}) async {
    try {
      await _db.rpc('mark_request_seen', params: {'p_request': requestId, 'p_office': office});
    } on sb.PostgrestException {
      // Before 0038: the phone keeps its own "seen" (requestSeenProvider).
    }
  }

  @override
  Future<void> delete(String requestId) async {
    try {
      await _db.rpc('client_delete_request', params: {'p_request': requestId});
    } on sb.PostgrestException catch (e) {
      // Unknown function = 0038 not applied yet.
      if (e.code == 'PGRST202' || e.code == '42883') throw const RequestDeleteException(notReady: true);
      throw const RequestDeleteException();
    }
  }

  @override
  Future<ServiceRequest> create({
    required RequestKind kind,
    required String title,
    required String details,
    required bool urgent,
    DateTime? deadline,
    List<Attachment> attachments = const [],
    Agency agency = Agency.other,
  }) async {
    Future<Map<String, dynamic>> insert(String agencyName) => _db
        .from('requests')
        .insert({
          'user_id': _uid,
          'kind': kind.name,
          'title': title.trim(),
          'details': details.trim(),
          'urgent': urgent,
          'deadline': deadline == null ? null : dateOnly(deadline),
          'agency': agencyName,
        })
        .select('id')
        .single();
    Map<String, dynamic> row;
    try {
      row = await insert(agency.name);
    } on sb.PostgrestException catch (e) {
      // A new topic before server 0037: send it as "other" (the title
      // still names the topic), never lose the request.
      if (e.code != '23514' || oldAgencyNames.contains(agency.name)) rethrow;
      row = await insert(Agency.other.name);
    }
    final id = row['id'] as String;
    // Photos were saved first; now they are linked to the request.
    for (final a in attachments) {
      await _db.from('files').update({'request_id': id}).eq('id', a.id);
    }
    return _one(id);
  }

  @override
  Future<void> rate(String requestId, int value) =>
      _db.rpc('rate_request', params: {'req': requestId, 'v': value});

  @override
  Future<ServiceRequest> addEntry(String requestId, RequestEntry entry) async {
    Future<Map<String, dynamic>> insert({required bool withReply}) => _db
        .from('request_entries')
        .insert({
          'request_id': requestId,
          'author_id': _uid,
          'kind': entry.by.name,
          'body': entry.text.trim(),
          'status': entry.status?.name,
          if (entry.amountCents != null) 'amount_cents': entry.amountCents,
          if (entry.answer != null) 'answer': entry.answer!.name,
          if (withReply && entry.replyTo != null) 'reply_to': entry.replyTo,
        })
        .select('id')
        .single();
    Map<String, dynamic> row;
    try {
      row = await insert(withReply: true);
    } on sb.PostgrestException {
      // No reply_to column yet (0038): send the line without the quote.
      if (entry.replyTo == null) rethrow;
      row = await insert(withReply: false);
    }
    for (final f in entry.files) {
      await _db.from('request_entry_files').insert({'entry_id': row['id'], 'file_id': f.id});
    }
    return _one(requestId);
  }
}

String dateOnly(DateTime d) => '${d.year.toString().padLeft(4, '0')}-'
    '${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

Attachment fileFromRow(Map<String, dynamic> f) => Attachment(
      id: f['id'] as String,
      name: f['name'] as String? ?? '',
      sizeBytes: f['size_bytes'] as int? ?? 0,
      createdAt: DateTime.parse(f['created_at'] as String).toLocal(),
    );

/// One server row (with its files and thread) -> the app's request.
/// [withClient]: office board -> fill in who sent it.
ServiceRequest requestFromRow(Map<String, dynamic> r, {bool withClient = false}) {
  final who = withClient ? r['profiles'] as Map<String, dynamic>? : null;
  final entries = [
    for (final e in (r['request_entries'] as List? ?? const []))
      RequestEntry(
        id: e['id'] as String,
        at: DateTime.parse(e['created_at'] as String).toLocal(),
        by: EntryBy.values.asNameMap()[e['kind']] ?? EntryBy.client,
        text: e['body'] as String? ?? '',
        status: RequestStatus.values.asNameMap()[e['status']],
        amountCents: e['amount_cents'] as int?,
        answer: OfferAnswer.values.asNameMap()[e['answer']],
        paidAt: e['paid_at'] == null ? null : DateTime.parse(e['paid_at'] as String).toLocal(),
        replyTo: e['reply_to'] as String?,
        files: [
          for (final l in (e['request_entry_files'] as List? ?? const []))
            if (l['files'] != null) fileFromRow(l['files'] as Map<String, dynamic>),
        ],
      ),
  ]..sort((a, b) => a.at.compareTo(b.at));
  return ServiceRequest(
    id: r['id'] as String,
    kind: RequestKind.values.asNameMap()[r['kind']] ?? RequestKind.other,
    title: r['title'] as String? ?? '',
    details: r['details'] as String? ?? '',
    urgent: r['urgent'] as bool? ?? false,
    createdAt: DateTime.parse(r['created_at'] as String).toLocal(),
    deadline: r['deadline'] == null ? null : DateTime.parse(r['deadline'] as String),
    status: RequestStatus.values.asNameMap()[r['status']] ?? RequestStatus.received,
    agency: Agency.values.asNameMap()[r['agency']] ?? Agency.other,
    attachments: [
      for (final f in (r['files'] as List? ?? const [])) fileFromRow(f as Map<String, dynamic>)
    ],
    entries: entries,
    clientName: who?['name'] as String? ?? '',
    clientPhone: who?['phone'] as String? ?? '',
    clientCity: who?['city'] as String? ?? '',
    clientId: r['user_id'] as String?,
    rating: r['rating'] as int?,
    clientSeenAt: _at(r['client_seen_at']),
    officeSeenAt: _at(r['office_seen_at']),
    deletedAt: _at(r['deleted_at']),
  );
}

DateTime? _at(Object? v) => v is String ? DateTime.parse(v).toLocal() : null;
