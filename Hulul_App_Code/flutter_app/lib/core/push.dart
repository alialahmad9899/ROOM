import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../features/call/data/call_backend.dart' show IncomingCalls;
import '../features/call/data/native_ring.dart';
import 'app_flavor.dart';

/// Phone notifications (owner 2026-11-24: the client must know when the
/// office answers). Firebase Cloud Messaging, free. The Firebase values are
/// public app settings, given at build time like the server values
/// (server.json); without them there are simply no notifications.
const _apiKey = String.fromEnvironment('FIREBASE_API_KEY');
const _projectId = String.fromEnvironment('FIREBASE_PROJECT_ID');
const _senderId = String.fromEnvironment('FIREBASE_SENDER_ID');
const _androidAppIdClient = String.fromEnvironment('FIREBASE_ANDROID_APP_ID');
// Round 20: Firebase wants one Android app per package name. The admin app
// has its own package (de.hulul.deutschland.admin); register it in the
// Firebase console and give its app id here. Empty: the client id is used.
const _androidAppIdAdmin = String.fromEnvironment('FIREBASE_ANDROID_APP_ID_ADMIN');
String get _androidAppId => (isAdminApp && _androidAppIdAdmin.isNotEmpty)
    ? _androidAppIdAdmin
    : _androidAppIdClient;
const _iosAppId = String.fromEnvironment('FIREBASE_IOS_APP_ID');

/// Only phones (Android/iOS) with the Firebase values for that platform.
bool get pushConfigured {
  if (kIsWeb || _apiKey.isEmpty || _projectId.isEmpty || _senderId.isEmpty) return false;
  return switch (defaultTargetPlatform) {
    TargetPlatform.android => _androidAppIdClient.isNotEmpty,
    TargetPlatform.iOS => _iosAppId.isNotEmpty,
    _ => false,
  };
}

/// Where a tapped notification leads: only paths inside the app.
String pushRoute(Map<String, dynamic> data) {
  final r = data['route'];
  if (r is! String || !r.startsWith('/') || r.startsWith('//')) return '/';
  // The server still sends /requests/<id>; open it outside the tabs
  // (pushing a tab route over the tabs doubled the shell, round 9).
  final m = RegExp(r'^/requests/([^/]+)$').firstMatch(r);
  if (m != null && m[1] != 'new') return '/request/${m[1]}';
  // The old office board is gone (round 13): its work is on "اليوم".
  if (r == '/office') return '/';
  return r;
}

const _tabPaths = {'/', '/requests', '/bookings', '/clients', '/chat', '/wallet'};

/// Opens a route from a notification, a reminder or a ring. A tab is
/// switched to; every other page is put ON TOP, so "back" always works
/// (owner 2026-12-03: such pages opened with no way back).
void openRoute(GoRouter router, String route) {
  if (_tabPaths.contains(Uri.parse(route).path)) {
    router.go(route);
    return;
  }
  final matches = router.routerDelegate.currentConfiguration.matches;
  if (matches.isNotEmpty && matches.last.matchedLocation == Uri.parse(route).path) return;
  router.push(route);
}

/// Round 20: why notifications work or not, shown in Settings (before this
/// every failure was swallowed and the owner got no push for days).
enum PushPhase { off, starting, ok, failed }

class PushStatus {
  const PushStatus(this.phase, [this.error]);
  final PushPhase phase;
  final String? error;
}

/// One short readable line from an error (no stack, no long URLs).
String shortPushError(String step, Object e) {
  var m = e.toString().replaceAll(RegExp(r'\s+'), ' ').trim();
  m = m.replaceAll(RegExp(r'^(\[[^\]]*\]\s*)?(Exception|PlatformException|FirebaseException):?\s*'), '');
  if (m.length > 90) m = '${m.substring(0, 90)}...';
  return '$step: $m';
}

class Push {
  Push._();
  @visibleForTesting
  Push.forTest();
  static final instance = Push._();

  /// Last start result, in memory only (Settings line in both apps).
  final status = ValueNotifier<PushStatus>(const PushStatus(PushPhase.off));
  GoRouter? _router;

  /// "جرّب مرة تانية": run the registration again from the start.
  Future<void> retry() async {
    final r = _router;
    if (r == null) return;
    if (status.value.phase == PushPhase.ok) {
      // Already running: only register this phone's token once more
      // (never a second set of listeners).
      try {
        // ignore: deprecated_member_use
        _token = await FirebaseMessaging.instance.getToken();
        if (_token == null) throw StateError('ما رجع توكن من Firebase');
        await _save(_token);
        status.value = const PushStatus(PushPhase.ok);
      } catch (e) {
        status.value = PushStatus(PushPhase.failed, shortPushError('save', e));
      }
      return;
    }
    _started = false;
    await start(r);
  }

  bool _started = false;
  String? _token;
  final _local = FlutterLocalNotificationsPlugin();

  static const _details = NotificationDetails(
    android: AndroidNotificationDetails('office', 'مكتب حلول',
        importance: Importance.high, priority: Priority.high),
    iOS: DarwinNotificationDetails(),
  );

  String get _platform => defaultTargetPlatform == TargetPlatform.iOS ? 'ios' : 'android';

  /// After sign-in: ask once, register this phone, open the right screen
  /// when a notification is tapped.
  Future<void> start(GoRouter router) async {
    _router = router;
    if (!pushConfigured) return;
    if (_started) return;
    _started = true;
    status.value = const PushStatus(PushPhase.starting);
    var step = 'firebase';
    try {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp(
          options: FirebaseOptions(
            apiKey: _apiKey,
            appId: defaultTargetPlatform == TargetPlatform.iOS ? _iosAppId : _androidAppId,
            messagingSenderId: _senderId,
            projectId: _projectId,
          ),
        );
      }
      final fm = FirebaseMessaging.instance;
      // Closed or in the background: a call rings the phone's own screen.
      FirebaseMessaging.onBackgroundMessage(pushBackgroundMessage);
      // Android 13+: this shows the system question (POST_NOTIFICATIONS).
      step = 'permission';
      final perm = await fm.requestPermission();
      if (perm.authorizationStatus == AuthorizationStatus.denied) {
        throw StateError('الإشعارات مسكّرة من إعدادات الموبايل');
      }
      step = 'local';
      await _local.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('@drawable/ic_notification'),
          iOS: DarwinInitializationSettings(
              requestAlertPermission: false,
              requestBadgePermission: false,
              requestSoundPermission: false),
        ),
        onDidReceiveNotificationResponse: (r) {
          final p = r.payload;
          if (p != null && p.startsWith('/')) openRoute(router, pushRoute({'route': p}));
        },
      );
      // Incoming calls ring loud on their own channel (0023).
      await _local
          .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
          ?.createNotificationChannel(const AndroidNotificationChannel(
            'calls',
            'مكالمات مكتب حلول',
            importance: Importance.max,
          ));
      // Classic FCM token: what the HTTP v1 send in the Edge Function uses.
      // firebase_messaging 17 prefers register()/onRegistered (FID); switch
      // together with the server side once that send format is tested.
      step = 'token';
      // ignore: deprecated_member_use
      _token = await fm.getToken();
      if (_token == null) throw StateError('ما رجع توكن من Firebase');
      step = 'save';
      await _save(_token);
      // ignore: deprecated_member_use
      fm.onTokenRefresh.listen((t) async {
        _token = t;
        try {
          await _save(t);
        } catch (e) {
          debugPrint('push token refresh save: $e');
        }
      });
      // App open: the system shows nothing by itself, so show it here.
      FirebaseMessaging.onMessage.listen((m) {
        // A call while the app is open: straight to the call screen (the
        // live listener may have opened it already).
        if (m.data['kind'] == 'call_end' && m.data['call_id'] is String) {
          NativeRing.end(m.data['call_id'] as String);
        }
        if (m.data['kind'] == 'call') {
          final route = pushRoute(m.data);
          final id = route.startsWith('/call/') ? route.substring(6) : null;
          if (id != null && !IncomingCalls.instance.busy() && IncomingCalls.instance.shown.add(id)) {
            openRoute(router, route);
          }
          return;
        }
        final n = m.notification;
        if (n == null) return;
        _local.show(
          id: m.hashCode,
          title: n.title,
          body: n.body,
          notificationDetails: _details,
          payload: pushRoute(m.data),
        );
      });
      FirebaseMessaging.onMessageOpenedApp.listen((m) => openRoute(router, pushRoute(m.data)));
      final first = await fm.getInitialMessage();
      if (first != null) openRoute(router, pushRoute(first.data));
      status.value = const PushStatus(PushPhase.ok);
    } catch (e, st) {
      // 2026-12-01: try again at the next start instead of never.
      _started = false;
      status.value = PushStatus(PushPhase.failed, shortPushError(step, e));
      debugPrint('push off at "$step": $e\n$st');
    }
  }

  Future<void> _save(String? token) async {
    if (token == null) return;
    if (sb.Supabase.instance.client.auth.currentUser == null) {
      throw StateError('ما في حساب مسجّل دخول');
    }
    await sb.Supabase.instance.client
        .rpc('save_push_token', params: {'p_token': token, 'p_platform': _platform});
  }

  /// The account does not belong in this app (office account in the client
  /// app or the other way round, 2026-11-26): this phone's token is removed
  /// from the account, so nothing rings or pops up in the wrong app. Also
  /// clears a token an older build saved before the two apps existed.
  Future<void> detach() async {
    if (!pushConfigured || _started) return;
    try {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp(
          options: FirebaseOptions(
            apiKey: _apiKey,
            appId: defaultTargetPlatform == TargetPlatform.iOS ? _iosAppId : _androidAppId,
            messagingSenderId: _senderId,
            projectId: _projectId,
          ),
        );
      }
      // ignore: deprecated_member_use
      final t = await FirebaseMessaging.instance.getToken();
      if (t != null) {
        await sb.Supabase.instance.client.from('push_tokens').delete().eq('token', t);
      }
    } catch (e) {
      debugPrint('push detach: $e');
    }
  }

  /// Before sign-out: this phone stops getting the account's notifications.
  Future<void> forget() async {
    final t = _token;
    if (t == null) return;
    try {
      await sb.Supabase.instance.client.from('push_tokens').delete().eq('token', t);
    } catch (_) {}
  }
}
