import 'dart:convert';
import 'dart:math';

import 'package:hulul/core/app_flavor.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/server_config.dart';
import '../../auth/auth_repository.dart';
import '../../documents/data/attachment.dart';
import '../../documents/data/attachments_repository.dart';
import '../../settings/locale_controller.dart';
import '../domain/request_rules.dart';
import 'service_request.dart';
import 'supabase_requests_repository.dart';

/// Where requests are stored. Today: on the device (temporary, owner
/// 2026-11-23). Later a server implementation replaces this class; the
/// screens and the controller stay the same.
abstract interface class RequestsRepository {
  Future<List<ServiceRequest>> list();
  Future<ServiceRequest> create({
    required RequestKind kind,
    required String title,
    required String details,
    required bool urgent,
    DateTime? deadline,
    List<Attachment> attachments = const [],
    Agency agency = Agency.other,
  });

  /// Adds a line to the thread; a status line also moves the tracker.
  Future<ServiceRequest> addEntry(String requestId, RequestEntry entry);

  /// 👍 = 1 / 👎 = -1, only when done (server 0020 rate_request).
  Future<void> rate(String requestId, int value);

  /// Round 18: this side opened the request (read ticks, "رسالة جديدة").
  Future<void> markSeen(String requestId, {required bool office});

  /// Round 18: the client deletes his request (soft; rules in
  /// [canClientDelete], server 0038 client_delete_request).
  Future<void> delete(String requestId);
}

/// Deleting was refused (paid, or the office already started), or the
/// server does not know the function yet ([notReady]).
class RequestDeleteException implements Exception {
  const RequestDeleteException({this.notReady = false});
  final bool notReady;
}

class LocalRequestsRepository implements RequestsRepository {
  LocalRequestsRepository(this._prefs, {DateTime Function()? clock})
      : _clock = clock ?? DateTime.now;

  static const _key = 'requests_v1';
  final SharedPreferences _prefs;
  final DateTime Function() _clock;

  List<ServiceRequest> _read() {
    final raw = _prefs.getString(_key);
    if (raw == null) return [];
    return (jsonDecode(raw) as List)
        .map((e) => ServiceRequest.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> _write(List<ServiceRequest> all) =>
      _prefs.setString(_key, jsonEncode(all.map((e) => e.toJson()).toList()));

  @override
  Future<List<ServiceRequest>> list() async => sortRequests(_read());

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
    final now = _clock();
    final r = ServiceRequest(
      id: '${now.microsecondsSinceEpoch}-${Random().nextInt(1 << 20)}',
      kind: kind,
      title: title.trim(),
      details: details.trim(),
      urgent: urgent,
      createdAt: now,
      deadline: deadline,
      attachments: attachments,
      agency: agency,
    );
    await _write(_read()..add(r));
    return r;
  }

  @override
  Future<ServiceRequest> addEntry(String requestId, RequestEntry entry) async {
    final all = _read();
    final i = all.indexWhere((r) => r.id == requestId);
    if (i < 0) throw StateError('no request $requestId');
    final r = all[i];
    all[i] = r.copyWith(
      entries: [...r.entries, entry],
      status: entry.by == EntryBy.status ? entry.status : null,
    );
    await _write(all);
    return all[i];
  }

  @override
  Future<void> markSeen(String requestId, {required bool office}) async {
    final all = _read();
    final i = all.indexWhere((r) => r.id == requestId);
    if (i < 0) return;
    final now = _clock();
    all[i] = office ? all[i].copyWith(officeSeenAt: now) : all[i].copyWith(clientSeenAt: now);
    await _write(all);
  }

  @override
  Future<void> delete(String requestId) async {
    final all = _read();
    final i = all.indexWhere((r) => r.id == requestId);
    if (i < 0) return;
    if (!canClientDelete(all[i])) throw const RequestDeleteException();
    all[i] = all[i].copyWith(deletedAt: _clock());
    await _write(all);
  }

  @override
  Future<void> rate(String requestId, int value) async {
    final all = _read();
    final i = all.indexWhere((r) => r.id == requestId);
    if (i < 0 || all[i].status != RequestStatus.done) return;
    all[i] = all[i].copyWith(rating: value);
    await _write(all);
  }
}

/// Signed in with a server: the account's requests on the server; a staff
/// member with the office view on sees EVERY client's requests (RLS).
/// Else on the device, as before.
final requestsRepositoryProvider = Provider<RequestsRepository>((ref) {
  if (!ref.watch(serverSignedInProvider)) {
    return LocalRequestsRepository(ref.watch(sharedPreferencesProvider));
  }
  final office = ref.watch(officeTestModeProvider) && ref.watch(isStaffProvider);
  return SupabaseRequestsRepository(everyone: office);
});

final requestsProvider =
    AsyncNotifierProvider<RequestsController, List<ServiceRequest>>(RequestsController.new);

class RequestsController extends AsyncNotifier<List<ServiceRequest>> {
  @override
  Future<List<ServiceRequest>> build() => ref.watch(requestsRepositoryProvider).list();

  Future<ServiceRequest> send({
    required RequestKind kind,
    required String title,
    required String details,
    required bool urgent,
    DateTime? deadline,
    List<PickedFile> files = const [],
    Agency agency = Agency.other,
  }) async {
    final repo = ref.read(requestsRepositoryProvider);
    // Files first: if the device is full, nothing half-saved remains.
    final store = ref.read(attachmentStoreProvider);
    final saved = [for (final f in files) await store.save(f)];
    final r = await repo.create(
        kind: kind,
        title: title,
        details: details,
        urgent: urgent,
        deadline: deadline,
        attachments: saved,
        agency: agency);
    state = AsyncData(await repo.list());
    return r;
  }

  Future<void> rate(String requestId, int value) async {
    final repo = ref.read(requestsRepositoryProvider);
    await repo.rate(requestId, value);
    state = AsyncData(await repo.list());
  }

  /// The client answers inside a request, or (test version only) the office
  /// answers / writes a staff note / moves the step.
  Future<void> addLine(
    String requestId, {
    required EntryBy by,
    String text = '',
    List<PickedFile> files = const [],
    RequestStatus? status,
    String staff = '',
    int? amountCents,
    OfferAnswer? answer,
    String? replyTo,
  }) async {
    final repo = ref.read(requestsRepositoryProvider);
    final store = ref.read(attachmentStoreProvider);
    final saved = [for (final f in files) await store.save(f)];
    final now = DateTime.now();
    await repo.addEntry(
        requestId,
        RequestEntry(
          id: '${now.microsecondsSinceEpoch}-${Random().nextInt(1 << 20)}',
          at: now,
          by: by,
          text: text.trim(),
          files: saved,
          status: status,
          staff: staff,
          amountCents: amountCents,
          answer: answer,
          replyTo: replyTo,
        ));
    state = AsyncData(await repo.list());
  }

  /// Round 18: this side opened the request.
  Future<void> markSeen(String requestId, {required bool office}) async {
    final repo = ref.read(requestsRepositoryProvider);
    await repo.markSeen(requestId, office: office);
    await ref.read(requestSeenProvider.notifier).seen(requestId);
    final list = state.value;
    if (list == null) return;
    final now = DateTime.now();
    state = AsyncData([
      for (final r in list)
        r.id != requestId ? r : (office ? r.copyWith(officeSeenAt: now) : r.copyWith(clientSeenAt: now))
    ]);
  }

  /// Round 18 (owner): the client deletes a request (soft).
  Future<void> delete(String requestId) async {
    final repo = ref.read(requestsRepositoryProvider);
    await repo.delete(requestId);
    state = AsyncData(await repo.list());
  }
}

/// Round 18: when THIS phone last opened each request. Works before server
/// 0038 too, so "رسالة جديدة" never waits for the migration.
final requestSeenProvider = NotifierProvider<RequestSeen, Map<String, DateTime>>(RequestSeen.new);

class RequestSeen extends Notifier<Map<String, DateTime>> {
  static const key = 'request_seen_v1';

  @override
  Map<String, DateTime> build() {
    final raw = ref.watch(sharedPreferencesProvider).getString(key);
    if (raw == null) return const {};
    try {
      return {
        for (final e in (jsonDecode(raw) as Map<String, dynamic>).entries)
          e.key: ?DateTime.tryParse(e.value as String)
      };
    } catch (_) {
      return const {};
    }
  }

  Future<void> seen(String id) async {
    final next = {...state, id: DateTime.now()};
    state = next;
    await ref.read(sharedPreferencesProvider).setString(
        key, jsonEncode({for (final e in next.entries) e.key: e.value.toIso8601String()}));
  }
}

/// Office view (owner 2026-11-25: "I want to really enter as the admin").
/// On the server only staff/admin accounts can have it; it is remembered on
/// the phone and an admin account opens in it by default. A client account
/// on the same phone never gets it, whatever was saved. Without a server
/// (local test build) anyone may switch, off at start.
final officeTestModeProvider = NotifierProvider<OfficeTestMode, bool>(OfficeTestMode.new);

class OfficeTestMode extends Notifier<bool> {
  static const _key = 'office_mode_v1';

  @override
  bool build() {
    if (!serverConfigured) return false;
    if (!ref.watch(isStaffProvider)) return false;
    // The admin app is always the office (no "see as client" switch there).
    if (isAdminApp) return true;
    return ref.watch(sharedPreferencesProvider).getBool(_key) ?? true;
  }

  void set(bool on) {
    state = on;
    if (serverConfigured) ref.read(sharedPreferencesProvider).setBool(_key, on);
  }

  void toggle() => set(!state);
}
