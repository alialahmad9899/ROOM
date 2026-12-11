import '../../auth/auth_repository.dart';
import 'supabase_providers.dart';
import 'dart:convert';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../documents/data/attachment.dart';
import '../../documents/data/attachments_repository.dart';
import '../../settings/locale_controller.dart';

/// Who may sign up by himself (owner 2026-11-23, question "how does someone
/// register as user / translator / specialist / admin?"):
/// - client: e-mail code, open at once;
/// - translator / specialist: this application, shown only after the office
///   checked the papers;
/// - staff / admin: never from the app, the admin sets the role.
enum ProviderKind { translator, doctor, lawyer, tax, therapist, other }

enum ApplicationStatus { pending, approved, rejected }

/// Founding partners: free for this many days after approval (owner
/// 2026-11-23: translators bring their clients, so the first months cost
/// nothing). After that a fee only by a separate written agreement – the
/// app never charges partners automatically.
const partnerFreeDays = 30;

/// Round 18 (owner 2026-12-08): the free period became ONE month. Partners
/// approved before this day keep the old 90 days.
const partnerOldFreeDays = 90;
final partnerNewTermsFrom = DateTime(2026, 12, 10);

/// The free months start at launch at the earliest, so partners who join
/// before 1.1.2027 do not lose them (owner: launch day = 1.1.2027).
final partnerFreeStart = DateTime(2027, 1, 1);

/// Short personal code a translator gives his clients ("ALI-4821").
String makePartnerCode(String name, [Random? rnd]) {
  final letters = name
      .toUpperCase()
      .replaceAll(RegExp(r'[^A-Z]'), '');
  final head = (letters.length >= 3 ? letters.substring(0, 3) : '${letters}HUL'.substring(0, 3));
  final n = (rnd ?? Random.secure()).nextInt(9000) + 1000;
  return '$head-$n';
}

/// Codes are typed by hand: ignore case, spaces and the dash.
String normalizeCode(String code) => code.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '');

/// German level of a translator (owner 2026-11-23: not only sworn
/// translators; people with B1/B2/C1 or a degree interpret every day).
/// The office checks the proof; the level is shown to clients.
/// [school] = school leaving certificate from a German school (Abitur,
/// Realschul- or Hauptschulabschluss): grew up here, German is excellent
/// (owner 2026-11-23).
enum GermanLevel { b1, b2, c1, c2, school, native, degree }


/// Languages a provider can tick (Arabic first: main audience).
const providerLanguages = ['ar', 'de', 'en', 'ku', 'fa', 'tr', 'fr', 'ru', 'uk'];

class ProviderApplication {
  const ProviderApplication({
    this.id = '',
    required this.kind,
    required this.name,
    required this.languages,
    required this.plz,
    required this.phone,
    required this.about,
    required this.createdAt,
    this.city = 'Leipzig',
    this.sworn = false,
    this.level,
    this.code = '',
    this.files = const [],
    this.status = ApplicationStatus.pending,
    this.notes = const [],
    this.decidedAt,
    this.address = '',
  });

  /// Server row id ('' on the device).
  final String id;
  final ProviderKind kind;
  final String name;
  final List<String> languages;
  final String plz;
  final String phone;
  final String about;
  final DateTime createdAt;

  /// City (any city; Leipzig first).
  final String city;

  /// Office address, optional (owner 2026-11-24: some translators have one).
  final String address;

  /// Sworn / authorised translator (beeidigt/ermächtigt): may certify.
  final bool sworn;

  /// German level (translators); null for other providers.
  final GermanLevel? level;

  /// Personal code for his clients.
  final String code;

  /// Free until (founding partner period); null while not approved.
  DateTime? get freeUntil =>
      status == ApplicationStatus.approved && decidedAt != null
          ? (decidedAt!.isAfter(partnerFreeStart) ? decidedAt! : partnerFreeStart)
              .add(Duration(
                  days: decidedAt!.isBefore(partnerNewTermsFrom) ? partnerOldFreeDays : partnerFreeDays))
          : null;

  /// Proof: certificate, licence, ID (only the office sees them).
  final List<Attachment> files;
  final ApplicationStatus status;

  /// Office notes: internal, never shown to the applicant.
  final List<String> notes;
  final DateTime? decidedAt;

  ProviderApplication copyWith(
          {ApplicationStatus? status, List<String>? notes, DateTime? decidedAt}) =>
      ProviderApplication(
        id: id,
        kind: kind,
        name: name,
        languages: languages,
        plz: plz,
        phone: phone,
        about: about,
        createdAt: createdAt,
        city: city,
        sworn: sworn,
        level: level,
        code: code,
        files: files,
        status: status ?? this.status,
        notes: notes ?? this.notes,
        decidedAt: decidedAt ?? this.decidedAt,
        address: address,
      );

  Map<String, dynamic> toJson() => {
        'kind': kind.name,
        'name': name,
        'languages': languages,
        'plz': plz,
        'phone': phone,
        'about': about,
        'createdAt': createdAt.toIso8601String(),
        'city': city,
        'address': address,
        'sworn': sworn,
        'level': level?.name,
        'code': code,
        'files': [for (final f in files) f.toJson()],
        'status': status.name,
        'notes': notes,
        'decidedAt': decidedAt?.toIso8601String(),
      };

  static ProviderApplication fromJson(Map<String, dynamic> j) => ProviderApplication(
        kind: ProviderKind.values.asNameMap()[j['kind']] ?? ProviderKind.other,
        name: j['name'] as String? ?? '',
        languages: [for (final l in (j['languages'] as List? ?? const [])) l as String],
        plz: j['plz'] as String? ?? '',
        phone: j['phone'] as String? ?? '',
        about: j['about'] as String? ?? '',
        createdAt: DateTime.parse(j['createdAt'] as String),
        city: j['city'] as String? ?? 'Leipzig',
        address: j['address'] as String? ?? '',
        sworn: j['sworn'] as bool? ?? false,
        level: GermanLevel.values.asNameMap()[j['level']],
        code: j['code'] as String? ?? '',
        files: Attachment.listFromJson(j['files']),
        status: ApplicationStatus.values.asNameMap()[j['status']] ?? ApplicationStatus.pending,
        notes: [for (final n in (j['notes'] as List? ?? const [])) n as String],
        decidedAt: j['decidedAt'] == null ? null : DateTime.parse(j['decidedAt'] as String),
      );
}

enum ApplicationProblem { name, city, plz, languages, proof }

/// What is still missing before sending. Translators need at least one
/// language besides German; everyone needs one proof file.
List<ApplicationProblem> applicationProblems({
  required ProviderKind kind,
  required String name,
  required String plz,
  required List<String> languages,
  required int files,
  String city = 'Leipzig',
  GermanLevel? level,
}) =>
    [
      if (name.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).length < 2)
        ApplicationProblem.name,
      if (city.trim().length < 2) ApplicationProblem.city,
      if (!RegExp(r'^\d{5}$').hasMatch(plz.trim())) ApplicationProblem.plz,
      if (languages.isEmpty ||
          (kind == ProviderKind.translator && languages.every((l) => l == 'de')))
        ApplicationProblem.languages,
      if (files == 0) ApplicationProblem.proof,
    ];

/// This phone's own application. Today on the device (test version);
/// later table provider_applications (migration 0002, staff-only notes).
class ProviderApplicationRepository {
  ProviderApplicationRepository(this._prefs);

  static const _key = 'provider_app_v1';
  final SharedPreferences _prefs;

  ProviderApplication? read() {
    final raw = _prefs.getString(_key);
    return raw == null
        ? null
        : ProviderApplication.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  }

  Future<void> write(ProviderApplication? a) async => a == null
      ? _prefs.remove(_key)
      : _prefs.setString(_key, jsonEncode(a.toJson()));
}

final providerApplicationProvider =
    NotifierProvider<ProviderApplicationController, ProviderApplication?>(
        ProviderApplicationController.new);

class ProviderApplicationController extends Notifier<ProviderApplication?> {
  ProviderApplicationRepository get _repo =>
      ProviderApplicationRepository(ref.read(sharedPreferencesProvider));

  bool get _server => ref.read(serverSignedInProvider);

  @override
  ProviderApplication? build() {
    if (ref.watch(serverSignedInProvider)) {
      // Own application from the server; shown as soon as it arrives.
      Future.microtask(reload);
      return null;
    }
    return ProviderApplicationRepository(ref.watch(sharedPreferencesProvider)).read();
  }

  Future<void> reload() async {
    try {
      state = await loadMyApplication();
    } catch (_) {}
  }

  Future<void> send({
    required ProviderKind kind,
    required String name,
    required List<String> languages,
    required String plz,
    required String phone,
    required String about,
    required List<PickedFile> files,
    String city = 'Leipzig',
    String address = '',
    bool sworn = false,
    GermanLevel? level,
  }) async {
    final problems = applicationProblems(
        kind: kind,
        name: name,
        plz: plz,
        languages: languages,
        files: files.length,
        city: city,
        level: level);
    if (problems.isNotEmpty) throw ArgumentError('$problems');
    final store = ref.read(attachmentStoreProvider);
    final saved = [for (final f in files) await store.save(f)];
    final a = ProviderApplication(
      kind: kind,
      name: name.trim(),
      languages: languages,
      plz: plz.trim(),
      phone: phone.trim(),
      about: about.trim(),
      createdAt: DateTime.now(),
      city: city.trim(),
      address: address.trim(),
      sworn: kind == ProviderKind.translator && sworn,
      level: kind == ProviderKind.translator ? level : null,
      code: makePartnerCode(name),
      files: saved,
    );
    if (_server) {
      await sendApplication(a);
      await reload();
      return;
    }
    await _repo.write(a);
    state = a;
  }

  /// Office (test view): approve or refuse, with an internal note.
  Future<void> decide(ApplicationStatus status, {String note = ''}) async {
    final a = state;
    if (a == null) return;
    if (_server) {
      await decideApplication(a.id, status, note: note);
      await reload();
      ref.invalidate(publicPartnersProvider);
      return;
    }
    final next = a.copyWith(
      status: status,
      decidedAt: DateTime.now(),
      notes: [...a.notes, if (note.trim().isNotEmpty) note.trim()],
    );
    await _repo.write(next);
    state = next;
  }

  /// Applicant withdraws (pending or refused): data and proof files deleted.
  Future<void> withdraw() async {
    final a = state;
    if (a == null) return;
    final store = ref.read(attachmentStoreProvider);
    if (_server) await withdrawApplication(a.id);
    for (final f in a.files) {
      await store.delete(f.id);
    }
    if (!_server) await _repo.write(null);
    state = null;
  }
}

/// Providers the office approved, for the directory. With a server: every
/// approved partner (public view, also before sign-in); on the device: this
/// phone's own approved application (test).
final approvedProvidersProvider = Provider<List<ProviderApplication>>((ref) {
  if (ref.watch(authRepositoryProvider) != null) {
    return ref.watch(publicPartnersProvider).value ?? const [];
  }
  final a = ref.watch(providerApplicationProvider);
  return a != null && a.status == ApplicationStatus.approved ? [a] : const [];
});

final publicPartnersProvider = FutureProvider<List<ProviderApplication>>((ref) async {
  if (ref.watch(authRepositoryProvider) == null) return const [];
  return loadPublicPartners();
});

/// This person as an approved partner (their own application), or null.
final myPartnerProvider = Provider<ProviderApplication?>((ref) {
  final a = ref.watch(providerApplicationProvider);
  return a != null && a.status == ApplicationStatus.approved ? a : null;
});

/// Office (staff on the server): applications waiting for a decision.
final officeApplicationsProvider = FutureProvider<List<ProviderApplication>>((ref) async {
  if (!ref.watch(serverSignedInProvider) || !ref.watch(isStaffProvider)) return const [];
  return loadPendingApplications();
});

/// Approved translator for a code the client typed (null = none).
ProviderApplication? partnerByCode(List<ProviderApplication> approved, String code) {
  final c = normalizeCode(code);
  if (c.isEmpty) return null;
  return approved.where((p) => normalizeCode(p.code) == c).firstOrNull;
}

/// wa.me link from a German or international number ("0176 …" -> 49176…).
Uri? whatsappUri(String phone) {
  var d = phone.replaceAll(RegExp(r'[^0-9+]'), '');
  if (d.startsWith('+')) {
    d = d.substring(1);
  } else if (d.startsWith('00')) {
    d = d.substring(2);
  } else if (d.startsWith('0')) {
    d = '49${d.substring(1)}';
  }
  return RegExp(r'^\d{8,15}$').hasMatch(d) ? Uri.https('wa.me', '/$d') : null;
}
