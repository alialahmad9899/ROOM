import 'package:flutter_test/flutter_test.dart';
import 'package:hulul/features/wallet/domain/reminder_rules.dart';

void main() {
  test('reminders: 6 months, 3 months, 1 month, 1 week, the day, at 9:00', () {
    final now = DateTime(2026, 11, 23, 12);
    final dates = reminderDates(DateTime(2027, 12, 31), now);
    expect(dates, [
      DateTime(2027, 7, 4, 9),
      DateTime(2027, 10, 2, 9),
      DateTime(2027, 12, 1, 9),
      DateTime(2027, 12, 24, 9),
      DateTime(2027, 12, 31, 9),
    ]);
  });

  test('past stages are skipped', () {
    final now = DateTime(2026, 11, 23, 12);
    // Ends in 20 days: only the 1-week and same-day reminders are left.
    expect(reminderDates(DateTime(2026, 12, 13), now),
        [DateTime(2026, 12, 6, 9), DateTime(2026, 12, 13, 9)]);
    expect(reminderDates(DateTime(2026, 11, 1), now), isEmpty);
  });

  test('ids are stable and different per stage', () {
    final ids = {for (final s in reminderStages) reminderId('doc-1', s)};
    expect(ids.length, reminderStages.length);
    expect(reminderId('doc-1', 30), reminderId('doc-1', 30));
    expect(ids.every((i) => i > 0 && i < 1 << 31), isTrue);
  });
}
