import 'dart:convert';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../auth/auth_repository.dart';
import '../../documents/data/attachment.dart';
import '../../documents/data/attachments_repository.dart';
import '../../requests/data/requests_repository.dart' show officeTestModeProvider;
import '../../settings/locale_controller.dart';
import '../../subscription/data/subscription_state.dart';
import '../domain/arrange_rules.dart';
import 'appointment_request.dart';
import 'supabase_arrange_repository.dart';

/// Appointment-arranging requests. Today on the device (temporary, owner
/// 2026-11-23); later a server implementation replaces this class and the
/// office staff work the requests there.
abstract interface class ArrangeRepository {
  Future<List<AppointmentRequest>> list();
  Future<AppointmentRequest> create(ArrangeDraft draft,
      {Attachment? referralFile, bool subscriber = false});

  /// Referral sent later: store it and start searching.
  Future<void> attachReferral(String id, Attachment file);
}

class LocalArrangeRepository implements ArrangeRepository {
  LocalArrangeRepository(this._prefs, {DateTime Function()? clock})
      : _clock = clock ?? DateTime.now;

  static const _key = 'arrange_v1';
  final SharedPreferences _prefs;
  final DateTime Function() _clock;

  List<AppointmentRequest> _read() {
    final raw = _prefs.getString(_key);
    if (raw == null) return [];
    return (jsonDecode(raw) as List)
        .map((e) => AppointmentRequest.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// Newest first.
  @override
  Future<List<AppointmentRequest>> list() async =>
      _read()..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  @override
  Future<AppointmentRequest> create(ArrangeDraft draft,
      {Attachment? referralFile, bool subscriber = false}) async {
    final now = _clock();
    final r = requestFromDraft(draft,
        id: '${now.microsecondsSinceEpoch}-${Random().nextInt(1 << 20)}',
        now: now,
        referralFile: referralFile,
        subscriber: subscriber);
    await _write(_read()..add(r));
    return r;
  }

  @override
  Future<void> attachReferral(String id, Attachment file) async {
    await _write([
      for (final a in _read())
        a.id == id
            ? AppointmentRequest.fromJson({
                ...a.toJson(),
                'referral': Referral.have.name,
                'referralFile': file.toJson(),
                if (a.status == ArrangeStatus.waitingForDocuments)
                  'status': ArrangeStatus.searching.name,
              })
            : a,
    ]);
  }

  Future<void> _write(List<AppointmentRequest> all) =>
      _prefs.setString(_key, jsonEncode(all.map((e) => e.toJson()).toList()));
}

/// Signed in with a server: the account's requests (staff with the office
/// view on: everyone's). Else on the device, as before.
final arrangeRepositoryProvider = Provider<ArrangeRepository>((ref) {
  if (!ref.watch(serverSignedInProvider)) {
    return LocalArrangeRepository(ref.watch(sharedPreferencesProvider));
  }
  return SupabaseArrangeRepository(
      everyone: ref.watch(officeTestModeProvider) && ref.watch(isStaffProvider));
});

final arrangeProvider =
    AsyncNotifierProvider<ArrangeController, List<AppointmentRequest>>(ArrangeController.new);

class ArrangeController extends AsyncNotifier<List<AppointmentRequest>> {
  @override
  Future<List<AppointmentRequest>> build() => ref.watch(arrangeRepositoryProvider).list();

  Future<AppointmentRequest> send(ArrangeDraft draft) async {
    final repo = ref.read(arrangeRepositoryProvider);
    final f = draft.referralFile;
    final saved = f == null ? null : await ref.read(attachmentStoreProvider).save(f);
    final r = await repo.create(draft,
        referralFile: saved, subscriber: ref.read(isSubscriberProvider));
    state = AsyncData(await repo.list());
    return r;
  }

  Future<void> uploadReferral(String id, PickedFile file) async {
    final saved = await ref.read(attachmentStoreProvider).save(file);
    final repo = ref.read(arrangeRepositoryProvider);
    await repo.attachReferral(id, saved);
    state = AsyncData(await repo.list());
  }
}
