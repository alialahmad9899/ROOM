import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../../settings/locale_controller.dart';
import '../domain/reminder_rules.dart';
import 'wallet_doc.dart';

/// The texts of a reminder. They never name the paper: the phone shows
/// notifications on the lock screen (privacy).
typedef ReminderTexts = ({String title, String Function(int days) body});

/// Plans phone notifications for ending papers. On the web there are no
/// notifications that work while the app is closed, so it does nothing.
abstract interface class ReminderScheduler {
  bool get supported;
  Future<bool> askPermission();
  Future<void> reschedule(List<WalletDoc> docs, ReminderTexts texts);
  Future<void> clear();
}

class NoReminders implements ReminderScheduler {
  @override
  bool get supported => false;
  @override
  Future<bool> askPermission() async => false;
  @override
  Future<void> reschedule(List<WalletDoc> docs, ReminderTexts texts) async {}
  @override
  Future<void> clear() async {}
}

class PhoneReminders implements ReminderScheduler {
  final _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;

  static const _details = NotificationDetails(
    android: AndroidNotificationDetails('papers', 'أوراقي',
        importance: Importance.high, priority: Priority.high),
    iOS: DarwinNotificationDetails(),
  );

  Future<void> _init() async {
    if (_ready) return;
    tzdata.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('Europe/Berlin'));
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@drawable/ic_notification'),
        iOS: DarwinInitializationSettings(
            requestAlertPermission: false,
            requestBadgePermission: false,
            requestSoundPermission: false),
      ),
    );
    _ready = true;
  }

  @override
  bool get supported => true;

  @override
  Future<bool> askPermission() async {
    await _init();
    final android = _plugin
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    final ios =
        _plugin.resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>();
    final ok = await android?.requestNotificationsPermission() ??
        await ios?.requestPermissions(alert: true, sound: true) ??
        false;
    return ok;
  }

  @override
  Future<void> reschedule(List<WalletDoc> docs, ReminderTexts texts) async {
    await _init();
    // Only the paper reminders: call reminders (ids from 900000) stay.
    for (final p in await _plugin.pendingNotificationRequests()) {
      if (p.id < 900000) await _plugin.cancel(id: p.id);
    }
    final now = DateTime.now();
    for (final d in docs) {
      final end = d.expiry;
      if (end == null) continue;
      for (final stage in reminderStages) {
        final at = DateTime(end.year, end.month, end.day - stage, reminderHour);
        if (!at.isAfter(now)) continue;
        await _plugin.zonedSchedule(
          id: reminderId(d.id, stage),
          scheduledDate: tz.TZDateTime.from(at, tz.local),
          notificationDetails: _details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          title: texts.title,
          body: texts.body(stage),
        );
      }
    }
  }

  @override
  Future<void> clear() async {
    await _init();
    await _plugin.cancelAll();
  }
}

final reminderSchedulerProvider = Provider<ReminderScheduler>((ref) =>
    kIsWeb || !(defaultTargetPlatform == TargetPlatform.android ||
            defaultTargetPlatform == TargetPlatform.iOS)
        ? NoReminders()
        : PhoneReminders());

/// The client's choice (on by default once asked).
final remindersOnProvider = NotifierProvider<RemindersOn, bool>(RemindersOn.new);

class RemindersOn extends Notifier<bool> {
  static const _key = 'wallet_reminders_v1';

  SharedPreferences get _prefs => ref.read(sharedPreferencesProvider);

  @override
  bool build() => ref.watch(sharedPreferencesProvider).getBool(_key) ?? false;

  Future<void> set(bool on) async {
    await _prefs.setBool(_key, on);
    state = on;
  }
}
