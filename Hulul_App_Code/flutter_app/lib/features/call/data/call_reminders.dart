import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../../../core/berlin_time.dart';
import '../../consult/data/booking.dart';
import '../domain/call_rules.dart';

/// Ids 900000-999999 belong to call reminders (wallet reminders stay below).
const callReminderIdBase = 900000;

int callReminderId(String bookingId) => callReminderIdBase + (bookingId.hashCode.abs() % 99999);

/// Call consultations that get a reminder: by call, not cancelled (a booking
/// in a free slot is confirmed at once), still ahead.
List<Booking> remindable(Iterable<Booking> bookings, DateTime nowBerlin) => [
      for (final b in bookings)
        if (b.mode == ConsultMode.call &&
            b.status != BookingStatus.cancelled &&
            b.start.subtract(callReminderBefore).isAfter(nowBerlin))
          b,
    ];

/// A phone notification 10 minutes before every call consultation (like
/// Doctolib). Client: "be ready". Office: "a call consultation is coming".
/// Planned on the phone, works while the app is closed. No text about the
/// topic (lock screen privacy).
class CallReminders {
  CallReminders._();
  static final _plugin = FlutterLocalNotificationsPlugin();
  static bool _ready = false;
  static void Function(String route)? _onTap;

  static bool get supported =>
      !kIsWeb && (defaultTargetPlatform == TargetPlatform.android || defaultTargetPlatform == TargetPlatform.iOS);

  static Future<void> sync(Iterable<Booking> bookings,
      {required String title, required String body, void Function(String route)? onTap}) async {
    if (!supported) return;
    _onTap = onTap ?? _onTap;
    try {
      if (!_ready) {
        tzdata.initializeTimeZones();
        tz.setLocalLocation(tz.getLocation('Europe/Berlin'));
        await _plugin.initialize(
          settings: const InitializationSettings(
            android: AndroidInitializationSettings('@drawable/ic_notification'),
            iOS: DarwinInitializationSettings(
                requestAlertPermission: false, requestBadgePermission: false, requestSoundPermission: false),
          ),
          onDidReceiveNotificationResponse: (r) => _open(r.payload),
        );
        _ready = true;
        // The tap that started the app from closed.
        final launch = await _plugin.getNotificationAppLaunchDetails();
        if (launch?.didNotificationLaunchApp ?? false) {
          _open(launch!.notificationResponse?.payload);
        }
      }
      for (final p in await _plugin.pendingNotificationRequests()) {
        if (p.id >= callReminderIdBase) await _plugin.cancel(id: p.id);
      }
      for (final b in remindable(bookings, berlinNow())) {
        final at = b.start.subtract(callReminderBefore);
        await _plugin.zonedSchedule(
          id: callReminderId(b.id),
          scheduledDate: tz.TZDateTime(tz.local, at.year, at.month, at.day, at.hour, at.minute),
          notificationDetails: const NotificationDetails(
            android: AndroidNotificationDetails('call_reminders', 'تذكير بالمكالمات',
                importance: Importance.high, priority: Priority.high),
            iOS: DarwinNotificationDetails(),
          ),
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          title: title,
          body: body,
          payload: '/booking/${b.id}',
        );
      }
    } catch (e) {
      debugPrint('call reminders off: $e');
    }
  }

  static void _open(String? route) {
    if (route != null && route.startsWith('/')) _onTap?.call(route);
  }
}
