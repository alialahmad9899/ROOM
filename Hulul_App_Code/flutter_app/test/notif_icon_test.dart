// Notification small icon: every name the code asks for must exist as a file
// (2026-12-11: code asked for @mipmap/ic_launcher, which the admin app did not have).
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  const res = 'android/app/src/main/res';
  const dirs = ['mdpi', 'hdpi', 'xhdpi', 'xxhdpi', 'xxxhdpi'];

  test('ic_notification exists in every density', () {
    for (final d in dirs) {
      expect(File('$res/drawable-$d/ic_notification.png').existsSync(), isTrue,
          reason: 'missing drawable-$d/ic_notification.png');
    }
  });

  test('all notification inits use @drawable/ic_notification', () {
    const files = [
      'lib/core/push.dart',
      'lib/features/call/data/call_reminders.dart',
      'lib/features/wallet/data/reminder_scheduler.dart',
    ];
    final re = RegExp(r"AndroidInitializationSettings\('([^']+)'\)");
    for (final f in files) {
      final hits = re.allMatches(File(f).readAsStringSync()).toList();
      expect(hits, isNotEmpty, reason: f);
      for (final m in hits) {
        expect(m.group(1), '@drawable/ic_notification', reason: f);
      }
    }
  });

  test('manifest points Firebase at the same icon + colour', () {
    final m = File('android/app/src/main/AndroidManifest.xml').readAsStringSync();
    expect(m, contains('com.google.firebase.messaging.default_notification_icon'));
    expect(m, contains('@drawable/ic_notification'));
    expect(m, contains('@color/hulul_notification_color'));
    expect(File('$res/values/colors.xml').readAsStringSync(),
        contains('hulul_notification_color'));
    expect(File('$res/raw/keep.xml').readAsStringSync(),
        contains('@drawable/ic_notification'));
  });
}
