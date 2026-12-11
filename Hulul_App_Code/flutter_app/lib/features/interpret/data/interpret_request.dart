import '../../auth/auth_repository.dart';
import '../../providers/data/provider_application.dart' show approvedProvidersProvider;
import 'supabase_interpret.dart';
import 'dart:convert';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../documents/data/attachment.dart';
import '../../documents/data/attachments_repository.dart';
import '../../settings/locale_controller.dart';

// "اطلب مترجم" (owner 2026-11-22/23): appointment, phone or document.
// Translators and translation offices are partners in the app: they get the
// request in their own inbox, send a price and date, receive the papers and
// deliver the translation in the same thread. NO money ever goes through
// Hulul (owner 2026-11-23): the price is the translator's, the client pays
// him directly, he writes the invoice. Hulul only connects and checks.

/// Languages offered for now (owner 2026-11-23: German with Arabic or
/// Kurdish only; more later when there are translators for them).
const interpretLanguages = ['ar', 'ku'];

/// Papers are deleted this long after the request is finished (privacy).
const interpretKeepDays = 30;

enum InterpretKind { appointment, phone, document }

/// searching -> offered (translator + price/date) -> confirmed (client OK)
/// -> delivered (documents: translation uploaded). Or notFound / cancelled.
enum InterpretStatus { searching, offered, confirmed, delivered, notFound, cancelled }

/// Who wrote a line in the request thread.
enum InterpretBy { client, translator, office }

class InterpretMessage {
  const InterpretMessage({
    required this.at,
    required this.by,
    this.text = '',
    this.files = const [],
  });

  final DateTime at;
  final InterpretBy by;
  final String text;
  final List<Attachment> files;

  Map<String, dynamic> toJson() => {
        'at': at.toIso8601String(),
        'by': by.name,
        'text': text,
        'files': [for (final f in files) f.toJson()],
      };

  static InterpretMessage fromJson(Map<String, dynamic> j) => InterpretMessage(
        at: DateTime.parse(j['at'] as String),
        by: InterpretBy.values.asNameMap()[j['by']] ?? InterpretBy.client,
        text: j['text'] as String? ?? '',
        files: Attachment.listFromJson(j['files']),
      );
}

class InterpretRequest {
  const InterpretRequest({
    required this.id,
    required this.kind,
    required this.language,
    required this.createdAt,
    this.when,
    this.minutes = 60,
    this.place = '',
    this.plz = '',
    this.medical = false,
    this.certified = false,
    this.pages = 0,
    this.note = '',
    this.files = const [],
    this.wantedTranslator = '',
    this.shareConsentAt,
    this.status = InterpretStatus.searching,
    this.offerName = '',
    this.offerPhone = '',
    this.offerNote = '',
    this.price = '',
    this.dueDate,
    this.thread = const [],
    this.finishedAt,
    this.wantedProviderId = '',
    this.mine = true,
    this.userId,
  });

  /// Server: whose request (for the client file).
  final String? userId;

  final String id;
  final InterpretKind kind;

  /// Language next to German (ar, ku).
  final String language;
  final DateTime createdAt;

  /// Appointment / phone call time; null for documents.
  final DateTime? when;
  final int minutes;
  final String place;
  final String plz;
  final bool medical;

  /// Document: sworn/certified translation (beglaubigt) needed.
  final bool certified;

  /// Document: number of pages (helps the translator to price).
  final int pages;
  final String note;

  /// Document pages from the client.
  final List<Attachment> files;

  /// The client asked for this translator (directory); '' = Hulul chooses.
  final String wantedTranslator;

  /// Client agreed that the checked translator may see the papers.
  final DateTime? shareConsentAt;
  final InterpretStatus status;

  /// The translator who took it.
  final String offerName;
  final String offerPhone;
  final String offerNote;

  /// The translator's own price text ("45 € für 2 Seiten"), shown as given.
  final String price;
  final DateTime? dueDate;
  final List<InterpretMessage> thread;

  /// When it was delivered / cancelled / not found (for the 30-day delete).
  final DateTime? finishedAt;

  /// Server: id of the partner the client asked for ('' = Hulul chooses).
  final String wantedProviderId;

  /// Server: the signed-in person's own request (not one they see as a
  /// partner or as staff). Always true on the device.
  final bool mine;

  bool get isDocument => kind == InterpretKind.document;
  bool get open =>
      status == InterpretStatus.searching ||
      status == InterpretStatus.offered ||
      status == InterpretStatus.confirmed;

  /// Translation files the translator delivered.
  List<Attachment> get deliveredFiles => [
        for (final m in thread)
          if (m.by == InterpretBy.translator) ...m.files
      ];

  /// Within 48 hours = urgent (the office calls first).
  bool urgentAt(DateTime now) =>
      when != null && when!.difference(now) <= const Duration(hours: 48);

  InterpretRequest copyWith({
    InterpretStatus? status,
    String? offerName,
    String? offerPhone,
    String? offerNote,
    String? price,
    DateTime? dueDate,
    List<InterpretMessage>? thread,
    List<Attachment>? files,
    DateTime? finishedAt,
  }) =>
      InterpretRequest(
        userId: userId,
        id: id,
        kind: kind,
        language: language,
        createdAt: createdAt,
        when: when,
        minutes: minutes,
        place: place,
        plz: plz,
        medical: medical,
        certified: certified,
        pages: pages,
        note: note,
        files: files ?? this.files,
        wantedTranslator: wantedTranslator,
        shareConsentAt: shareConsentAt,
        status: status ?? this.status,
        offerName: offerName ?? this.offerName,
        offerPhone: offerPhone ?? this.offerPhone,
        offerNote: offerNote ?? this.offerNote,
        price: price ?? this.price,
        dueDate: dueDate ?? this.dueDate,
        thread: thread ?? this.thread,
        finishedAt: finishedAt ?? this.finishedAt,
        wantedProviderId: wantedProviderId,
        mine: mine,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'kind': kind.name,
        'language': language,
        'createdAt': createdAt.toIso8601String(),
        'when': when?.toIso8601String(),
        'minutes': minutes,
        'place': place,
        'plz': plz,
        'medical': medical,
        'certified': certified,
        'pages': pages,
        'note': note,
        'files': [for (final f in files) f.toJson()],
        'wantedTranslator': wantedTranslator,
        'shareConsentAt': shareConsentAt?.toIso8601String(),
        'status': status.name,
        'offerName': offerName,
        'offerPhone': offerPhone,
        'offerNote': offerNote,
        'price': price,
        'dueDate': dueDate?.toIso8601String(),
        'thread': [for (final m in thread) m.toJson()],
        'finishedAt': finishedAt?.toIso8601String(),
      };

  static DateTime? _d(Object? v) => v == null ? null : DateTime.parse(v as String);

  static InterpretRequest fromJson(Map<String, dynamic> j) => InterpretRequest(
        id: j['id'] as String,
        kind: InterpretKind.values.asNameMap()[j['kind']] ?? InterpretKind.appointment,
        language: j['language'] as String? ?? 'ar',
        createdAt: DateTime.parse(j['createdAt'] as String),
        when: _d(j['when']),
        minutes: j['minutes'] as int? ?? 60,
        place: j['place'] as String? ?? '',
        plz: j['plz'] as String? ?? '',
        medical: j['medical'] as bool? ?? false,
        certified: j['certified'] as bool? ?? false,
        pages: j['pages'] as int? ?? 0,
        note: j['note'] as String? ?? '',
        files: Attachment.listFromJson(j['files']),
        wantedTranslator: j['wantedTranslator'] as String? ?? '',
        shareConsentAt: _d(j['shareConsentAt']),
        status: InterpretStatus.values.asNameMap()[j['status']] ?? InterpretStatus.searching,
        offerName: j['offerName'] as String? ?? '',
        offerPhone: j['offerPhone'] as String? ?? '',
        offerNote: j['offerNote'] as String? ?? '',
        price: j['price'] as String? ?? '',
        dueDate: _d(j['dueDate']),
        thread: [
          for (final m in (j['thread'] as List? ?? const []))
            InterpretMessage.fromJson(m as Map<String, dynamic>)
        ],
        finishedAt: _d(j['finishedAt']),
      );
}

enum InterpretProblem { when, past, place, plz, files, consent }

/// Missing before sending. Appointment: time in the future, place, PLZ.
/// Phone: time in the future. Document: at least one page + consent that the
/// checked translator may see it.
List<InterpretProblem> interpretProblems({
  required InterpretKind kind,
  required DateTime? when,
  required String place,
  required String plz,
  required int files,
  required DateTime now,
  bool shareConsent = true,
}) =>
    [
      if (kind != InterpretKind.document && when == null) InterpretProblem.when,
      if (kind != InterpretKind.document && when != null && !when.isAfter(now))
        InterpretProblem.past,
      if (kind == InterpretKind.appointment && place.trim().isEmpty) InterpretProblem.place,
      if (kind == InterpretKind.appointment && !RegExp(r'^\d{5}$').hasMatch(plz.trim()))
        InterpretProblem.plz,
      if (kind == InterpretKind.document && files == 0) InterpretProblem.files,
      if (kind == InterpretKind.document && !shareConsent) InterpretProblem.consent,
    ];

/// A translator's inbox: open requests in his languages that nobody took
/// yet (and not wanted from someone else), plus everything he took.
/// No sorting by level or sworn status (owner 2026-11-23: "everyone free
/// to choose, not much checking"): every approved translator sees every open
/// request in his languages; the request shows what it needs.
List<InterpretRequest> translatorInbox(List<InterpretRequest> all,
    {required String me, required List<String> languages}) {
  bool mine(InterpretRequest r) => r.offerName == me;
  bool forMe(InterpretRequest r) =>
      r.status == InterpretStatus.searching &&
      languages.contains(r.language) &&
      (r.wantedTranslator.isEmpty || r.wantedTranslator == me);
  return [for (final r in all) if (mine(r) || forMe(r)) r];
}

/// Papers the translator may see: only after the client agreed, and only
/// when the request is open for him or his own.
bool translatorMaySeeFiles(InterpretRequest r, String me) =>
    r.shareConsentAt != null &&
    (r.offerName == me ||
        (r.status == InterpretStatus.searching &&
            (r.wantedTranslator.isEmpty || r.wantedTranslator == me)));

/// Finished more than [interpretKeepDays] ago: papers are deleted.
bool filesExpired(InterpretRequest r, DateTime now) =>
    r.finishedAt != null &&
    now.difference(r.finishedAt!) > const Duration(days: interpretKeepDays);

class InterpretRepository {
  InterpretRepository(this._prefs);

  static const _key = 'interpret_v1';
  final SharedPreferences _prefs;

  List<InterpretRequest> list() {
    final raw = _prefs.getString(_key);
    final all = raw == null
        ? <InterpretRequest>[]
        : [
            for (final e in jsonDecode(raw) as List)
              InterpretRequest.fromJson(e as Map<String, dynamic>)
          ];
    return all..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  Future<void> write(List<InterpretRequest> all) =>
      _prefs.setString(_key, jsonEncode([for (final r in all) r.toJson()]));
}

final interpretProvider =
    NotifierProvider<InterpretController, List<InterpretRequest>>(InterpretController.new);

class InterpretController extends Notifier<List<InterpretRequest>> {
  InterpretRepository get _repo => InterpretRepository(ref.read(sharedPreferencesProvider));

  bool get _server => ref.read(serverSignedInProvider);

  /// Server: reload everything this person may see (own, as partner, staff).
  Future<void> reload() async {
    try {
      final names = {
        for (final p in ref.read(approvedProvidersProvider)) if (p.id.isNotEmpty) p.id: p.name
      };
      state = await loadInterpret(names);
    } catch (_) {}
  }

  @override
  List<InterpretRequest> build() {
    if (ref.watch(serverSignedInProvider)) {
      ref.watch(approvedProvidersProvider); // names of wanted translators
      Future.microtask(reload);
      return const [];
    }
    final list = InterpretRepository(ref.watch(sharedPreferencesProvider)).list();
    // Old papers go: done more than 30 days ago.
    if (list.any((r) => filesExpired(r, DateTime.now()) && _hasFiles(r))) {
      Future.microtask(purgeOldFiles);
    }
    return list;
  }

  static bool _hasFiles(InterpretRequest r) =>
      r.files.isNotEmpty || r.thread.any((m) => m.files.isNotEmpty);

  Future<void> purgeOldFiles([DateTime? now]) async {
    // Server: a scheduled job deletes old papers (purge_interpret_files).
    if (_server) return;
    final t = now ?? DateTime.now();
    final store = ref.read(attachmentStoreProvider);
    final next = <InterpretRequest>[];
    for (final r in state) {
      if (filesExpired(r, t) && _hasFiles(r)) {
        for (final f in [...r.files, for (final m in r.thread) ...m.files]) {
          await store.delete(f.id);
        }
        next.add(r.copyWith(files: const [], thread: [
          for (final m in r.thread) InterpretMessage(at: m.at, by: m.by, text: m.text)
        ]));
      } else {
        next.add(r);
      }
    }
    await _save(next);
  }

  Future<InterpretRequest> send({
    required InterpretKind kind,
    required String language,
    DateTime? when,
    int minutes = 60,
    String place = '',
    String plz = '',
    bool medical = false,
    bool certified = false,
    int pages = 0,
    String note = '',
    List<PickedFile> files = const [],
    String wantedTranslator = '',
    bool shareConsent = false,
  }) async {
    final now = DateTime.now();
    final problems = interpretProblems(
        kind: kind,
        when: when,
        place: place,
        plz: plz,
        files: files.length,
        now: now,
        shareConsent: shareConsent);
    if (problems.isNotEmpty) throw ArgumentError('$problems');
    if (!interpretLanguages.contains(language)) throw ArgumentError('language $language');
    final store = ref.read(attachmentStoreProvider);
    final doc = kind == InterpretKind.document;
    final saved = doc ? [for (final f in files) await store.save(f)] : const <Attachment>[];
    final r = InterpretRequest(
      id: '${now.microsecondsSinceEpoch}-${Random().nextInt(1 << 20)}',
      kind: kind,
      language: language,
      createdAt: now,
      when: doc ? null : when,
      minutes: doc ? 0 : minutes,
      place: kind == InterpretKind.appointment ? place.trim() : '',
      plz: kind == InterpretKind.appointment ? plz.trim() : '',
      medical: !doc && medical,
      certified: doc && certified,
      pages: doc ? (pages > 0 ? pages : saved.length) : 0,
      note: note.trim(),
      files: saved,
      wantedTranslator: wantedTranslator.trim(),
      wantedProviderId: wantedTranslator.trim().isEmpty
          ? ''
          : ref
                  .read(approvedProvidersProvider)
                  .where((p) => p.name == wantedTranslator.trim())
                  .firstOrNull
                  ?.id ??
              '',
      shareConsentAt: doc && shareConsent ? now : null,
    );
    if (_server) {
      await insertInterpret(r);
      await reload();
      return r;
    }
    await _save([r, ...state]);
    return r;
  }

  Future<void> _save(List<InterpretRequest> all) async {
    await _repo.write(all);
    state = _repo.list();
  }

  Future<void> _update(String id, InterpretRequest Function(InterpretRequest) f) =>
      _save([for (final r in state) r.id == id ? f(r) : r]);

  /// Translator (or office for him) takes it: name, phone, price, date.
  /// [asPartner] on the server: the partner takes it himself (his name and
  /// phone come from his approved file).
  Future<void> offer(String id,
      {required String name,
      required String phone,
      String note = '',
      String price = '',
      DateTime? dueDate,
      bool asPartner = false}) async {
    if (_server) {
      asPartner
          ? await partnerTake(id, price: price, due: dueDate, note: note)
          : await officeOffer(id, name: name, phone: phone, note: note, price: price, due: dueDate);
      return reload();
    }
    return _update(id, (r) {
        if (r.status != InterpretStatus.searching) return r;
        return r.copyWith(
            status: InterpretStatus.offered,
            offerName: name.trim(),
            offerPhone: phone.trim(),
            offerNote: note.trim(),
            price: price.trim(),
            dueDate: dueDate);
      });
  }

  Future<void> notFound(String id) async {
    if (_server) {
      await officeNotFound(id);
      return reload();
    }
    return _update(
        id, (r) => r.copyWith(status: InterpretStatus.notFound, finishedAt: DateTime.now()));
  }

  /// Client accepts the translator and his price.
  Future<void> confirm(String id) async {
    if (_server) {
      await clientStep(id, 'confirmed');
      return reload();
    }
    return _update(id,
        (r) => r.status == InterpretStatus.offered ? r.copyWith(status: InterpretStatus.confirmed) : r);
  }

  Future<void> cancel(String id) async {
    if (_server) {
      await clientStep(id, 'cancelled');
      return reload();
    }
    return _update(
        id,
        (r) => r.open
            ? r.copyWith(status: InterpretStatus.cancelled, finishedAt: DateTime.now())
            : r);
  }

  /// A line in the thread; translator files on an accepted document request
  /// = the delivered translation.
  Future<void> addMessage(String id,
      {required InterpretBy by, String text = '', List<PickedFile> files = const []}) async {
    final store = ref.read(attachmentStoreProvider);
    final saved = [for (final f in files) await store.save(f)];
    if (_server) {
      await addInterpretMessage(id, by: by, text: text, files: saved);
      return reload();
    }
    final now = DateTime.now();
    await _update(id, (r) {
      final delivers = by == InterpretBy.translator &&
          saved.isNotEmpty &&
          r.isDocument &&
          r.status == InterpretStatus.confirmed;
      return r.copyWith(
        thread: [...r.thread, InterpretMessage(at: now, by: by, text: text.trim(), files: saved)],
        status: delivers ? InterpretStatus.delivered : null,
        finishedAt: delivers ? now : null,
      );
    });
  }
}
