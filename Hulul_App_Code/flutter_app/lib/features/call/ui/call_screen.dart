import 'dart:async';

import 'package:flutter/services.dart' show HapticFeedback;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../../../core/berlin_time.dart' show berlinNow;
import '../../../core/theme/app_theme.dart';
import '../../consult/data/booking.dart';
import '../../consult/data/bookings_repository.dart' show bookingsProvider;
import '../../../l10n/app_localizations.dart';
import '../data/active_call.dart';
import '../data/call_backend.dart';
import '../data/call_controller.dart';
import '../data/call_media.dart';
import '../data/native_ring.dart';
import '../domain/call_rules.dart';

/// Builds the parts of a call. Tests swap it for fakes.
class CallDeps {
  const CallDeps({required this.backend, required this.media, required this.sounds});
  final CallBackend Function() backend;
  final CallMedia Function() media;
  final CallSounds Function() sounds;

  static CallDeps real = CallDeps(
    backend: SupabaseCallBackend.new,
    media: WebRtcCallMedia.new,
    sounds: AssetCallSounds.new,
  );
}

/// Full-screen voice call, like a phone call.
/// * `/call/<id>`: this phone is rung (client by the office, or the office
///   by a client); from the ring screen, a notification or live.
/// * `/call-out/<client>`: the office rings that client (from the chat).
/// * `/call-office`: a client rings the office during their consultation.
/// Leaving the screen does NOT end the call: a green bar leads back.
class CallScreen extends ConsumerStatefulWidget {
  const CallScreen.incoming({super.key, required String this.callId, this.deps, this.answer = false})
      : clientId = null,
        bookingId = null,
        clientName = null,
        toOffice = false;

  const CallScreen.outgoing({super.key, required String this.clientId, this.clientName, this.deps, this.bookingId})
      : callId = null,
        answer = false,
        toOffice = false;

  /// Client rings the office ([clientId] = the client themself).
  const CallScreen.toOffice({super.key, this.clientId, this.deps})
      : callId = null,
        bookingId = null,
        clientName = null,
        answer = false,
        toOffice = true;

  final String? callId;
  final String? clientId;
  final String? clientName;
  final CallDeps? deps;
  final bool toOffice;

  /// Office rings for this call consultation (from the booking card).
  final String? bookingId;

  /// Answered on the phone's own ring screen: pick up at once.
  final bool answer;

  @override
  ConsumerState<CallScreen> createState() => _CallScreenState();
}

class _CallScreenState extends ConsumerState<CallScreen> {
  late final CallController _c;
  Timer? _close;

  // Round 11 (owner 2026-12-02): the call lasts only the booked time.
  // Both phones count down and hang up at the booking's end.
  Timer? _limit;
  bool _warned = false;

  /// The booked consultation this call belongs to.
  Booking? get _booking {
    final list = ref.read(bookingsProvider).value ?? const <Booking>[];
    final now = berlinNow();
    final client = _c.info?.clientId ?? widget.clientId ?? _myId();
    for (final b in list) {
      if (b.mode != ConsultMode.call || b.status != BookingStatus.confirmed) continue;
      if (widget.bookingId != null) {
        if (b.id == widget.bookingId) return b;
        continue;
      }
      if ((b.userId == null || b.userId == client) && callWindowOpen(b.start, b.end, now)) return b;
    }
    return null;
  }

  DateTime? get _endAt => _booking?.end;

  Duration? get _left {
    final end = _endAt;
    return end?.difference(berlinNow());
  }

  void _checkLimit() {
    if (!mounted || _c.phase != CallPhase.talking) return;
    final left = _left;
    if (left == null) return;
    ActiveCall.instance.endsAt(_endAt!);
    if (left <= Duration.zero) {
      ActiveCall.instance.checkLimit();
      return;
    }
    if (!_warned && left <= const Duration(minutes: 2)) {
      _warned = true;
      HapticFeedback.mediumImpact();
    }
    setState(() {});
  }

  String get _route => widget.callId != null
      ? '/call/${widget.callId}'
      : widget.toOffice
          ? '/call-office'
          : '/call-out/${widget.clientId}';

  @override
  void initState() {
    super.initState();
    final d = widget.deps ?? CallDeps.real;
    _c = ActiveCall.instance.open(
      key: _route,
      route: _route,
      name: widget.clientName,
      make: () => widget.callId != null
          ? CallController.incoming(
              backend: d.backend(), media: d.media(), sounds: d.sounds(), callId: widget.callId!)
          : CallController.outgoing(
              backend: d.backend(),
              media: d.media(),
              sounds: d.sounds(),
              clientId: widget.clientId ?? _myId(),
              bookingId: widget.bookingId),
    );
    ActiveCall.instance.screenOpened();
    if (widget.callId != null) {
      IncomingCalls.instance.shown.add(widget.callId!);
      // Our screen takes over from the phone's ring screen.
      NativeRing.end(widget.callId!);
    }
    _c.addListener(_changed);
    _limit = Timer.periodic(const Duration(seconds: 1), (_) => _checkLimit());
    if (widget.answer) _answerWhenRinging();
    if (_c.phase == CallPhase.over) _scheduleClose();
  }

  static String _myId() {
    try {
      return sb.Supabase.instance.client.auth.currentUser?.id ?? '';
    } catch (_) {
      return '';
    }
  }

  /// Answered on the ring screen: pick up as soon as the call is read.
  void _answerWhenRinging() {
    void go() {
      if (_c.phase == CallPhase.ringing) {
        _c.removeListener(go);
        _c.accept();
      } else if (_c.phase == CallPhase.over) {
        _c.removeListener(go);
      }
    }

    _c.addListener(go);
    go();
  }

  /// The office side of this call (shows the client's name).
  bool get _iAmOffice => _c.incoming ? (_c.info?.fromClient ?? false) : !widget.toOffice;

  void _changed() {
    if (!mounted) return;
    setState(() {});
    if (_c.phase == CallPhase.ringing && _c.incoming) HapticFeedback.heavyImpact();
    if (_c.phase == CallPhase.over) _scheduleClose();
  }

  /// A rating question waits longer for the tap.
  void _scheduleClose() {
    _close ??= Timer(Duration(seconds: _c.canRate && !_iAmOffice ? 10 : 3), _leave);
  }

  void _leave() {
    if (!mounted) return;
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(_iAmOffice ? '/' : '/bookings');
    }
  }

  /// Chat while talking: the call goes on, the bar leads back. The office
  /// lands in the client's own file (round 13), never on a loose chat.
  void _toChat() {
    if (!_iAmOffice) {
      context.go('/bookings');
      return;
    }
    final id = _c.info?.clientId ?? widget.clientId;
    if (id != null) context.pushReplacement('/client/$id?tab=chat');
  }

  /// Office: the client's file on the papers tab, while the call goes on.
  void _toClientFile() {
    final id = _c.info?.clientId ?? widget.clientId;
    if (id != null) context.pushReplacement('/client/$id?tab=papers');
  }

  /// Papers and questions of this appointment, while the call goes on.
  void _toPapers(String bookingId) {
    final path = '/booking/$bookingId';
    final matches = GoRouter.of(context).routerDelegate.currentConfiguration.matches;
    // Came from that page: just go back to it.
    if (matches.length > 1 && matches[matches.length - 2].matchedLocation == path) {
      context.pop();
    } else {
      context.pushReplacement(path);
    }
  }

  @override
  void dispose() {
    _close?.cancel();
    _limit?.cancel();
    _c.removeListener(_changed);
    ActiveCall.instance.screenClosed();
    super.dispose();
  }

  String _otherName(AppLocalizations t) {
    if (!_iAmOffice) return t.callOffice;
    final n = (_c.info?.clientName ?? widget.clientName ?? ActiveCall.instance.name ?? '').trim();
    return n.isEmpty ? t.callClient : n;
  }

  String _line(AppLocalizations t) {
    final caller = !_c.incoming;
    switch (_c.phase) {
      case CallPhase.preparing:
        return t.callPreparing;
      case CallPhase.ringing:
        return _c.incoming ? t.callIncomingSub : t.callRinging;
      case CallPhase.connecting:
        return t.callConnecting;
      case CallPhase.talking:
        final left = _left;
        return left == null
            ? callClock(_c.talked)
            : '${callClock(_c.talked)} · ${t.callTimeLeft(callClock(left.isNegative ? Duration.zero : left))}';
      case CallPhase.over:
        return switch (_c.reason) {
          CallEndReason.declined when caller => _iAmOffice ? t.callDeclinedOffice : t.callDeclinedByOffice,
          CallEndReason.declined => t.callEnded,
          CallEndReason.missed when caller => t.callMissedOffice,
          CallEndReason.missed => _iAmOffice ? t.callMissedYou : t.callMissedClient,
          CallEndReason.failed => t.callFailed,
          CallEndReason.busy => t.callBusy,
          CallEndReason.notAllowed => t.callNotAllowed,
          CallEndReason.notTime => t.callNotTime,
          CallEndReason.micDenied => t.callMicDenied,
          _ when ActiveCall.instance.timeUp => t.callTimeUp,
          _ => _c.talkingSince == null ? t.callEnded : '${t.callEnded} · ${callClock(_c.talked)}',
        };
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final name = _otherName(t);
    final over = _c.phase == CallPhase.over;
    final ringingIn = _c.incoming && _c.phase == CallPhase.ringing;
    final rate = over && _c.talkingSince != null && !_iAmOffice;

    return Scaffold(
      backgroundColor: AppColors.ink,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.lock_outline, size: 15, color: Color(0x99FFFFFF)),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      t.callPrivate,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: AppText.s, color: Color(0x99FFFFFF)),
                    ),
                  ),
                ],
              ),
              const Spacer(flex: 2),
              _Avatar(pulse: _c.phase == CallPhase.ringing, office: !_iAmOffice),
              const SizedBox(height: 22),
              Text(
                name,
                key: const Key('call-name'),
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: AppText.xxl, fontWeight: FontWeight.w800, color: Colors.white),
              ),
              const SizedBox(height: 10),
              Text(
                _line(t),
                key: const Key('call-line'),
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: AppText.l,
                  fontWeight: FontWeight.w600,
                  color: (over && _c.reason != CallEndReason.hungUp) || _warned ? AppColors.warningSoft : const Color(0xDDFFFFFF),
                ),
              ),
              if (_warned && !over) ...[
                const SizedBox(height: 8),
                Text(t.callTwoMinutes,
                    key: const Key('call-two-min'),
                    style: const TextStyle(fontSize: AppText.s, color: AppColors.warningSoft)),
              ],
              if (_c.dataSaver && !over) ...[
                const SizedBox(height: 8),
                Text(t.callDataSaverOn, style: const TextStyle(fontSize: AppText.s, color: AppColors.warningSoft)),
              ],
              const Spacer(flex: 3),
              if (rate) ...[
                Text(
                  _c.rating == null ? t.callRateAsk : t.callRateThanks,
                  key: const Key('call-rate-text'),
                  style: const TextStyle(color: Colors.white, fontSize: AppText.l, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 14),
                if (_c.rating == null)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _RoundButton(
                        key: const Key('call-rate-down'),
                        icon: Icons.thumb_down_alt_outlined,
                        label: t.callRateBad,
                        color: Colors.white24,
                        onTap: () => _c.rate(-1),
                      ),
                      _RoundButton(
                        key: const Key('call-rate-up'),
                        icon: Icons.thumb_up_alt_outlined,
                        label: t.callRateGood,
                        color: AppColors.ok,
                        onTap: () => _c.rate(1),
                      ),
                    ],
                  ),
                const SizedBox(height: 22),
              ],
              if (over)
                _RoundButton(
                  key: const Key('call-back'),
                  icon: Directionality.of(context) == TextDirection.rtl ? Icons.arrow_forward : Icons.arrow_back,
                  label: t.callBack,
                  color: Colors.white24,
                  onTap: _leave,
                )
              else if (ringingIn)
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _RoundButton(
                      key: const Key('call-decline'),
                      icon: Icons.call_end,
                      label: t.callDecline,
                      color: AppColors.error,
                      onTap: _c.decline,
                    ),
                    _RoundButton(
                      key: const Key('call-accept'),
                      icon: Icons.call,
                      label: t.callAccept,
                      color: AppColors.ok,
                      onTap: _c.accept,
                    ),
                  ],
                )
              else ...[
                if (_booking case final booking?) ...[
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      key: const Key('call-papers'),
                      style: FilledButton.styleFrom(
                          backgroundColor: Colors.white, foregroundColor: AppColors.primaryStrong),
                      onPressed: () => _toPapers(booking.id),
                      icon: const Icon(Icons.description_outlined),
                      label: Text(t.callPapers),
                    ),
                  ),
                  const SizedBox(height: 22),
                ],
                // Owner round 14: the office opens the client's file (all his
                // papers) while the call goes on.
                if (_iAmOffice && (_c.info?.clientId ?? widget.clientId) != null) ...[
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      key: const Key('call-client-file'),
                      style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white, side: const BorderSide(color: Colors.white54)),
                      onPressed: _toClientFile,
                      icon: const Icon(Icons.folder_shared_outlined),
                      label: Text(t.callClientFile),
                    ),
                  ),
                  const SizedBox(height: 18),
                ],
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _RoundButton(
                      key: const Key('call-chat'),
                      icon: Icons.chat_bubble_outline,
                      label: t.callChat,
                      color: Colors.white24,
                      onTap: _toChat,
                    ),
                    _RoundButton(
                      key: const Key('call-saver'),
                      icon: Icons.data_saver_on,
                      label: t.callDataSaver,
                      color: _c.dataSaver ? AppColors.primary : Colors.white24,
                      onTap: _c.toggleDataSaver,
                    ),
                  ],
                ),
                const SizedBox(height: 22),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _RoundButton(
                      key: const Key('call-mute'),
                      icon: _c.muted ? Icons.mic_off : Icons.mic_none,
                      label: t.callMute,
                      color: _c.muted ? AppColors.primary : Colors.white24,
                      onTap: _c.toggleMute,
                    ),
                    _RoundButton(
                      key: const Key('call-hangup'),
                      icon: Icons.call_end,
                      label: t.callHangUp,
                      color: AppColors.error,
                      big: true,
                      onTap: _c.hangUp,
                    ),
                    _RoundButton(
                      key: const Key('call-speaker'),
                      icon: _c.speaker ? Icons.volume_up : Icons.volume_down_outlined,
                      label: t.callSpeaker,
                      color: _c.speaker ? AppColors.primary : Colors.white24,
                      onTap: _c.toggleSpeaker,
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}

/// Green bar on top of every screen while a call goes on and its screen is
/// closed (chat while talking). Tap = back to the call.
class ActiveCallBar extends StatelessWidget {
  const ActiveCallBar({super.key, required this.onOpen});
  final void Function(String route) onOpen;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: ActiveCall.instance,
        builder: (context, _) {
          final a = ActiveCall.instance;
          final s = a.state;
          if (!a.showBar || s == null || a.route == null) return const SizedBox.shrink();
          final t = AppLocalizations.of(context);
          final text = s.phase == CallPhase.talking
              ? '${t.callBarTalking} · ${callClock(s.talked)}'
              : t.callBarRinging;
          return Material(
            color: AppColors.ok,
            child: SafeArea(
              bottom: false,
              child: InkWell(
                key: const Key('call-bar'),
                onTap: () => onOpen(a.route!),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.call, color: Colors.white, size: 18),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          text,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      );
}

class _Avatar extends StatefulWidget {
  const _Avatar({required this.pulse, required this.office});
  final bool pulse;
  final bool office;

  @override
  State<_Avatar> createState() => _AvatarState();
}

class _AvatarState extends State<_Avatar> with SingleTickerProviderStateMixin {
  late final _a = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(_Avatar old) {
    super.didUpdateWidget(old);
    _sync();
  }

  void _sync() {
    if (widget.pulse && !_a.isAnimating) _a.repeat();
    if (!widget.pulse && _a.isAnimating) _a.stop();
  }

  @override
  void dispose() {
    _a.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizedBox(
        width: 170,
        height: 170,
        child: AnimatedBuilder(
          animation: _a,
          builder: (_, child) => Stack(
            alignment: Alignment.center,
            children: [
              if (widget.pulse)
                Container(
                  width: 120 + 50 * _a.value,
                  height: 120 + 50 * _a.value,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.primary.withValues(alpha: 0.28 * (1 - _a.value)),
                  ),
                ),
              child!,
            ],
          ),
          child: CircleAvatar(
            radius: 60,
            backgroundColor: AppColors.primary,
            child: Icon(widget.office ? Icons.support_agent : Icons.person, size: 60, color: Colors.white),
          ),
        ),
      );
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({
    super.key,
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
    this.big = false,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;
  final bool big;

  @override
  Widget build(BuildContext context) {
    final size = big ? 76.0 : 64.0;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Material(
          color: color,
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: SizedBox(
              width: size,
              height: size,
              child: Icon(icon, color: Colors.white, size: big ? 34 : 28),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(label, style: const TextStyle(color: Colors.white, fontSize: AppText.s, fontWeight: FontWeight.w600)),
      ],
    );
  }
}
