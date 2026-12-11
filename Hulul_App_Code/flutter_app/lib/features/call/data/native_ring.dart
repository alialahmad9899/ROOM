import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_callkit_incoming/entities/entities.dart';
import 'package:flutter_callkit_incoming/flutter_callkit_incoming.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../../../core/server_config.dart';

/// The phone's own ring screen (owner 2026-11-25: "the best in the world",
/// like WhatsApp): a call from the office rings full screen even when the
/// phone is locked or the app is closed. Android: flutter_callkit_incoming
/// (MIT) with the system call service. iOS needs PushKit (VoIP push) first,
/// so iOS keeps the normal notification until then.
bool get nativeRingSupported => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

/// Firebase values for a background isolate (same as core/push.dart).
const _apiKey = String.fromEnvironment('FIREBASE_API_KEY');
const _projectId = String.fromEnvironment('FIREBASE_PROJECT_ID');
const _senderId = String.fromEnvironment('FIREBASE_SENDER_ID');
const _androidAppId = String.fromEnvironment('FIREBASE_ANDROID_APP_ID');

CallKitParams ringParams(String callId) => CallKitParams(
      id: callId,
      nameCaller: 'مكتب حلول',
      appName: 'حلول ألمانيا',
      handle: 'Hulul Deutschland',
      type: 0, // voice
      duration: 45000, // same as ringTimeout
      // Our server sends its own "missed call" notification (in Arabic).
      missedCallNotification: const NotificationParams(showNotification: false),
      callingNotification: const NotificationParams(
        showNotification: true,
        subtitle: 'مكالمة صوتية بالتطبيق',
      ),
      extra: <String, dynamic>{'callId': callId},
      android: const AndroidParams(
        isCustomNotification: true,
        isShowLogo: false,
        isShowFullLockedScreen: true,
        isImportant: true,
        backgroundColor: '#0F2A4A',
        actionColor: '#1E9E62',
        textColor: '#FFFFFF',
        ringtonePath: 'system_ringtone_default',
        incomingCallNotificationChannelName: 'مكالمات مكتب حلول',
        missedCallNotificationChannelName: 'مكالمات فائتة',
        textAccept: 'ردّ',
        textDecline: 'رفض',
      ),
    );

class NativeRing {
  NativeRing._();

  static Future<void> show(String callId) async {
    if (!nativeRingSupported) return;
    try {
      await FlutterCallkitIncoming.showCallkitIncoming(ringParams(callId));
    } catch (e) {
      debugPrint('ring screen off: $e');
    }
  }

  /// Stops the ring / clears the call notification (our screen took over,
  /// or the call is over).
  static Future<void> end(String callId) async {
    if (!nativeRingSupported) return;
    try {
      await FlutterCallkitIncoming.endCall(callId);
    } catch (_) {}
  }

  static StreamSubscription<CallEvent?>? _events;

  /// App open: "answer" on the ring screen opens our call screen and answers;
  /// "decline" tells the office at once.
  static Future<void> listen(void Function(String route) open) async {
    if (!nativeRingSupported || _events != null) return;
    _events = FlutterCallkitIncoming.onEvent.listen((e) {
      switch (e) {
        case CallEventActionCallAccept(:final callKitParams):
          open('/call/${callKitParams.id}?answer=1');
        case CallEventActionCallDecline(:final callKitParams):
          unawaited(declineOnServer(callKitParams.id));
        default:
          break;
      }
    });
    try {
      await FlutterCallkitIncoming.onBackgroundMessage(ringBackgroundEvent);
      // Answered from the lock screen while the app was closed: the app
      // starts now, go straight to that call.
      final calls = await FlutterCallkitIncoming.activeCalls();
      for (final c in calls) {
        if (c.isAccepted) {
          open('/call/${c.id}?answer=1');
          break;
        }
      }
    } catch (_) {}
  }
}

/// Tells the server "declined" (works in a background isolate too: the
/// session is read from the phone's storage).
Future<void> declineOnServer(String callId) async {
  if (!serverConfigured) return;
  try {
    try {
      sb.Supabase.instance.client;
    } catch (_) {
      WidgetsFlutterBinding.ensureInitialized();
      await sb.Supabase.initialize(url: supabaseUrl, publishableKey: supabaseAnonKey);
    }
    await sb.Supabase.instance.client.rpc('call_end', params: {'p_call': callId, 'p_how': 'declined'});
  } catch (e) {
    debugPrint('decline not sent: $e');
  }
}

/// Ring screen events while the app is closed.
@pragma('vm:entry-point')
Future<void> ringBackgroundEvent(CallEvent e) async {
  if (e is CallEventActionCallDecline) await declineOnServer(e.callKitParams.id);
}

/// Firebase message while the app is in the background or closed: a call
/// rings the phone's own screen; "call over" stops it.
@pragma('vm:entry-point')
Future<void> pushBackgroundMessage(RemoteMessage m) async {
  final kind = m.data['kind'];
  final id = m.data['call_id'];
  if (id is! String || id.isEmpty) return;
  if (kind == 'call') {
    try {
      if (Firebase.apps.isEmpty && _apiKey.isNotEmpty) {
        await Firebase.initializeApp(
          options: const FirebaseOptions(
            apiKey: _apiKey,
            appId: _androidAppId,
            messagingSenderId: _senderId,
            projectId: _projectId,
          ),
        );
      }
    } catch (_) {}
    await NativeRing.show(id);
  } else if (kind == 'call_end') {
    await NativeRing.end(id);
  }
}
