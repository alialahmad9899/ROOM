import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../../auth/auth_repository.dart';
import '../../settings/locale_controller.dart';
import '../domain/plan_rules.dart';

/// One subscription row (public.subscriptions, migration 0001).
class Subscription {
  const Subscription({
    required this.people,
    required this.billing,
    required this.status,
    this.paidUntil,
    this.startedAt,
    this.cancelRequestedAt,
    this.cancelEffective,
    this.cancelKind,
  });

  final int people;
  final Billing billing;

  /// unpaid / active / cancelled
  final String status;
  final DateTime? paidUntil;
  final DateTime? startedAt;

  /// §312k cancel button (migration 0041): when the client pressed it, the
  /// day the cancellation takes effect, and 'ordinary' / 'extraordinary'.
  final DateTime? cancelRequestedAt;
  final DateTime? cancelEffective;
  final String? cancelKind;

  bool get cancelled => cancelRequestedAt != null;

  /// Same rule as public.is_subscriber() on the server.
  bool activeOn(DateTime now) {
    if (status != 'active') return false;
    final u = paidUntil;
    if (u == null) return true;
    return !DateTime(u.year, u.month, u.day).isBefore(DateTime(now.year, now.month, now.day));
  }

  static Subscription fromRow(Map<String, dynamic> r) => Subscription(
        people: (r['people'] as num?)?.toInt() ?? 1,
        billing: r['billing'] == 'yearly' ? Billing.yearly : Billing.monthly,
        status: r['status'] as String? ?? 'unpaid',
        paidUntil: r['paid_until'] == null ? null : DateTime.tryParse(r['paid_until'] as String),
        startedAt: r['created_at'] == null ? null : DateTime.tryParse(r['created_at'] as String)?.toLocal(),
        cancelRequestedAt: r['cancel_requested_at'] == null
            ? null
            : DateTime.tryParse(r['cancel_requested_at'] as String)?.toLocal(),
        cancelEffective:
            r['cancel_effective'] == null ? null : DateTime.tryParse(r['cancel_effective'] as String),
        cancelKind: r['cancel_kind'] as String?,
      );
}

/// The signed-in client's own subscription row (null = none or no server).
final mySubscriptionProvider = FutureProvider<Subscription?>((ref) async {
  if (!ref.watch(serverSignedInProvider)) return null;
  final db = sb.Supabase.instance.client;
  final uid = db.auth.currentUser?.id;
  if (uid == null) return null;
  final row = await db.from('subscriptions').select().eq('user_id', uid).maybeSingle();
  return row == null ? null : Subscription.fromRow(row);
});

/// Is this client an active subscriber? With the server: from
/// public.subscriptions (same rule as is_subscriber()). Without a server:
/// a test switch on the plans page, so the owner can see both sides.
final isSubscriberProvider = NotifierProvider<SubscriberState, bool>(SubscriberState.new);

class SubscriberState extends Notifier<bool> {
  static const key = 'sub_test_v1';

  @override
  bool build() {
    if (ref.watch(serverSignedInProvider)) {
      return ref.watch(mySubscriptionProvider).value?.activeOn(DateTime.now()) ?? false;
    }
    return ref.watch(sharedPreferencesProvider).getBool(key) ?? false;
  }

  Future<void> setTest(bool on) async {
    await ref.read(sharedPreferencesProvider).setBool(key, on);
    state = on;
  }
}

/// How many people the client's plan covers (1 without a server row).
final subscriptionPeopleProvider =
    Provider<int>((ref) => ref.watch(mySubscriptionProvider).value?.people ?? 1);

/// Office: a client's subscription row (server only).
final clientSubscriptionProvider =
    FutureProvider.family<Subscription?, String>((ref, clientId) async {
  if (!ref.watch(serverSignedInProvider)) return null;
  final row = await sb.Supabase.instance.client
      .from('subscriptions')
      .select()
      .eq('user_id', clientId)
      .maybeSingle();
  return row == null ? null : Subscription.fromRow(row);
});

/// The date until which a plan started on [d] is paid: monthly = the first
/// [minMonths] months, yearly = 12 months.
DateTime paidUntilFor(Billing billing, DateTime d) =>
    DateTime(d.year, d.month + (billing == Billing.yearly ? 12 : minMonths), d.day);

String _isoDate(DateTime d) => '${d.year.toString().padLeft(4, '0')}-'
    '${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

/// Office (owner round 14): switch a client's subscription on after he
/// paid at the office or by transfer, or off. Policy staff_change (0001).
Future<void> officeSetSubscription({
  required String clientId,
  required bool active,
  int people = 1,
  Billing billing = Billing.monthly,
}) async {
  final db = sb.Supabase.instance.client;
  if (!active) {
    await db.from('subscriptions').update({'status': 'cancelled'}).eq('user_id', clientId);
    return;
  }
  await db.from('subscriptions').upsert({
    'user_id': clientId,
    'people': people,
    'billing': billing.name,
    'status': 'active',
    'paid_until': _isoDate(paidUntilFor(billing, DateTime.now())),
  });
}

/// Round 19 (admin dashboard, money): every subscription row (staff read
/// all, RLS 0001). Empty without a server.
final allSubscriptionsProvider = FutureProvider<List<Subscription>>((ref) async {
  if (!ref.watch(serverSignedInProvider)) return const [];
  final rows = await sb.Supabase.instance.client.from('subscriptions').select();
  return [for (final r in rows) Subscription.fromRow(r)];
});

/// §312k BGB cancel button (2026-12-11): what the client sees after
/// pressing "Jetzt kündigen" - the server's record of time and date.
class CancelReceipt {
  const CancelReceipt({required this.requestedAt, required this.effective, required this.kind});

  final DateTime requestedAt;
  final DateTime effective;

  /// 'ordinary' / 'extraordinary'
  final String kind;
}

class CancelException implements Exception {
  const CancelException(this.code);

  /// no_active_subscription / reason_required / failed ...
  final String code;
  @override
  String toString() => 'CancelException($code)';
}

/// The client's own cancellation (null = none). With the server it comes
/// from the subscription row; without a server it is kept on the phone.
final cancelReceiptProvider =
    NotifierProvider<CancelReceiptState, CancelReceipt?>(CancelReceiptState.new);

class CancelReceiptState extends Notifier<CancelReceipt?> {
  static const key = 'sub_cancel_v1';

  @override
  CancelReceipt? build() {
    if (ref.watch(serverSignedInProvider)) {
      final s = ref.watch(mySubscriptionProvider).value;
      final at = s?.cancelRequestedAt;
      if (s == null || at == null) return null;
      return CancelReceipt(
          requestedAt: at,
          effective: s.cancelEffective ?? at,
          kind: s.cancelKind ?? 'ordinary');
    }
    final raw = ref.watch(sharedPreferencesProvider).getString(key);
    if (raw == null) return null;
    final p = raw.split('|');
    if (p.length != 3) return null;
    final a = DateTime.tryParse(p[0]);
    final e = DateTime.tryParse(p[1]);
    return a == null || e == null ? null : CancelReceipt(requestedAt: a, effective: e, kind: p[2]);
  }

  /// Records the cancellation (server: public.client_cancel_subscription,
  /// migration 0041; no server: on the phone) and returns the receipt.
  Future<CancelReceipt> cancel({required String kind, String? reason}) async {
    final extra = kind == 'extraordinary';
    if (extra && (reason == null || reason.trim().isEmpty)) {
      throw const CancelException('reason_required');
    }
    if (ref.read(serverSignedInProvider)) {
      final Object? res;
      try {
        res = await sb.Supabase.instance.client
            .rpc('client_cancel_subscription', params: {'p_kind': kind, 'p_reason': reason});
      } catch (_) {
        throw const CancelException('failed');
      }
      final m = res is Map ? res : const {};
      if (m['ok'] != true) throw CancelException('${m['error'] ?? 'failed'}');
      final r = CancelReceipt(
        requestedAt: DateTime.parse('${m['cancel_requested_at']}').toLocal(),
        effective: DateTime.parse('${m['cancel_effective']}'),
        kind: '${m['cancel_kind']}',
      );
      ref.invalidate(mySubscriptionProvider);
      state = r;
      return r;
    }
    final now = DateTime.now();
    final r = CancelReceipt(
      requestedAt: now,
      effective: cancelEffectiveDate(billing: Billing.monthly, now: now, extraordinary: extra),
      kind: kind,
    );
    await ref
        .read(sharedPreferencesProvider)
        .setString(key, '${r.requestedAt.toIso8601String()}|${r.effective.toIso8601String()}|$kind');
    state = r;
    return r;
  }
}
