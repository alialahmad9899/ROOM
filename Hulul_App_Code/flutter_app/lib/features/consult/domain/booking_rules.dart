import '../data/booking.dart';

/// Consultation rules (owner decisions 2026-11-22). Pure Dart, so the
/// server can later enforce exactly the same rules.

/// Owner 2026-12-07: 15 min = 15 €, 30 min = 25 € (10 min removed).
const consultDurations = [15, 30];

/// Price in euro for a consultation length. 10 stays readable for old rows.
int priceFor(int minutes) => switch (minutes) {
      10 => 10,
      15 => 15,
      30 => 25,
      _ => throw ArgumentError('Unsupported duration $minutes'),
    };

/// Opening hours per mode (admin can change them later on the server).
/// Office 10:00-17:00, in-app calls 19:00-22:00, every day.
({int open, int close}) hoursFor(ConsultMode mode) => switch (mode) {
      ConsultMode.office => (open: 10, close: 17),
      ConsultMode.call => (open: 19, close: 22),
    };

/// Free start times on [day]. One calendar for both modes (same person).
/// Starts are packed from opening time in steps of the chosen length, plus
/// right after every existing booking, so no gaps are wasted.
List<DateTime> freeSlots({
  required DateTime day,
  required ConsultMode mode,
  required int minutes,
  required List<Booking> existing,
  required DateTime now,
}) {
  final h = hoursFor(mode);
  final open = DateTime(day.year, day.month, day.day, h.open);
  final close = DateTime(day.year, day.month, day.day, h.close);
  final length = Duration(minutes: minutes);
  final taken = existing.where((b) => b.status != BookingStatus.cancelled).toList();

  final candidates = <DateTime>{};
  for (var s = open; !s.add(length).isAfter(close); s = s.add(length)) {
    candidates.add(s);
  }
  for (final b in taken) {
    if (!b.end.isBefore(open) && b.end.isBefore(close)) candidates.add(b.end);
  }

  bool overlaps(DateTime s) {
    final e = s.add(length);
    return taken.any((b) => s.isBefore(b.end) && b.start.isBefore(e));
  }

  return candidates
      .where((s) => !s.add(length).isAfter(close))
      .where((s) => s.isAfter(now))
      .where((s) => !overlaps(s))
      .toList()
    ..sort();
}

/// Day choice (owner 2026-11-23): a strip of the next [consultStripDays]
/// days, plus "another date" up to 2 months ahead.
const consultStripDays = 14;

/// Last day a client may book: same day-of-month, 2 months after [now].
DateTime lastBookableDay(DateTime now) {
  final d = DateTime(now.year, now.month + 2, now.day);
  // e.g. 31 Dec + 2 months would roll into March; clamp to month end.
  return d.month == (now.month + 2 - 1) % 12 + 1 ? d : DateTime(d.year, d.month, 0);
}

/// True when [day] lies between today and [lastBookableDay] (inclusive).
bool isBookableDay(DateTime day, DateTime now) {
  final d = DateTime(day.year, day.month, day.day);
  final today = DateTime(now.year, now.month, now.day);
  return !d.isBefore(today) && !d.isAfter(lastBookableDay(today));
}

/// Years of experience shown on the consultant card (counted from 2019).
int experienceYears(DateTime now) => now.year - 2019;
