/// In-app voice calls between the office and a client (owner 2026-11-24:
/// "all work inside the app, no WhatsApp"). Server: 0023_calls.sql.
///
/// The office may ring a client any time; a client may ring the office during
/// their confirmed call consultation (owner 2026-11-25: "either side, as soon
/// as it is the call's time"). Voice only, peer to peer and encrypted
/// (WebRTC). Nothing is recorded; the server keeps who called, when and how
/// long, and writes one line into the chat.
library;

/// A ring nobody answers ends after this (the server refuses a later answer
/// at 60 s, so the app always ends first).
const ringTimeout = Duration(seconds: 45);

/// Waiting for the connection after "answer" before the call counts as
/// failed (bad network, blocked ports).
const connectTimeout = Duration(seconds: 20);

/// A dropped connection gets this long to come back by itself.
const dropGrace = Duration(seconds: 10);

/// Collecting network routes before the description is sent (no separate
/// candidates: the full description goes in one row).
const gatherTimeout = Duration(seconds: 4);

enum CallStatus { ringing, active, ended, missed, declined, failed }

CallStatus callStatusOf(String? s) => switch (s) {
      'ringing' => CallStatus.ringing,
      'active' => CallStatus.active,
      'missed' => CallStatus.missed,
      'declined' => CallStatus.declined,
      'failed' => CallStatus.failed,
      _ => CallStatus.ended,
    };

bool isLive(CallStatus s) => s == CallStatus.ringing || s == CallStatus.active;

/// What the screen shows. [connecting]: answered, the voice is not there yet.
enum CallPhase { preparing, ringing, connecting, talking, over }

/// One call as the app sees it.
class CallInfo {
  const CallInfo({
    required this.id,
    required this.clientId,
    this.clientName = '',
    this.fromClient = false,
    required this.status,
    required this.offer,
    this.answer,
    required this.createdAt,
    this.answeredAt,
    this.endedAt,
  });

  final String id;
  final String clientId;
  final String clientName;

  /// The client rang the office (else the office rang the client).
  final bool fromClient;
  final CallStatus status;
  final String offer;
  final String? answer;
  final DateTime createdAt;
  final DateTime? answeredAt;
  final DateTime? endedAt;

  factory CallInfo.fromRow(Map<String, dynamic> r) => CallInfo(
        id: r['id'] as String,
        clientId: r['client_id'] as String,
        clientName: (r['client'] as Map<String, dynamic>?)?['name'] as String? ?? '',
        fromClient: r['caller'] == 'client',
        status: callStatusOf(r['status'] as String?),
        offer: r['offer'] as String? ?? '',
        answer: r['answer'] as String?,
        createdAt: DateTime.parse(r['created_at'] as String).toLocal(),
        answeredAt: r['answered_at'] == null ? null : DateTime.parse(r['answered_at'] as String).toLocal(),
        endedAt: r['ended_at'] == null ? null : DateTime.parse(r['ended_at'] as String).toLocal(),
      );

  /// Still ringing on this phone's clock (a ring older than [ringTimeout]
  /// is over even if nobody closed it yet).
  bool ringingAt(DateTime now) =>
      status == CallStatus.ringing && now.difference(createdAt) < ringTimeout;
}

/// 0:07, 12:34, 1:02:03 with digits 0-9 (owner rule).
String callClock(Duration d) {
  final h = d.inHours;
  final m = d.inMinutes.remainder(60);
  final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
  return h > 0 ? '$h:${m.toString().padLeft(2, '0')}:$s' : '$m:$s';
}

/// Public helpers that find a route between two phones. They see only the
/// network address, never the voice (written in the privacy text). A relay
/// (TURN) for very strict networks can be added at build time, no code
/// change: --dart-define=TURN_URL=... TURN_USER=... TURN_PASS=...
const _turnUrl = String.fromEnvironment('TURN_URL');
const _turnUser = String.fromEnvironment('TURN_USER');
const _turnPass = String.fromEnvironment('TURN_PASS');

List<Map<String, dynamic>> iceServers({
  String turnUrl = _turnUrl,
  String turnUser = _turnUser,
  String turnPass = _turnPass,
}) => [
      {
        'urls': ['stun:stun.l.google.com:19302', 'stun:stun.cloudflare.com:3478'],
      },
      if (turnUrl.isNotEmpty)
        {
          'urls': turnUrl.split(',').map((u) => u.trim()).where((u) => u.isNotEmpty).toList(),
          'username': turnUser,
          'credential': turnPass,
        },
    ];

/// How the call ended, for the last line on the screen.
enum CallEndReason { hungUp, declined, missed, failed, busy, notAllowed, notTime, micDenied }

CallEndReason endReasonOf(CallStatus s) => switch (s) {
      CallStatus.declined => CallEndReason.declined,
      CallStatus.missed => CallEndReason.missed,
      CallStatus.failed => CallEndReason.failed,
      _ => CallEndReason.hungUp,
    };

/// Server error text -> reason (call_start / call_answer exceptions).
CallEndReason endReasonOfError(Object e) {
  final m = e.toString();
  if (m.contains('already in a call')) return CallEndReason.busy;
  if (m.contains('only the office') || m.contains('unknown client')) return CallEndReason.notAllowed;
  if (m.contains('no call consultation now')) return CallEndReason.notTime;
  if (m.contains('no longer ringing')) return CallEndReason.missed;
  if (m.contains('NotAllowedError') || m.contains('Permission') || m.contains('permission')) {
    return CallEndReason.micDenied;
  }
  return CallEndReason.failed;
}

/// The call button of a consultation opens 1 minute before its start and
/// stays until the booked end (round 13, owner 2026-12-03). Server 0032
/// allows 2 minutes, for a phone clock that is a little off.
/// Times on the Berlin wall clock, like Booking.start.
bool callWindowOpen(DateTime start, DateTime end, DateTime nowBerlin) =>
    !nowBerlin.isBefore(start.subtract(callOpensBefore)) && nowBerlin.isBefore(end);

const callOpensBefore = Duration(minutes: 1);

/// Reminder before a call consultation.
const callReminderBefore = Duration(minutes: 10);

/// Data saver (owner: weak internet): voice capped at this many bits per
/// second. Opus stays clear for speech down to about 12 kbit/s; normal is
/// about 32-40 kbit/s.
const dataSaverBitrate = 14000;

/// The chat line the server writes after a call (0023): "📞 4:12" for a
/// call that took place, "📞 missed|declined|failed|ended" otherwise.
class CallLogLine {
  const CallLogLine({this.talked, this.status});
  final Duration? talked;
  final CallStatus? status;

  static CallLogLine? parse(String body) {
    if (!body.startsWith('📞 ')) return null;
    final rest = body.substring(3).trim();
    final m = RegExp(r'^(\d+):(\d\d)$').firstMatch(rest);
    if (m != null) {
      return CallLogLine(talked: Duration(minutes: int.parse(m[1]!), seconds: int.parse(m[2]!)));
    }
    return CallLogLine(status: callStatusOf(rest));
  }
}
