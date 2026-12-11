/// Staged reminders before a paper ends (like the best wallet apps:
/// 6 months, 3 months, 1 month, 1 week, and on the day). Pure Dart.
library;

/// Days before the end date.
const reminderStages = [180, 90, 30, 7, 0];

/// Reminders go off at 9:00 local time.
const reminderHour = 9;

/// The reminder moments still in the future for a paper ending on [expiry].
List<DateTime> reminderDates(DateTime expiry, DateTime now) => [
      for (final d in reminderStages)
        DateTime(expiry.year, expiry.month, expiry.day - d, reminderHour),
    ].where((t) => t.isAfter(now)).toList();

/// Stable notification id per paper and stage (positive 31-bit int).
int reminderId(String docId, int stage) {
  var h = 0;
  for (final c in docId.codeUnits) {
    h = (h * 31 + c) & 0x3FFFFFF;
  }
  return h * 8 + reminderStages.indexOf(stage);
}
