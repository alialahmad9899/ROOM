import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../core/berlin_time.dart' show berlinNow;

import '../domain/call_rules.dart';
import 'call_backend.dart' show IncomingCalls;
import 'call_controller.dart';

/// The one call that is going on, outside any screen (owner 2026-11-25: open
/// the chat and send a paper while talking). The call screen can close; the
/// call goes on and a green bar on top leads back to it.
class ActiveCall extends ChangeNotifier {
  ActiveCall._() {
    IncomingCalls.instance.busy = () => _c != null && _c!.live;
  }
  static final instance = ActiveCall._();

  CallController? _c;
  String? _key;

  /// Where the call screen of this call lives (for the bar).
  String? route;

  /// Name shown in the bar (client name for the office).
  String? name;
  int _screens = 0;

  /// Booked end of this call (Berlin time). Kept here, not on the screen, so
  /// the call ends on time also while the person is on another page.
  DateTime? _endAt;
  Timer? _limit;
  bool timeUp = false;

  void endsAt(DateTime end) {
    _endAt = end;
    _limit ??= Timer.periodic(const Duration(seconds: 1), (_) => checkLimit());
  }

  void checkLimit() {
    final c = _c;
    final end = _endAt;
    if (c == null || end == null || c.phase != CallPhase.talking) return;
    if (!berlinNow().isBefore(end)) {
      timeUp = true;
      c.hangUp();
    }
  }

  CallController? get controller => _c;
  bool get showBar => _c != null && _c!.live && _screens == 0;

  /// The running call with this [key], or a new one from [make]. A new call
  /// while another one runs ends the old one first.
  CallController open({
    required String key,
    required String route,
    String? name,
    required CallController Function() make,
  }) {
    final cur = _c;
    if (cur != null && _key == key) return cur;
    if (cur != null) {
      if (cur.live) cur.hangUp();
      _drop();
    }
    final c = make();
    timeUp = false;
    _c = c;
    _key = key;
    this.route = route;
    this.name = name;
    c.addListener(_changed);
    c.begin();
    notifyListeners();
    return c;
  }

  void screenOpened() {
    _screens++;
    notifyListeners();
  }

  /// The call screen closed: a finished call is forgotten, a live one stays.
  void screenClosed() {
    if (_screens > 0) _screens--;
    if (_c != null && !_c!.live && _screens == 0) _drop();
    notifyListeners();
  }

  void _changed() {
    // Ended while nobody looked at it (from the bar): forget it.
    if (_c != null && !_c!.live && _screens == 0) _drop();
    notifyListeners();
  }

  void _drop() {
    final c = _c;
    _c = null;
    _key = null;
    _limit?.cancel();
    _limit = null;
    _endAt = null;
    route = null;
    name = null;
    if (c != null) {
      c.removeListener(_changed);
      c.dispose();
    }
  }

  /// Bar text: "on the line · 2:14" style parts.
  ({CallPhase phase, Duration talked})? get state =>
      _c == null ? null : (phase: _c!.phase, talked: _c!.talked);

  @visibleForTesting
  void reset() {
    _screens = 0;
    if (_c != null && _c!.live) _c!.hangUp();
    _drop();
  }
}
