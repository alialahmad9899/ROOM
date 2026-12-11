import 'dart:async';

import 'package:flutter/widgets.dart' show AppLifecycleState, WidgetsBinding;
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../domain/call_rules.dart';

/// The server side of a call (0023_calls.sql). An interface so the call
/// screen can be tested without a server.
abstract class CallBackend {
  /// Ring with this phone's connection description. Office: [clientId] =
  /// the client. Client: [clientId] = themself (only during their call
  /// consultation; the server links the booking).
  Future<String> start(String clientId, String offer, {String? bookingId});

  /// The called side picks up with this phone's connection description.
  Future<void> answer(String callId, String answer);

  /// Client, after a call that took place: 1 good, -1 not good.
  Future<void> rate(String callId, int rating);

  /// Either side; harmless when the call is already over.
  Future<void> end(String callId, String how);

  Future<CallInfo?> load(String callId);

  /// Every change of this call (status, answer). Cancel to stop.
  StreamSubscription<CallInfo> watch(String callId, void Function(CallInfo) onChange);
}

class SupabaseCallBackend implements CallBackend {
  sb.SupabaseClient get _db => sb.Supabase.instance.client;

  @override
  Future<String> start(String clientId, String offer, {String? bookingId}) async {
    final id = await _db.rpc('call_start', params: {
      'p_client': clientId,
      'p_offer': offer,
      'p_booking': bookingId,
    });
    return id as String;
  }

  @override
  Future<void> answer(String callId, String answer) =>
      _db.rpc('call_answer', params: {'p_call': callId, 'p_answer': answer});

  @override
  Future<void> end(String callId, String how) async {
    try {
      await _db.rpc('call_end', params: {'p_call': callId, 'p_how': how});
    } catch (_) {
      // Network gone while hanging up: the server closes it by itself.
    }
  }

  @override
  Future<void> rate(String callId, int rating) =>
      _db.rpc('call_rate', params: {'p_call': callId, 'p_rating': rating});

  @override
  Future<CallInfo?> load(String callId) async {
    final r = await _db
        .from('calls')
        .select('*, client:profiles!calls_client_id_fkey(name)')
        .eq('id', callId)
        .maybeSingle();
    return r == null ? null : CallInfo.fromRow(r);
  }

  @override
  StreamSubscription<CallInfo> watch(String callId, void Function(CallInfo) onChange) {
    final out = StreamController<CallInfo>();
    final channel = _db
        .channel('call-$callId')
        .onPostgresChanges(
          event: sb.PostgresChangeEvent.update,
          schema: 'public',
          table: 'calls',
          filter: sb.PostgresChangeFilter(
            type: sb.PostgresChangeFilterType.eq,
            column: 'id',
            value: callId,
          ),
          callback: (p) {
            if (!out.isClosed) out.add(CallInfo.fromRow(p.newRecord));
          },
        )
        .subscribe((status, _) async {
      // Joined late (the other side was quick): read the row once.
      if (status == sb.RealtimeSubscribeStatus.subscribed) {
        final now = await load(callId);
        if (now != null && !out.isClosed) out.add(now);
      }
    });
    out.onCancel = () {
      _db.removeChannel(channel);
      out.close();
    };
    return out.stream.listen(onChange);
  }
}

/// Client: is my call consultation on now (I may ring the office)?
Future<bool> callConsultationNow([String? client]) async {
  final db = sb.Supabase.instance.client;
  final uid = client ?? db.auth.currentUser?.id;
  if (uid == null) return false;
  try {
    return await db.rpc('call_booking_now', params: {'p_client': uid}) != null;
  } catch (_) {
    return false; // server without 0023
  }
}

/// A call to this person that arrives while the app is open opens the call
/// screen at once (the phone's ring screen covers a closed app). Client:
/// office calls to them. Office: calls from clients.
class IncomingCalls {
  IncomingCalls._();
  static final instance = IncomingCalls._();

  sb.RealtimeChannel? _channel;
  String? _uid;

  /// Ids already shown, so the notification and this listener never open
  /// the same call twice.
  final shown = <String>{};

  /// A call is going on (set by ActiveCall; no import cycle).
  bool Function() busy = () => false;

  void start(void Function(String route) open) {
    final db = sb.Supabase.instance.client;
    final uid = db.auth.currentUser?.id;
    if (uid == null || uid == _uid) return;
    stop();
    _uid = uid;
    _channel = db
        .channel('calls-in-$uid')
        .onPostgresChanges(
          event: sb.PostgresChangeEvent.insert,
          schema: 'public',
          table: 'calls',
          // RLS: a client sees only their own calls, the office all.
          callback: (p) {
            final r = p.newRecord;
            final forMe = r['caller'] == 'client' ? r['client_id'] != uid : r['client_id'] == uid;
            if (!forMe) return;
            final id = r['id'] as String?;
            // Only on screen: in the background the phone's own ring screen
            // (push) takes it, so the call never opens twice.
            final front = WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;
            // Already talking: never jump away from that call (it would end
            // it). The new ring times out as missed and shows in the chat.
            if (id != null && front && !busy() && shown.add(id)) open('/call/$id');
          },
        )
        .subscribe();
  }

  void stop() {
    final c = _channel;
    if (c != null) sb.Supabase.instance.client.removeChannel(c);
    _channel = null;
    _uid = null;
  }
}
