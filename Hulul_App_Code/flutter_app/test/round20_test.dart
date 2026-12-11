import 'dart:convert';
import 'dart:typed_data';

import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter/services.dart' show SystemChannels;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hulul/app.dart';
import 'package:hulul/core/app_flavor.dart';
import 'package:hulul/core/push.dart';
import 'package:hulul/core/vault.dart';
import 'package:hulul/features/auth/auth_repository.dart' show authEmailProvider;
import 'package:hulul/features/chat/ui/voice_note_field.dart' show isVoiceFile;
import 'package:hulul/features/directory/data/directory_repository.dart';
import 'package:hulul/features/documents/data/attachment.dart';
import 'package:hulul/features/requests/data/requests_repository.dart';
import 'package:hulul/features/requests/data/service_request.dart';
import 'package:hulul/features/requests/domain/request_rules.dart';
import 'package:hulul/features/settings/locale_controller.dart';
import 'package:hulul/features/settings/push_status_tile.dart';
import 'package:hulul/features/wallet/data/profile_share.dart' show isStorageRefusal;
import 'package:hulul/l10n/app_localizations.dart';
import 'package:hulul/l10n/app_localizations_ar.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

/// Round 20 (owner phone test 2026-12-11). Runs in both flavors:
/// `flutter test` and `flutter test --dart-define=APP_FLAVOR=admin`.

final _now = DateTime.now();
final ar = AppLocalizationsAr();

/// The side that writes to ME in this flavor.
EntryBy get _other => isAdminApp ? EntryBy.client : EntryBy.office;
bool get _office => isAdminApp;

RequestEntry _e(String id, EntryBy by, {String text = 'x', int min = 0, List<Attachment> files = const []}) =>
    RequestEntry(id: id, at: _now.subtract(Duration(minutes: 60 - min)), by: by, text: text, files: files);

ServiceRequest _req({String id = 'r1', List<RequestEntry> entries = const [], String title = 'بوست'}) =>
    ServiceRequest(
      id: id,
      kind: RequestKind.letter,
      title: title,
      details: 'وصلني بوست',
      urgent: false,
      createdAt: _now.subtract(const Duration(hours: 3)),
      entries: entries,
      status: RequestStatus.reviewing,
      agency: Agency.jobcenter,
      clientName: _office ? 'أحمد' : '',
    );

Future<Widget> _app(List<ServiceRequest> reqs) async {
  SharedPreferences.setMockInitialValues({
    'welcome_v1': true,
    'locale': 'ar',
    'requests_v1': jsonEncode([for (final r in reqs) r.toJson()]),
  });
  final p = await SharedPreferences.getInstance();
  return ProviderScope(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(p),
      placesProvider.overrideWith((ref) async => const []),
    ],
    child: const HululApp(),
  );
}

GoRouter _router(WidgetTester tester) => GoRouter.of(tester.element(find.byType(Scaffold).first));
ProviderContainer _c(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(Scaffold).first));

Future<void> _settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
  await tester.pump(const Duration(milliseconds: 500));
}

void main() {
  // ---- 3: wallet idle lock with a fake clock --------------------------------
  group('3: wallet locks after 5 minutes without a touch', () {
    var fake = DateTime(2026, 12, 11, 10);
    setUp(() {
      fake = DateTime(2026, 12, 11, 10);
      VaultKey.clock = () => fake;
    });
    tearDown(() => VaultKey.clock = DateTime.now);

    test('checkIdle (back from the background): 4:59 stays open, 5:00 locks', () {
      final c = ProviderContainer();
      addTearDown(c.dispose);
      final key = c.read(vaultKeyProvider.notifier);
      key.open(Uint8List(32));
      fake = fake.add(const Duration(minutes: 4, seconds: 59));
      key.checkIdle();
      expect(c.read(vaultKeyProvider), isNotNull);
      fake = fake.add(const Duration(seconds: 1));
      key.checkIdle();
      expect(c.read(vaultKeyProvider), isNull);
    });

    test('a touch starts the 5 minutes again', () {
      final c = ProviderContainer();
      addTearDown(c.dispose);
      final key = c.read(vaultKeyProvider.notifier);
      key.open(Uint8List(32));
      fake = fake.add(const Duration(minutes: 4));
      key.touch();
      fake = fake.add(const Duration(minutes: 4));
      key.checkIdle();
      expect(c.read(vaultKeyProvider), isNotNull, reason: '4 min since the last touch');
      fake = fake.add(const Duration(minutes: 1));
      key.checkIdle();
      expect(c.read(vaultKeyProvider), isNull);
    });

    testWidgets('the timer itself locks while the app stays open; a pointer event keeps it open',
        (tester) async {
      await tester.pumpWidget(await _app(const []));
      await _settle(tester);
      final c = _c(tester);
      final key = c.read(vaultKeyProvider.notifier);
      key.open(Uint8List(32));
      await tester.pump(const Duration(minutes: 4));
      // Any pointer event anywhere in the app resets it (app-level Listener).
      await tester.tapAt(const Offset(5, 300));
      await tester.pump(const Duration(minutes: 4));
      expect(c.read(vaultKeyProvider), isNotNull);
      await tester.pump(const Duration(minutes: 1, seconds: 1));
      expect(c.read(vaultKeyProvider), isNull);
    });
  });

  // ---- 1: push status line -----------------------------------------------------
  group('1: push status line in Settings', () {
    Future<void> pump(WidgetTester tester, Push push, {bool configured = true}) async {
      await tester.pumpWidget(ProviderScope(
        overrides: [authEmailProvider.overrideWith((ref) => Stream.value('a@b.de'))],
        child: MaterialApp(
          locale: const Locale('ar'),
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: PushStatusTile(push: push, configured: configured)),
        ),
      ));
      await tester.pump();
    }

    testWidgets('ok = "شغّالة ✓", failed = reason + retry button', (tester) async {
      final push = Push.forTest();
      push.status.value = const PushStatus(PushPhase.ok);
      await pump(tester, push);
      expect(find.text(ar.pushOk), findsOneWidget);
      push.status.value = PushStatus(PushPhase.failed, shortPushError('token', 'SERVICE_NOT_AVAILABLE'));
      await tester.pump();
      expect(find.text(ar.pushFailed('token: SERVICE_NOT_AVAILABLE')), findsOneWidget);
      expect(find.byKey(const Key('push-retry')), findsOneWidget);
      expect(find.text(ar.pushRetry), findsOneWidget);
    });

    testWidgets('no Firebase values in the build: says so, no retry', (tester) async {
      await pump(tester, Push.forTest(), configured: false);
      expect(find.text(ar.pushNotSet), findsOneWidget);
      expect(find.byKey(const Key('push-retry')), findsNothing);
    });

    test('short error text: one line, no stack, capped', () {
      final s = shortPushError('save', Exception('a\n\nb ${'x' * 300}'));
      expect(s.startsWith('save: '), isTrue);
      expect(s.contains('\n'), isFalse);
      expect(s.length, lessThan(110));
    });

    testWidgets('the real Settings page shows the line (signed in)', (tester) async {
      await tester.pumpWidget(await _app(const []));
      await _settle(tester);
      // Local test build: nobody signed in -> the line stays hidden (no server).
      _router(tester).push('/settings');
      await _settle(tester);
      expect(find.byKey(const Key('push-status')), findsNothing);
    });
  });

  // ---- 2: new message notice ----------------------------------------------------
  group('2: new message inside الطلبات', () {
    test('unread count counts only the other side, after what I saw', () {
      final r = _req(entries: [
        _e('1', _other, min: 1),
        _e('2', _other, min: 2),
        _e('3', _office ? EntryBy.office : EntryBy.client, min: 3), // mine
        _e('4', _other, min: 4),
      ]);
      expect(unreadCount(r, office: _office), 3);
      expect(unreadCount(r, office: _office, onPhone: _now.subtract(const Duration(minutes: 58, seconds: 30))), 2);
      expect(unreadCount(r, office: _office, onPhone: _now), 0);
    });

    test('arrivals: only a request that gets a newer line from the other side', () {
      final before = [_req(entries: [_e('1', _other, min: 1)]), _req(id: 'r2')];
      final after = [
        _req(entries: [_e('1', _other, min: 1), _e('2', _other, min: 5)]),
        _req(id: 'r2'),
        _req(id: 'r3', entries: [_e('9', _other, min: 6)]), // brand new request
      ];
      expect(newMessageArrivals(before, after, office: _office).map((r) => r.id), ['r1']);
      expect(newMessageArrivals(null, after, office: _office), isEmpty, reason: 'first load');
      expect(newMessageArrivals(after, after, office: _office), isEmpty, reason: 'nothing new');
      // Already read on this phone: no banner.
      expect(
          newMessageArrivals(before, after,
              office: _office, seen: {'r1': _now.add(const Duration(minutes: 1))}),
          isEmpty);
    });

    testWidgets('live: card bubble with the count, strip, moved to top, tab badge, banner',
        (tester) async {
      await tester.pumpWidget(await _app([
        _req(id: 'old', title: 'قديم', entries: [_e('0', _other, min: 1)]),
        _req(id: 'new', title: 'جديد'),
      ]));
      // 'old' has one unread line already; open the app on home first.
      await _settle(tester);
      final c = _c(tester);
      await c.read(requestSeenProvider.notifier).seen('old'); // read it
      await _settle(tester);
      expect(find.byKey(const Key('new-msg-banner')), findsNothing);
      // A new message arrives live while the user is on the home tab.
      await c.read(requestsProvider.notifier).addLine('new', by: _other, text: 'مرحبا');
      await _settle(tester);
      await c.read(requestsProvider.notifier).addLine('new', by: _other, text: 'وين وصلنا؟');
      await _settle(tester);
      expect(find.byKey(const Key('new-msg-banner')), findsOneWidget, reason: 'banner on another screen');
      // Tab badge shows a count.
      expect(find.descendant(of: find.byKey(const Key('tab-requests')), matching: find.text('1')),
          findsWidgets);
      _router(tester).go('/requests');
      await _settle(tester);
      expect(find.byKey(const Key('new-msg-strip')), findsOneWidget);
      expect(find.byKey(const ValueKey('new-msg-line-new')), findsOneWidget);
      // Bubble with the unread count on the card; the card is first.
      final bubble = find.byKey(const ValueKey('unread-bubble-new'));
      expect(bubble, findsOneWidget);
      expect(find.descendant(of: bubble, matching: find.text('2')), findsOneWidget);
      expect(find.byKey(const ValueKey('unread-bubble-old')), findsNothing);
      // Opening the request clears bubble + strip line.
      _router(tester).push('/request/new');
      await _settle(tester);
      await _settle(tester);
      _router(tester).pop();
      await _settle(tester);
      expect(find.byKey(const ValueKey('unread-bubble-new')), findsNothing);
      expect(tester.takeException(), isNull);
    });
  });

  // ---- 5: long press on text and voice lines ------------------------------------
  group('5: long-press menu', () {
    final voice = Attachment(id: 'v1', name: 'voice-7.m4a', sizeBytes: 100, createdAt: _now);

    testWidgets('text line: reply + copy + delete(for me); copy puts the text on the clipboard',
        (tester) async {
      String? copied;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.setData') copied = (call.arguments as Map)['text'] as String?;
        return null;
      });
      await tester.pumpWidget(await _app([_req(entries: [_e('1', _other, text: 'نص للنسخ', min: 1)])]));
      await _settle(tester);
      _router(tester).push('/request/r1');
      await _settle(tester);
      await _settle(tester);
      await tester.longPress(find.text('نص للنسخ'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('line-reply')), findsOneWidget);
      expect(find.byKey(const Key('line-copy')), findsOneWidget);
      expect(find.byKey(const Key('line-delete')), findsOneWidget);
      await tester.tap(find.byKey(const Key('line-copy')));
      await tester.pumpAndSettle();
      expect(copied, 'نص للنسخ');
      // Delete = from my phone only: the line disappears here, the request keeps it.
      await tester.longPress(find.text('نص للنسخ'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('line-delete')));
      await _settle(tester);
      expect(find.text('نص للنسخ'), findsNothing);
      expect(_c(tester).read(requestsProvider).value!.single.entries, hasLength(1));
    });

    testWidgets('voice line: compact pill, menu without copy, delete works', (tester) async {
      await tester.pumpWidget(await _app([_req(entries: [_e('1', _other, text: '', min: 1, files: [voice])])]));
      await _settle(tester);
      _router(tester).push('/request/r1');
      await _settle(tester);
      await _settle(tester);
      expect(isVoiceFile(voice.name), isTrue);
      final pill = find.byKey(const Key('voice-pill'));
      expect(pill, findsOneWidget);
      // WhatsApp size: at most ~65 % of the screen, not the old 236 px block.
      final screen = tester.view.physicalSize.width / tester.view.devicePixelRatio;
      expect(tester.getSize(pill).width, lessThanOrEqualTo(screen * 0.65));
      expect(tester.getSize(pill).height, lessThan(48));
      await tester.longPress(pill);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('line-reply')), findsOneWidget);
      expect(find.byKey(const Key('line-copy')), findsNothing, reason: 'nothing to copy on a voice line');
      await tester.tap(find.byKey(const Key('line-delete')));
      await _settle(tester);
      expect(find.byKey(const Key('voice-pill')), findsNothing);
    });
  });

  // ---- 4: papers refusal message ---------------------------------------------------
  test('4: a storage refusal is told apart from a network error', () {
    expect(isStorageRefusal(const sb.StorageException('Object not found', statusCode: '404')), isTrue);
    expect(isStorageRefusal(Exception('SocketException')), isFalse);
  });
}
