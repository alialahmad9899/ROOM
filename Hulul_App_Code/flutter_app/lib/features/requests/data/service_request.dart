import '../../documents/data/attachment.dart';

/// lawyerCase (owner 2026-12-01): Hulul follows a case with a lawyer from
/// the office (calls the lawyer, explains, translates the lawyer's letters).
enum RequestKind { letter, application, other, lawyerCase }

/// The 4 steps the client sees (prototype tracker).
enum RequestStatus { received, reviewing, working, done }

/// Which office the letter is from. The client's case file is sorted by it
/// (owner 2026-11-23: Jobcenter, Familienkasse, Kinderzuschlag, residence ...).
/// Owner 2026-12-07: "عندي بوست أو معاملة" offers every topic of the
/// consultation booking too (citizenship, permanent residence ...). Picker
/// order = enum order; stored by name (server 0037 allows the new names).
enum Agency {
  jobcenter,
  familienkasse,
  kinderzuschlag,
  auslaenderbehoerde,
  niederlassung,
  einbuergerung,
  heirat,
  scheidung,
  unterhalt,
  arbeit,
  vertrag,
  schuleKita,
  miete,
  wohngeld,
  krankenkasse,
  rentenversicherung,
  pflege,
  schulden,
  finanzamt,
  sozialamt,
  other,
}

/// Names the server knew before 0037 (fallback while it is not applied).
const oldAgencyNames = {
  'jobcenter', 'familienkasse', 'kinderzuschlag', 'auslaenderbehoerde', 'krankenkasse',
  'finanzamt', 'wohngeld', 'rentenversicherung', 'schuleKita', 'sozialamt', 'other',
};

/// Who wrote a line in the request thread.
/// [note] = internal staff note: NEVER shown to the client.
/// offer = the office sends a price, answer = the client's reply to it
/// (owner 2026-11-24, server 0019).
enum EntryBy { client, office, note, status, offer, answer }

/// Client reply to a price offer.
enum OfferAnswer { online, office, no }

/// One line in the request thread (like a chat).
class RequestEntry {
  const RequestEntry({
    required this.id,
    required this.at,
    required this.by,
    this.text = '',
    this.files = const [],
    this.status,
    this.staff = '',
    this.amountCents,
    this.answer,
    this.paidAt,
    this.replyTo,
  });

  final String id;
  final DateTime at;
  final EntryBy by;

  /// Round 18: the line this one answers (WhatsApp "reply"), or null.
  final String? replyTo;
  final String text;
  final List<Attachment> files;

  /// Set when [by] is [EntryBy.status]: the new step.
  final RequestStatus? status;

  /// Staff member name for office lines and notes.
  final String staff;

  /// [EntryBy.offer]: the price in cents; [paidAt] once paid online.
  final int? amountCents;
  final DateTime? paidAt;

  /// [EntryBy.answer]: what the client chose.
  final OfferAnswer? answer;

  bool get visibleToClient => by != EntryBy.note;

  Map<String, dynamic> toJson() => {
        'id': id,
        'at': at.toIso8601String(),
        'by': by.name,
        'text': text,
        'files': [for (final f in files) f.toJson()],
        if (status != null) 'status': status!.name,
        'staff': staff,
        if (amountCents != null) 'amount': amountCents,
        if (answer != null) 'answer': answer!.name,
        if (paidAt != null) 'paidAt': paidAt!.toIso8601String(),
        if (replyTo != null) 'replyTo': replyTo,
      };

  static RequestEntry fromJson(Map<String, dynamic> j) => RequestEntry(
        id: j['id'] as String,
        at: DateTime.parse(j['at'] as String),
        by: EntryBy.values.asNameMap()[j['by']] ?? EntryBy.client,
        text: j['text'] as String? ?? '',
        files: Attachment.listFromJson(j['files']),
        status: RequestStatus.values.asNameMap()[j['status']],
        staff: j['staff'] as String? ?? '',
        amountCents: j['amount'] as int?,
        answer: OfferAnswer.values.asNameMap()[j['answer']],
        paidAt: j['paidAt'] == null ? null : DateTime.tryParse(j['paidAt'] as String),
        replyTo: j['replyTo'] as String?,
      );
}

/// "40 €" / "12,50 €"
String euroText(int cents) {
  final e = cents ~/ 100, c = cents % 100;
  return c == 0 ? '$e €' : '$e,${c.toString().padLeft(2, '0')} €';
}

/// Cents from what the office typed ("40", "12,5", "12.50"); null = wrong.
int? parseEuro(String v) {
  final s = v.trim().replaceAll('€', '').replaceAll(' ', '').replaceAll(',', '.');
  if (!RegExp(r'^\d{1,5}(\.\d{1,2})?$').hasMatch(s)) return null;
  final cents = (double.parse(s) * 100).round();
  return cents >= 100 && cents <= 1000000 ? cents : null;
}

/// A letter or case the client sends to the Hulul office.
class ServiceRequest {
  const ServiceRequest({
    required this.id,
    required this.kind,
    required this.title,
    required this.details,
    required this.urgent,
    required this.createdAt,
    this.deadline,
    this.status = RequestStatus.received,
    this.attachments = const [],
    this.agency = Agency.other,
    this.entries = const [],
    this.clientName = '',
    this.clientCity = '',
    this.clientPhone = '',
    this.clientId,
    this.rating,
    this.clientSeenAt,
    this.officeSeenAt,
    this.deletedAt,
  });

  final String id;
  final RequestKind kind;
  final String title;
  final String details;
  final bool urgent;
  final DateTime createdAt;
  final DateTime? deadline;
  final RequestStatus status;

  /// Photos / PDFs of the letter.
  final List<Attachment> attachments;

  final Agency agency;

  /// Thread after sending: client, office, status lines and staff notes.
  final List<RequestEntry> entries;

  /// Who sent it (server, office board only; never stored on the device).
  final String clientName;
  final String clientCity;
  final String clientPhone;

  /// Office view: whose request (the client's file, 2026-12-01).
  final String? clientId;

  /// One-tap rating after done: 1 = 👍, -1 = 👎 (owner 2026-11-24).
  final int? rating;

  /// Round 18: when the client / the office last opened this request
  /// (read ticks, "رسالة جديدة"). Server 0038; null before it.
  final DateTime? clientSeenAt;
  final DateTime? officeSeenAt;

  /// Round 18: the client deleted it (soft); the office still sees it.
  final DateTime? deletedAt;
  bool get deleted => deletedAt != null;

  /// What the client may see (staff notes removed).
  List<RequestEntry> get clientEntries => [for (final e in entries) if (e.visibleToClient) e];

  /// The client's answer to [offer] (first answer after it), or null.
  RequestEntry? answerTo(RequestEntry offer) {
    var after = false;
    for (final e in entries) {
      if (e.id == offer.id) {
        after = true;
      } else if (after && e.by == EntryBy.offer) {
        return null; // a newer offer replaced it
      } else if (after && e.by == EntryBy.answer) {
        return e;
      }
    }
    return null;
  }

  /// The office wrote last (client has something new to read).
  bool get officeAnsweredLast {
    final talk = [for (final e in clientEntries) if (e.by != EntryBy.status) e];
    return talk.isNotEmpty && talk.last.by == EntryBy.office;
  }

  ServiceRequest copyWith(
          {RequestStatus? status,
          List<RequestEntry>? entries,
          Agency? agency,
          int? rating,
          DateTime? clientSeenAt,
          DateTime? officeSeenAt,
          DateTime? deletedAt}) =>
      ServiceRequest(
        id: id,
        kind: kind,
        title: title,
        details: details,
        urgent: urgent,
        createdAt: createdAt,
        deadline: deadline,
        status: status ?? this.status,
        attachments: attachments,
        agency: agency ?? this.agency,
        entries: entries ?? this.entries,
        clientName: clientName,
        clientCity: clientCity,
        clientPhone: clientPhone,
        clientId: clientId,
        rating: rating ?? this.rating,
        clientSeenAt: clientSeenAt ?? this.clientSeenAt,
        officeSeenAt: officeSeenAt ?? this.officeSeenAt,
        deletedAt: deletedAt ?? this.deletedAt,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'kind': kind.name,
        'title': title,
        'details': details,
        'urgent': urgent,
        'createdAt': createdAt.toIso8601String(),
        'deadline': deadline?.toIso8601String(),
        'status': status.name,
        'attachments': [for (final a in attachments) a.toJson()],
        'agency': agency.name,
        'entries': [for (final e in entries) e.toJson()],
        if (rating != null) 'rating': rating,
        if (clientSeenAt != null) 'clientSeenAt': clientSeenAt!.toIso8601String(),
        if (officeSeenAt != null) 'officeSeenAt': officeSeenAt!.toIso8601String(),
        if (deletedAt != null) 'deletedAt': deletedAt!.toIso8601String(),
      };

  static ServiceRequest fromJson(Map<String, dynamic> j) => ServiceRequest(
        id: j['id'] as String,
        kind: RequestKind.values.asNameMap()[j['kind']] ?? RequestKind.other,
        title: j['title'] as String,
        details: j['details'] as String? ?? '',
        urgent: j['urgent'] as bool? ?? false,
        createdAt: DateTime.parse(j['createdAt'] as String),
        deadline: j['deadline'] == null ? null : DateTime.parse(j['deadline'] as String),
        status: RequestStatus.values.asNameMap()[j['status']] ?? RequestStatus.received,
        attachments: Attachment.listFromJson(j['attachments']),
        agency: Agency.values.asNameMap()[j['agency']] ?? Agency.other,
        entries: [
          for (final e in (j['entries'] as List? ?? const []))
            RequestEntry.fromJson(e as Map<String, dynamic>)
        ],
        rating: j['rating'] as int?,
        clientSeenAt: _date(j['clientSeenAt']),
        officeSeenAt: _date(j['officeSeenAt']),
        deletedAt: _date(j['deletedAt']),
      );
}

DateTime? _date(Object? v) => v is String ? DateTime.tryParse(v) : null;
