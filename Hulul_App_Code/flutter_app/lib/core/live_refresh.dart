import '../features/office/data/announcements.dart' show announcementsProvider;
import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../features/auth/auth_repository.dart' show isStaffProvider;
import '../features/chat/data/chat_repository.dart' show chatProvider;
import '../features/chat/ui/chat_screen.dart' show officeConversationsProvider;
import '../features/consult/data/bookings_repository.dart' show bookingsProvider;
import '../features/requests/data/requests_repository.dart'
    show requestsProvider, officeTestModeProvider;
import 'server_config.dart';

/// Owner 2026-12-01: "a request or message only arrives after I close and
/// reopen the app". Requests and bookings had no live update at all, and
/// lines missed while the phone slept were never fetched. Now: everything
/// reloads when the app comes back to the front, and requests + bookings
/// reload every 30 s while the app is on screen (chat stays on Realtime).
class LiveRefresh extends ConsumerStatefulWidget {
  const LiveRefresh({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<LiveRefresh> createState() => _LiveRefreshState();
}

class _LiveRefreshState extends ConsumerState<LiveRefresh> with WidgetsBindingObserver {
  Timer? _tick;
  Timer? _soon;
  sb.RealtimeChannel? _live;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _startTick();
    _listen();
  }

  /// Round 18 (owner points 14 + 15): a new request line (office asks for
  /// the Vollmacht, a client writes) shows at once in both apps, not after
  /// 30 s. Server 0038 puts requests + request_entries on Realtime; RLS
  /// decides who hears what. Before 0038 nothing arrives here and the 30 s
  /// reload still works.
  void _listen() {
    if (!serverConfigured) return;
    try {
      void changed(_) {
        _soon?.cancel();
        _soon = Timer(const Duration(milliseconds: 400), () {
          if (mounted) ref.invalidate(requestsProvider);
        });
      }

      _live = sb.Supabase.instance.client
          .channel('requests-live')
          .onPostgresChanges(
              event: sb.PostgresChangeEvent.insert, schema: 'public', table: 'request_entries', callback: changed)
          .onPostgresChanges(event: sb.PostgresChangeEvent.all, schema: 'public', table: 'requests', callback: changed)
          .subscribe();
    } catch (_) {
      // Not signed in / not initialised: the timer still reloads.
    }
  }

  void _startTick() {
    _tick?.cancel();
    if (!serverConfigured) return;
    _tick = Timer.periodic(const Duration(seconds: 30), (_) => _refresh(all: false));
  }

  void _refresh({required bool all}) {
    if (!mounted || !serverConfigured) return;
    ref.invalidate(requestsProvider);
    ref.invalidate(bookingsProvider);
    if (all) {
      ref.invalidate(announcementsProvider); // round 19: office news (on resume, not every 30 s)
      ref.invalidate(chatProvider);
      ref.invalidate(officeConversationsProvider);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refresh(all: true);
      _startTick();
    } else if (state == AppLifecycleState.paused) {
      _tick?.cancel();
    }
  }

  @override
  void dispose() {
    _tick?.cancel();
    _soon?.cancel();
    final live = _live;
    if (live != null) sb.Supabase.instance.client.removeChannel(live);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Number on the chat tab: for a client the office lines not read yet; for
/// the office the conversations still waiting for an answer.
final chatBadgeProvider = Provider<int>((ref) {
  if (!serverConfigured) return 0;
  final office = ref.watch(isStaffProvider) && ref.watch(officeTestModeProvider);
  if (office) {
    final list = ref.watch(officeConversationsProvider).value ?? const [];
    return list.where((c) => c.fromClient).length;
  }
  final msgs = ref.watch(chatProvider).value ?? const [];
  return msgs.where((m) => !m.fromClient && m.onServer && m.readAt == null).length;
});
