import 'dart:async';
import 'dart:typed_data';

import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:fake_async/fake_async.dart';
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hulul/features/call/data/active_call.dart';
import 'package:hulul/features/call/data/call_backend.dart';
import 'package:hulul/features/call/data/call_reminders.dart';
import 'package:hulul/features/call/ui/call_test_screen.dart';
import 'package:hulul/features/chat/data/chat_repository.dart';
import 'package:hulul/features/chat/ui/chat_screen.dart' show CallLogTile;
import 'package:hulul/features/chat/ui/voice_widgets.dart' show VoiceEngine;
import 'package:hulul/features/documents/data/attachment.dart';
import 'package:hulul/features/consult/data/booking.dart';
import 'package:hulul/features/call/data/call_controller.dart';
import 'package:hulul/features/call/data/call_media.dart';
import 'package:hulul/features/call/domain/call_rules.dart';
import 'package:hulul/features/call/ui/call_screen.dart';
import 'package:hulul/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// In-app voice calls (0023): the whole flow without a server or a mic.

class FakeBackend implements CallBackend {
  FakeBackend({this.row, this.startError});
  CallInfo? row;
  Object? startError;
  final ends = <String>[];
  String? started, answered;
  void Function(CallInfo)? _on;

  @override
  Future<String> start(String clientId, String offer, {String? bookingId}) async {
    if (startError != null) throw startError!;
    started = offer;
    return 'c1';
  }

  @override
  Future<void> answer(String callId, String answer) async => answered = answer;

  int? rated;
  @override
  Future<void> rate(String callId, int rating) async => rated = rating;

  @override
  Future<void> end(String callId, String how) async => ends.add(how);

  @override
  Future<CallInfo?> load(String callId) async => row;

  @override
  StreamSubscription<CallInfo> watch(String callId, void Function(CallInfo) onChange) {
    _on = onChange;
    return const Stream<CallInfo>.empty().listen((_) {});
  }

  void push(CallInfo c) => _on?.call(c);
}

class FakeMedia implements CallMedia {
  FakeMedia({this.fail});
  Object? fail;
  final conn = StreamController<bool>.broadcast();
  String? accepted, offerSeen;
  bool closed = false, muted = false, speaker = false;

  @override
  Future<String> makeOffer() async {
    if (fail != null) throw fail!;
    return 'v=0 OFFER';
  }

  @override
  Future<String> makeAnswer(String offer) async {
    if (fail != null) throw fail!;
    offerSeen = offer;
    return 'v=0 ANSWER';
  }

  @override
  Future<void> acceptAnswer(String answer) async => accepted = answer;
  @override
  Stream<bool> get connected => conn.stream;
  @override
  Future<void> setMuted(bool m) async => muted = m;
  @override
  Future<void> setSpeaker(bool on) async => speaker = on;
  bool saver = false;
  @override
  Future<void> setDataSaver(bool on) async => saver = on;
  @override
  Future<void> close() async => closed = true;
}

class FakeSounds implements CallSounds {
  final log = <String>[];
  @override
  Future<void> ring() async => log.add('ring');
  @override
  Future<void> ringback() async => log.add('ringback');
  @override
  Future<void> stop() async => log.add('stop');
}

CallInfo info(CallStatus s, {String? answer, DateTime? at}) => CallInfo(
      id: 'c1',
      clientId: 'u1',
      status: s,
      offer: 'v=0 OFFER',
      answer: answer,
      createdAt: at ?? DateTime.now(),
    );

Future<void> settle() => Future<void>.delayed(Duration.zero);

void main() {
  group('rules', () {
    test('clock with digits 0-9', () {
      expect(callClock(const Duration(seconds: 7)), '0:07');
      expect(callClock(const Duration(minutes: 12, seconds: 34)), '12:34');
      expect(callClock(const Duration(hours: 1, minutes: 2, seconds: 3)), '1:02:03');
    });
    test('status words', () {
      expect(callStatusOf('ringing'), CallStatus.ringing);
      expect(callStatusOf('declined'), CallStatus.declined);
      expect(callStatusOf('weird'), CallStatus.ended);
      expect(isLive(CallStatus.active), isTrue);
      expect(isLive(CallStatus.missed), isFalse);
    });
    test('STUN always, relay only when given at build time', () {
      expect(iceServers(turnUrl: '').length, 1);
      final s = iceServers(turnUrl: 'turn:a:3478, turns:a:5349', turnUser: 'u', turnPass: 'p');
      expect(s.length, 2);
      expect(s[1]['urls'], ['turn:a:3478', 'turns:a:5349']);
      expect(s[1]['credential'], 'p');
    });
    test('server errors become clear reasons', () {
      expect(endReasonOfError(Exception('client is already in a call')), CallEndReason.busy);
      expect(endReasonOfError(Exception('only the office starts calls')), CallEndReason.notAllowed);
      expect(endReasonOfError(Exception('NotAllowedError: Permission denied')), CallEndReason.micDenied);
      expect(endReasonOfError(Exception('socket closed')), CallEndReason.failed);
    });
    test('a ring older than 45 s is over on this phone', () {
      final now = DateTime(2026, 11, 25, 12);
      expect(info(CallStatus.ringing, at: now.subtract(const Duration(seconds: 10))).ringingAt(now), isTrue);
      expect(info(CallStatus.ringing, at: now.subtract(const Duration(seconds: 50))).ringingAt(now), isFalse);
    });
  });

  group('office calls a client', () {
    test('ring, answer, talk, hang up', () async {
      final b = FakeBackend(), m = FakeMedia(), s = FakeSounds();
      final c = CallController.outgoing(backend: b, media: m, sounds: s, clientId: 'u1');
      await c.begin();
      expect(b.started, 'v=0 OFFER');
      expect(c.phase, CallPhase.ringing);
      expect(s.log, contains('ringback'));
      b.push(info(CallStatus.active, answer: 'v=0 ANSWER'));
      await settle();
      expect(m.accepted, 'v=0 ANSWER');
      expect(c.phase, CallPhase.connecting);
      m.conn.add(true);
      await settle();
      expect(c.phase, CallPhase.talking);
      expect(c.talkingSince, isNotNull);
      await c.toggleMute();
      expect(m.muted, isTrue);
      await c.hangUp();
      expect(b.ends, ['ended']);
      expect(c.phase, CallPhase.over);
      expect(c.reason, CallEndReason.hungUp);
      expect(m.closed, isTrue);
      c.dispose();
    });

    test('nobody answers in 45 s = missed', () {
      fakeAsync((fa) {
        final b = FakeBackend(), m = FakeMedia();
        final c = CallController.outgoing(backend: b, media: m, sounds: FakeSounds(), clientId: 'u1');
        c.begin();
        fa.flushMicrotasks();
        expect(c.phase, CallPhase.ringing);
        fa.elapse(const Duration(seconds: 46));
        expect(c.phase, CallPhase.over);
        expect(c.reason, CallEndReason.missed);
        expect(b.ends, ['missed']);
      });
    });

    test('client declines while it rings', () async {
      final b = FakeBackend();
      final c = CallController.outgoing(backend: b, media: FakeMedia(), sounds: FakeSounds(), clientId: 'u1');
      await c.begin();
      b.push(info(CallStatus.declined));
      await settle();
      expect(c.reason, CallEndReason.declined);
      expect(b.ends, isEmpty, reason: 'the client already ended it');
    });

    test('client already in a call', () async {
      final b = FakeBackend(startError: Exception('P0001 client is already in a call'));
      final c = CallController.outgoing(backend: b, media: FakeMedia(), sounds: FakeSounds(), clientId: 'u1');
      await c.begin();
      expect(c.phase, CallPhase.over);
      expect(c.reason, CallEndReason.busy);
    });

    test('office hangs up while ringing = missed on the server', () async {
      final b = FakeBackend();
      final c = CallController.outgoing(backend: b, media: FakeMedia(), sounds: FakeSounds(), clientId: 'u1');
      await c.begin();
      await c.hangUp();
      expect(b.ends, ['missed']);
    });

    test('no connection within 20 s = failed', () {
      fakeAsync((fa) {
        final b = FakeBackend();
        final c = CallController.outgoing(backend: b, media: FakeMedia(), sounds: FakeSounds(), clientId: 'u1');
        c.begin();
        fa.flushMicrotasks();
        b.push(info(CallStatus.active, answer: 'v=0 ANSWER'));
        fa.flushMicrotasks();
        fa.elapse(const Duration(seconds: 21));
        expect(c.reason, CallEndReason.failed);
        expect(b.ends, ['failed']);
      });
    });

    test('a drop that comes back in time keeps the call', () {
      fakeAsync((fa) {
        final b = FakeBackend(), m = FakeMedia();
        final c = CallController.outgoing(backend: b, media: m, sounds: FakeSounds(), clientId: 'u1');
        c.begin();
        fa.flushMicrotasks();
        b.push(info(CallStatus.active, answer: 'v=0 ANSWER'));
        m.conn.add(true);
        fa.flushMicrotasks();
        m.conn.add(false);
        fa.elapse(const Duration(seconds: 5));
        m.conn.add(true);
        fa.elapse(const Duration(seconds: 20));
        expect(c.phase, CallPhase.talking);
        m.conn.add(false);
        fa.elapse(const Duration(seconds: 11));
        expect(c.reason, CallEndReason.failed);
        c.dispose();
      });
    });
  });

  group('client gets a call', () {
    test('ring, answer, talk', () async {
      final b = FakeBackend(row: info(CallStatus.ringing)), m = FakeMedia(), s = FakeSounds();
      final c = CallController.incoming(backend: b, media: m, sounds: s, callId: 'c1');
      await c.begin();
      expect(c.phase, CallPhase.ringing);
      expect(s.log, contains('ring'));
      await c.accept();
      expect(m.offerSeen, 'v=0 OFFER');
      expect(b.answered, 'v=0 ANSWER');
      expect(c.phase, CallPhase.connecting);
      m.conn.add(true);
      await settle();
      expect(c.phase, CallPhase.talking);
      b.push(info(CallStatus.ended));
      await settle();
      expect(c.phase, CallPhase.over);
      expect(c.reason, CallEndReason.hungUp);
    });

    test('decline', () async {
      final b = FakeBackend(row: info(CallStatus.ringing));
      final c = CallController.incoming(backend: b, media: FakeMedia(), sounds: FakeSounds(), callId: 'c1');
      await c.begin();
      await c.decline();
      expect(b.ends, ['declined']);
      expect(c.reason, CallEndReason.declined);
    });

    test('old notification: the ring is over, nothing rings', () async {
      final s = FakeSounds();
      final b = FakeBackend(
          row: info(CallStatus.ringing, at: DateTime.now().subtract(const Duration(minutes: 2))));
      final c = CallController.incoming(backend: b, media: FakeMedia(), sounds: s, callId: 'c1');
      await c.begin();
      expect(c.phase, CallPhase.over);
      expect(c.reason, CallEndReason.missed);
      expect(s.log, isNot(contains('ring')));
    });

    test('microphone not allowed', () async {
      final b = FakeBackend(row: info(CallStatus.ringing));
      final c = CallController.incoming(
          backend: b,
          media: FakeMedia(fail: Exception('NotAllowedError: Permission denied')),
          sounds: FakeSounds(),
          callId: 'c1');
      await c.begin();
      await c.accept();
      expect(c.reason, CallEndReason.micDenied);
      expect(b.ends, ['failed']);
    });

    test('office gave up while it rang = missed', () async {
      final b = FakeBackend(row: info(CallStatus.ringing));
      final c = CallController.incoming(backend: b, media: FakeMedia(), sounds: FakeSounds(), callId: 'c1');
      await c.begin();
      b.push(info(CallStatus.missed));
      await settle();
      expect(c.reason, CallEndReason.missed);
    });
  });

  setUp(() => ActiveCall.instance.reset());

  testWidgets('call screen in Arabic: answer, then mute / hang up / speaker', (tester) async {
    final b = FakeBackend(row: info(CallStatus.ringing)), m = FakeMedia();
    final deps = CallDeps(backend: () => b, media: () => m, sounds: FakeSounds.new);
    final router = GoRouter(initialLocation: '/call', routes: [
      GoRoute(path: '/chat', builder: (_, _) => const Scaffold(body: Text('chat'))),
      GoRoute(path: '/bookings', builder: (_, _) => const Scaffold(body: Text('chat'))),
      GoRoute(path: '/call', builder: (_, _) => CallScreen.incoming(callId: 'c1', deps: deps)),
    ]);
    await tester.pumpWidget(ProviderScope(child: MaterialApp.router(
      routerConfig: router,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('ar'),
    )));
    await tester.pump();
    await tester.pump();
    expect(find.text('مكتب حلول'), findsOneWidget);
    expect(find.text('مكالمة صوتية بالتطبيق'), findsOneWidget);
    expect(find.text('المكالمة مشفّرة ومباشرة، وما بتتسجّل.'), findsOneWidget);
    expect(find.byKey(const Key('call-accept')), findsOneWidget);
    expect(find.byKey(const Key('call-decline')), findsOneWidget);
    await tester.tap(find.byKey(const Key('call-accept')));
    await tester.pump();
    await tester.pump();
    expect(find.text('عم نوصل…'), findsOneWidget);
    expect(find.byKey(const Key('call-hangup')), findsOneWidget);
    expect(find.byKey(const Key('call-mute')), findsOneWidget);
    m.conn.add(true);
    await tester.pump();
    await tester.pump();
    expect(find.text('0:00'), findsOneWidget);
    await tester.tap(find.byKey(const Key('call-hangup')));
    await tester.pump();
    await tester.pump();
    expect(b.ends, ['ended']);
    expect(find.textContaining('انتهت المكالمة'), findsOneWidget);
    // One-tap rating after a call that took place.
    expect(find.text('كيف كانت المكالمة؟'), findsOneWidget);
    await tester.tap(find.byKey(const Key('call-rate-up')));
    await tester.pump();
    expect(b.rated, 1);
    expect(find.text('شكراً، وصلنا رأيك ✓'), findsOneWidget);
    await tester.pump(const Duration(seconds: 11));
    await tester.pumpAndSettle();
    expect(find.text('chat'), findsOneWidget, reason: 'screen closes by itself after the end');
  });

  group('more call features', () {
    test('client rings the office outside the consultation time', () async {
      final b = FakeBackend(startError: Exception('42501 no call consultation now'));
      final c = CallController.outgoing(backend: b, media: FakeMedia(), sounds: FakeSounds(), clientId: 'me');
      await c.begin();
      expect(c.reason, CallEndReason.notTime);
    });

    test('data saver and rating only after a real call', () async {
      final b = FakeBackend(), m = FakeMedia();
      final c = CallController.outgoing(backend: b, media: m, sounds: FakeSounds(), clientId: 'u1');
      await c.begin();
      expect(c.canRate, isFalse);
      b.push(info(CallStatus.active, answer: 'v=0 ANSWER'));
      m.conn.add(true);
      await settle();
      await c.toggleDataSaver();
      expect(m.saver, isTrue);
      await c.hangUp();
      expect(c.canRate, isTrue);
      await c.rate(-1);
      expect(b.rated, -1);
      expect(c.canRate, isFalse, reason: 'once only');
    });

    test('the call goes on when its screen closes (chat while talking)', () async {
      final b = FakeBackend(), m = FakeMedia();
      final a = ActiveCall.instance;
      final c = a.open(
        key: '/call-out/u1',
        route: '/call-out/u1',
        make: () => CallController.outgoing(backend: b, media: m, sounds: FakeSounds(), clientId: 'u1'),
      );
      a.screenOpened();
      await settle();
      b.push(info(CallStatus.active, answer: 'v=0 ANSWER'));
      m.conn.add(true);
      await settle();
      a.screenClosed();
      expect(c.live, isTrue);
      expect(a.showBar, isTrue);
      expect(b.ends, isEmpty);
      expect(identical(a.open(key: '/call-out/u1', route: '/call-out/u1', make: () => throw 'new'), c), isTrue,
          reason: 'the bar opens the same call');
      expect(IncomingCalls.instance.busy(), isTrue, reason: 'a new ring never jumps over this call');
      a.screenOpened();
      expect(a.showBar, isFalse);
      await c.hangUp();
      a.screenClosed();
      expect(a.controller, isNull);
      expect(IncomingCalls.instance.busy(), isFalse);
    });

    test('chat call lines', () {
      expect(CallLogLine.parse('📞 4:12')!.talked, const Duration(minutes: 4, seconds: 12));
      expect(CallLogLine.parse('📞 missed')!.status, CallStatus.missed);
      expect(CallLogLine.parse('hello'), isNull);
    });

    test('consultation window: 1 min before until the booked end (round 13)', () {
      final s = DateTime(2026, 12, 1, 19), e = DateTime(2026, 12, 1, 19, 30);
      expect(callWindowOpen(s, e, DateTime(2026, 12, 1, 18, 58, 59)), isFalse);
      expect(callWindowOpen(s, e, DateTime(2026, 12, 1, 18, 59)), isTrue);
      expect(callWindowOpen(s, e, DateTime(2026, 12, 1, 19, 29, 59)), isTrue);
      expect(callWindowOpen(s, e, DateTime(2026, 12, 1, 19, 30)), isFalse);
    });

    test('reminders for every call booking that is not cancelled and still ahead', () {
      final now = DateTime(2026, 12, 1, 12);
      Booking bk(String id, ConsultMode m, BookingStatus st, DateTime start) => Booking(
          id: id, mode: m, minutes: 10, topic: ConsultTopic.values.first, start: start,
          priceEuro: 10, createdAt: now, status: st);
      final list = remindable([
        bk('a', ConsultMode.call, BookingStatus.confirmed, DateTime(2026, 12, 1, 19)),
        bk('b', ConsultMode.office, BookingStatus.confirmed, DateTime(2026, 12, 1, 19)),
        bk('c', ConsultMode.call, BookingStatus.awaitingPayment, DateTime(2026, 12, 1, 19)),
        bk('d', ConsultMode.call, BookingStatus.confirmed, DateTime(2026, 12, 1, 12, 5)),
        bk('e', ConsultMode.call, BookingStatus.cancelled, DateTime(2026, 12, 1, 20)),
      ], now);
      expect(list.map((b) => b.id), ['a', 'c'], reason: 'booked in a free slot = confirmed at once');
      expect(callReminderId('a'), greaterThanOrEqualTo(callReminderIdBase));
    });

    test('internet quality words', () {
      expect(netQualityOf(const Duration(milliseconds: 200)), NetQuality.good);
      expect(netQualityOf(const Duration(milliseconds: 1000)), NetQuality.ok);
      expect(netQualityOf(const Duration(seconds: 3)), NetQuality.weak);
      expect(netQualityOf(null), NetQuality.none);
    });
  });

  Widget wrapAr(Widget w) => ProviderScope(
        child: MaterialApp(
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('ar'),
          home: w,
        ),
      );

  testWidgets('sound test: record, hear it back, internet line', (tester) async {
    final e = FakeVoice();
    List<int>? heard;
    await tester.pumpWidget(wrapAr(CallTestScreen(
      engine: e,
      play: (bytes, name) async => heard = bytes,
      measure: () async => const Duration(milliseconds: 300),
    )));
    await tester.pump();
    expect(find.text('النت ممتاز للمكالمة ✓'), findsOneWidget);
    await tester.tap(find.byKey(const Key('call-test-start')));
    await tester.pump();
    expect(find.text('احكي هلّق…'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await tester.pump();
    expect(heard, [1, 2, 3]);
    expect(find.text('سمعت صوتك واضح؟'), findsOneWidget);
  });

  testWidgets('call line in the chat', (tester) async {
    await tester.pumpWidget(wrapAr(Scaffold(
      body: Column(children: [
        CallLogTile(
          message: ChatMessage(id: '1', fromClient: false, text: '📞 4:12', sentAt: DateTime(2026, 11, 25, 19), callId: 'c'),
          mine: false,
        ),
        CallLogTile(
          message: ChatMessage(id: '2', fromClient: false, text: '📞 missed', sentAt: DateTime(2026, 11, 25, 19), callId: 'd'),
          mine: true,
          onCallBack: () {},
        ),
      ]),
    )));
    expect(find.text('مكالمة صوتية'), findsOneWidget);
    expect(find.textContaining('4:12'), findsOneWidget);
    expect(find.text('مكالمة فائتة'), findsOneWidget);
    expect(find.text('رد الاتصال'), findsOneWidget);
  });
}

class FakeVoice implements VoiceEngine {
  @override
  Future<void> pause() async {}
  @override
  Future<void> resume() async {}
  @override
  Future<bool> hasPermission() async => true;
  @override
  Future<void> start() async {}
  final _lv = StreamController<double>.broadcast();
  @override
  Stream<double> get levels => _lv.stream;
  @override
  Future<PickedFile?> stop() async => PickedFile('t.m4a', Uint8List.fromList([1, 2, 3]));
  @override
  Future<void> cancel() async {}
  @override
  void dispose() {}
}
