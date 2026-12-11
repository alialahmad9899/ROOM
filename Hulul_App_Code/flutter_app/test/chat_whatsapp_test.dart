import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hulul/features/chat/data/chat_repository.dart';
import 'package:hulul/features/chat/data/voice_access.dart';
import 'package:hulul/features/chat/domain/voice_rules.dart';
import 'package:hulul/features/chat/ui/chat_screen.dart';
import 'package:hulul/features/chat/ui/voice_widgets.dart';
import 'package:hulul/features/documents/data/attachment.dart';
import 'package:hulul/features/settings/locale_controller.dart';
import 'package:hulul/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Stand-in microphone: no real recording in tests.
class FakeEngine implements VoiceEngine {
  @override
  Future<void> pause() async {}
  @override
  Future<void> resume() async {}
  static int started = 0;
  static int cancelled = 0;
  static int stopped = 0;

  @override
  Future<bool> hasPermission() async => true;

  @override
  Future<void> start() async => started++;

  @override
  Stream<double> get levels => Stream.fromIterable([-55, -20, -12, -30, -8, -45]);

  @override
  Future<PickedFile?> stop() async {
    stopped++;
    return PickedFile('voice-1.m4a', Uint8List.fromList(List.filled(64, 7)));
  }

  @override
  Future<void> cancel() async => cancelled++;

  @override
  void dispose() {}
}

Future<ProviderContainer> _open(WidgetTester tester, {Map<String, Object> prefs = const {}}) async {
  FakeEngine.started = FakeEngine.cancelled = FakeEngine.stopped = 0;
  SharedPreferences.setMockInitialValues({
    'sub_test_v1': true, // round 14: the general chat is for subscribers
    'consents_v1': jsonEncode({
      'sensitive': {'v': '1.0 – 22.11.2026', 'at': DateTime(2026, 11, 22).toIso8601String()},
    }),
    ...prefs,
  });
  final p = await SharedPreferences.getInstance();
  final c = ProviderContainer(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(p),
      voiceEngineProvider.overrideWithValue(FakeEngine.new),
      voiceUnlockedProvider.overrideWithValue(true),
    ],
  );
  addTearDown(c.dispose);
  await tester.binding.setSurfaceSize(const Size(390, 844));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: c,
      child: const MaterialApp(
        locale: Locale('ar'),
        localizationsDelegates: [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: ChatScreen(),
      ),
    ),
  );
  await tester.pump();
  await tester.pump();
  return c;
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

Future<List<ChatMessage>> _msgs(ProviderContainer c) async => c.read(chatProvider.future);

void main() {
  // Round 11 (owner 2026-12-02): one tap starts, one tap stops and sends.
  testWidgets('tap the mic = record, tap send = voice message sent with its wave', skip: true /* No general chat for clients since 2026-12-06 (composer is office-only, needs a server) */, (tester) async {
    final c = await _open(tester);
    await tester.tap(find.byKey(const Key('chat-mic')));
    await tester.pump();
    await tester.pump();
    expect(FakeEngine.started, 1);
    expect(find.byKey(const Key('voice-locked-strip')), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 2000));
    expect(find.text('0:02'), findsOneWidget);
    await tester.tap(find.byKey(const Key('voice-send')));
    await _settle(tester);
    final all = await _msgs(c);
    expect(all, hasLength(1));
    expect(all.single.voice, isNotNull);
    expect(all.single.voiceSeconds, 2);
    expect(all.single.wave, matches(RegExp(r'^[0-9]{36}$')));
    expect(FakeEngine.stopped, 1);
    expect(find.byKey(const Key('voice-locked-strip')), findsNothing);
    expect(find.byKey(ValueKey('voice-wave-${all.single.id}')), findsOneWidget);
    expect(find.byKey(const Key('tick-sent')), findsOneWidget);
  });

  testWidgets('tap the mic, then the bin = cancelled, nothing sent', skip: true /* No general chat for clients since 2026-12-06 (composer is office-only, needs a server) */, (tester) async {
    final c = await _open(tester);
    await tester.tap(find.byKey(const Key('chat-mic')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1200));
    await tester.tap(find.byKey(const Key('voice-cancel')));
    await tester.pump(const Duration(milliseconds: 800));
    await _settle(tester);
    expect(find.byKey(const Key('voice-trash')), findsNothing);
    expect(find.byKey(const Key('chat-mic')), findsOneWidget);
    expect(FakeEngine.cancelled, 1);
    expect(await _msgs(c), isEmpty);
  });

  testWidgets('stopped before 1 s: hint, nothing sent', skip: true /* No general chat for clients since 2026-12-06 (composer is office-only, needs a server) */, (tester) async {
    final c = await _open(tester);
    await tester.tap(find.byKey(const Key('chat-mic')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.byKey(const Key('voice-send')));
    await _settle(tester);
    expect(await _msgs(c), isEmpty);
    expect(find.byKey(const Key('voice-hold-hint')), findsOneWidget);
  });

  testWidgets('voice locked before the first request: hold shows the sheet', skip: true /* No general chat for clients since 2026-12-06 (composer is office-only, needs a server) */, (tester) async {
    SharedPreferences.setMockInitialValues({'sub_test_v1': true});
    final p = await SharedPreferences.getInstance();
    final c = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(p),
        voiceEngineProvider.overrideWithValue(FakeEngine.new),
        voiceUnlockedProvider.overrideWithValue(false),
      ],
    );
    addTearDown(c.dispose);
    FakeEngine.started = 0;
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: c,
        child: const MaterialApp(
          locale: Locale('ar'),
          localizationsDelegates: [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: ChatScreen(),
        ),
      ),
    );
    await tester.pump();
    final g = await tester.startGesture(tester.getCenter(find.byKey(const Key('chat-mic'))));
    await tester.pump(const Duration(milliseconds: 400));
    await g.up();
    await _settle(tester);
    expect(find.byKey(const Key('voice-plans')), findsOneWidget);
    expect(FakeEngine.started, 0);
  });

  testWidgets('round 16: main conversation open for every client', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final p = await SharedPreferences.getInstance();
    await tester.pumpWidget(ProviderScope(
      overrides: [sharedPreferencesProvider.overrideWithValue(p)],
      child: const MaterialApp(
        locale: Locale('ar'),
        localizationsDelegates: [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: ChatScreen(),
      ),
    ));
    await tester.pump();
    // Round 16: the one main conversation is back for every client.
    expect(find.byKey(const Key('chat-locked')), findsNothing);
  });

  testWidgets('ticks: one = this phone, two grey = server, two blue = read', (tester) async {
    Widget wrap(ChatMessage m) => MaterialApp(
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('ar'),
      home: Scaffold(body: MessageTicks(message: m)),
    );
    final at = DateTime(2026, 11, 25, 10);
    await tester.pumpWidget(wrap(ChatMessage(id: '1', fromClient: true, text: 'a', sentAt: at)));
    expect(find.byKey(const Key('tick-sent')), findsOneWidget);
    await tester.pumpWidget(
      wrap(ChatMessage(id: '1', fromClient: true, text: 'a', sentAt: at, onServer: true)),
    );
    expect(find.byKey(const Key('tick-delivered')), findsOneWidget);
    expect(tester.widget<Icon>(find.byKey(const Key('tick-delivered'))).icon, Icons.done_all);
    await tester.pumpWidget(
      wrap(
        ChatMessage(id: '1', fromClient: true, text: 'a', sentAt: at, onServer: true, readAt: at),
      ),
    );
    final read = tester.widget<Icon>(find.byKey(const Key('tick-read')));
    expect(read.color, MessageTicks.read);
  });

  testWidgets('office voice: dot until played here; typing shows 4 s', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final repo = LocalChatRepository(prefs);
    final v = Attachment(id: 'v1', name: 'voice-1.m4a', sizeBytes: 10, createdAt: DateTime(2026));
    final m = await repo.send('', voice: v, voiceSeconds: 5, fromClient: false, wave: 'x');
    expect(m.wave, isNull, reason: 'bad wave text is dropped');
    final c = await _open(tester, prefs: {'chat_v1': prefs.getString('chat_v1')!});
    final id = (await _msgs(c)).single.id;
    await tester.pump();
    expect(find.byKey(ValueKey('voice-unplayed-$id')), findsOneWidget);
    c.read(voicePlayedProvider.notifier).mark(id);
    await tester.pump();
    expect(find.byKey(ValueKey('voice-unplayed-$id')), findsNothing);
    expect(c.read(sharedPreferencesProvider).getStringList('voice_played_v1'), [id]);

    expect(find.byKey(const Key('chat-typing')), findsNothing);
    c.read(chatTypingProvider.notifier).ping();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('عم يكتب…'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const Key('chat-typing')), findsNothing);
  });

  test('wave from mic levels and a stable fallback', () {
    final w = waveFromLevels([-160, -50, -30, -5, -5, -40])!;
    expect(w.length, waveBars);
    expect(w.split('').map(int.parse).reduce((a, b) => a > b ? a : b), 9);
    expect(w[0], '0');
    expect(fallbackWave('abc'), fallbackWave('abc'));
    expect(fallbackWave('abc'), isNot(fallbackWave('abd')));
    expect(cleanWave('123'), '123');
    expect(cleanWave('12a'), isNull);
    expect(rateLabel(1.5), '1.5×');
    expect(rateLabel(2), '2×');
  });
}
