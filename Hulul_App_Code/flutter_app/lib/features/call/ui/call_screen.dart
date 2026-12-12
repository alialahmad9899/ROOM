import 'dart:async';

import 'package:flutter/services.dart' show HapticFeedback;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../../../core/berlin_time.dart' show berlinNow;
import '../../../core/design/hulul_design.dart';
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

    // A call is a shared feature, but each side keeps its own product language.
    final office = _iAmOffice;
    final canvas = office ? HululDesign.officeCanvas : HululDesign.clientCanvas;
    final surface = office ? HululDesign.officeSurface : HululDesign.clientSurface;
    final raised = office ? HululDesign.officeRaised : HululDesign.clientRaised;
    final ink = office ? HululDesign.officeInk : HululDesign.clientInk;
    final muted = office ? HululDesign.officeMuted : HululDesign.clientMuted;
    final line = office ? HululDesign.officeLine : HululDesign.clientLine;
    final accent = office ? HululDesign.officePrimary : HululDesign.clientPrimary;
    final warning = office ? HululDesign.officeWarning : HululDesign.clientWarning;
    final warningBg = office ? HululDesign.officeWarningBg : HululDesign.clientWarningBg;
    const danger = Color(0xFFB64F50);
    final needsAttention = (over && _c.reason != CallEndReason.hungUp) || _warned;

    return Scaffold(
      backgroundColor: canvas,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final compact = constraints.maxHeight < 700;
            final avatarSize = compact ? 138.0 : 158.0;
            return SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: Padding(
                  padding: EdgeInsetsDirectional.fromSTEB(20, compact ? 14 : 22, 20, 18),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: surface,
                            border: Border.all(color: line),
                            borderRadius: BorderRadius.circular(30),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.lock_outline_rounded, size: 15, color: muted),
                                const SizedBox(width: 7),
                                Text(
                                  t.callPrivate,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(fontSize: 12, color: muted, fontWeight: FontWeight.w700),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      SizedBox(height: compact ? 17 : 25),
                      Center(
                        child: _Avatar(
                          pulse: _c.phase == CallPhase.ringing,
                          office: !_iAmOffice,
                          accent: accent,
                          size: avatarSize,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        name,
                        key: const Key('call-name'),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: compact ? 23 : 26,
                          height: 1.2,
                          fontWeight: FontWeight.w800,
                          color: ink,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Center(
                        child: Container(
                          constraints: const BoxConstraints(maxWidth: 430),
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
                          decoration: BoxDecoration(
                            color: needsAttention ? warningBg : raised,
                            borderRadius: BorderRadius.circular(15),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                over ? Icons.call_end_rounded : Icons.phone_in_talk_rounded,
                                size: 17,
                                color: needsAttention ? warning : accent,
                              ),
                              const SizedBox(width: 9),
                              Flexible(
                                child: Text(
                                  _line(t),
                                  key: const Key('call-line'),
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 14,
                                    height: 1.35,
                                    fontWeight: FontWeight.w700,
                                    color: needsAttention ? warning : ink,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (_warned || (_c.dataSaver && !over)) ...[
                        const SizedBox(height: 10),
                        Wrap(
                          alignment: WrapAlignment.center,
                          spacing: 8,
                          runSpacing: 7,
                          children: [
                            if (_warned)
                              HululStatusTag(
                                label: t.callTwoMinutes,
                                foreground: warning,
                                background: warningBg,
                              ),
                            if (_c.dataSaver && !over)
                              HululStatusTag(
                                label: t.callDataSaverOn,
                                foreground: accent,
                                background: raised,
                              ),
                          ],
                        ),
                      ],
                      SizedBox(height: compact ? 20 : 28),
                      if (rate) ...[
                        Text(
                          _c.rating == null ? t.callRateAsk : t.callRateThanks,
                          key: const Key('call-rate-text'),
                          textAlign: TextAlign.center,
                          style: TextStyle(color: ink, fontSize: 16, fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 13),
                        if (_c.rating == null)
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              _RoundButton(
                                key: const Key('call-rate-down'),
                                icon: Icons.thumb_down_alt_outlined,
                                label: t.callRateBad,
                                color: raised,
                                iconColor: muted,
                                labelColor: ink,
                                onTap: () => _c.rate(-1),
                              ),
                              const SizedBox(width: 28),
                              _RoundButton(
                                key: const Key('call-rate-up'),
                                icon: Icons.thumb_up_alt_outlined,
                                label: t.callRateGood,
                                color: accent,
                                iconColor: Colors.white,
                                labelColor: accent,
                                onTap: () => _c.rate(1),
                              ),
                            ],
                          ),
                        const SizedBox(height: 17),
                      ],
                      if (over)
                        Center(
                          child: _RoundButton(
                            key: const Key('call-back'),
                            icon: Directionality.of(context) == TextDirection.rtl
                                ? Icons.arrow_forward_rounded
                                : Icons.arrow_back_rounded,
                            label: t.callBack,
                            color: raised,
                            iconColor: ink,
                            labelColor: ink,
                            onTap: _leave,
                          ),
                        )
                      else if (ringingIn)
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            _RoundButton(
                              key: const Key('call-decline'),
                              icon: Icons.call_end_rounded,
                              label: t.callDecline,
                              color: danger,
                              iconColor: Colors.white,
                              labelColor: danger,
                              onTap: _c.decline,
                            ),
                            const SizedBox(width: 36),
                            _RoundButton(
                              key: const Key('call-accept'),
                              icon: Icons.call_rounded,
                              label: t.callAccept,
                              color: accent,
                              iconColor: Colors.white,
                              labelColor: accent,
                              onTap: _c.accept,
                            ),
                          ],
                        )
                      else ...[
                        if (_booking case final booking?) ...[
                          SizedBox(
                            width: double.infinity,
                            child: OutlinedButton.icon(
                              key: const Key('call-papers'),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: accent,
                                backgroundColor: surface,
                                side: BorderSide(color: line),
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                              ),
                              onPressed: () => _toPapers(booking.id),
                              icon: const Icon(Icons.description_outlined),
                              label: Text(t.callPapers),
                            ),
                          ),
                          const SizedBox(height: 10),
                        ],
                        if (_iAmOffice && (_c.info?.clientId ?? widget.clientId) != null) ...[
                          SizedBox(
                            width: double.infinity,
                            child: OutlinedButton.icon(
                              key: const Key('call-client-file'),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: accent,
                                backgroundColor: surface,
                                side: BorderSide(color: line),
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                              ),
                              onPressed: _toClientFile,
                              icon: const Icon(Icons.folder_shared_outlined),
                              label: Text(t.callClientFile),
                            ),
                          ),
                          const SizedBox(height: 16),
                        ],
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            _RoundButton(
                              key: const Key('call-chat'),
                              icon: Icons.chat_bubble_outline_rounded,
                              label: t.callChat,
                              color: raised,
                              iconColor: accent,
                              labelColor: ink,
                              onTap: _toChat,
                            ),
                            _RoundButton(
                              key: const Key('call-saver'),
                              icon: Icons.data_saver_on_rounded,
                              label: t.callDataSaver,
                              color: _c.dataSaver ? accent : raised,
                              iconColor: _c.dataSaver ? Colors.white : accent,
                              labelColor: _c.dataSaver ? accent : ink,
                              onTap: _c.toggleDataSaver,
                            ),
                          ],
                        ),
                        const SizedBox(height: 18),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 13),
                          decoration: BoxDecoration(
                            color: surface,
                            border: Border.all(color: line),
                            borderRadius: BorderRadius.circular(22),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                            children: [
                              _RoundButton(
                                key: const Key('call-mute'),
                                icon: _c.muted ? Icons.mic_off_rounded : Icons.mic_none_rounded,
                                label: t.callMute,
                                color: _c.muted ? accent : raised,
                                iconColor: _c.muted ? Colors.white : ink,
                                labelColor: ink,
                                onTap: _c.toggleMute,
                              ),
                              _RoundButton(
                                key: const Key('call-hangup'),
                                icon: Icons.call_end_rounded,
                                label: t.callHangUp,
                                color: danger,
                                iconColor: Colors.white,
                                labelColor: danger,
                                big: true,
                                onTap: _c.hangUp,
                              ),
                              _RoundButton(
                                key: const Key('call-speaker'),
                                icon: _c.speaker ? Icons.volume_up_rounded : Icons.volume_down_alt_rounded,
                                label: t.callSpeaker,
                                color: _c.speaker ? accent : raised,
                                iconColor: _c.speaker ? Colors.white : ink,
                                labelColor: ink,
                                onTap: _c.toggleSpeaker,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            );
          },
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
            color: HululDesign.clientSuccess,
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
  const _Avatar({
    required this.pulse,
    required this.office,
    required this.accent,
    this.size = 154,
  });

  final bool pulse;
  final bool office;
  final Color accent;
  final double size;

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
        width: widget.size,
        height: widget.size,
        child: AnimatedBuilder(
          animation: _a,
          builder: (_, child) => Stack(
            alignment: Alignment.center,
            children: [
              if (widget.pulse)
                Container(
                  width: widget.size * .76 + 30 * _a.value,
                  height: widget.size * .76 + 30 * _a.value,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: widget.accent.withValues(alpha: 0.19 * (1 - _a.value)),
                  ),
                ),
              child!,
            ],
          ),
          child: CircleAvatar(
            radius: widget.size * .36,
            backgroundColor: widget.accent,
            child: Icon(
              widget.office ? Icons.support_agent_rounded : Icons.person_rounded,
              size: widget.size * .39,
              color: Colors.white,
            ),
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
    this.iconColor = Colors.white,
    this.labelColor = HululDesign.clientInk,
    this.big = false,
  });

  final IconData icon;
  final String label;
  final Color color;
  final Color iconColor;
  final Color labelColor;
  final VoidCallback onTap;
  final bool big;

  @override
  Widget build(BuildContext context) {
    final size = big ? 68.0 : 56.0;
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
              child: Icon(icon, color: iconColor, size: big ? 29 : 24),
            ),
          ),
        ),
        const SizedBox(height: 7),
        Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(color: labelColor, fontSize: 11, fontWeight: FontWeight.w700),
        ),
      ],
    );
  }
}
