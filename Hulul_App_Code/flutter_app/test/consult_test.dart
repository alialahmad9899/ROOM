import 'package:flutter_test/flutter_test.dart';
import 'package:hulul/features/consult/data/booking.dart';
import 'package:hulul/features/consult/data/bookings_repository.dart';
import 'package:hulul/features/consult/domain/booking_rules.dart';
import 'package:shared_preferences/shared_preferences.dart';

Booking _b(DateTime start, int minutes, {BookingStatus s = BookingStatus.confirmed}) => Booking(
    id: '$start', mode: ConsultMode.office, minutes: minutes, topic: ConsultTopic.sozial,
    start: start, priceEuro: priceFor(minutes), createdAt: start, status: s);

void main() {
  final day = DateTime(2026, 12, 1);
  final early = DateTime(2026, 11, 30);

  test('prices', () {
    expect(priceFor(10), 10);
    expect(priceFor(30), 25);
  });

  test('office 10-17 in 30-min steps, calls 19-22', () {
    final office = freeSlots(day: day, mode: ConsultMode.office, minutes: 30, existing: [], now: early);
    expect(office.first, DateTime(2026, 12, 1, 10));
    expect(office.last, DateTime(2026, 12, 1, 16, 30));
    expect(office.length, 14);
    final call = freeSlots(day: day, mode: ConsultMode.call, minutes: 10, existing: [], now: early);
    expect(call.first, DateTime(2026, 12, 1, 19));
    expect(call.last, DateTime(2026, 12, 1, 21, 50));
  });

  test('no overlap, and a start right after an existing booking', () {
    final taken = [_b(DateTime(2026, 12, 1, 10), 10)];
    final s = freeSlots(day: day, mode: ConsultMode.office, minutes: 30, existing: taken, now: early);
    expect(s.contains(DateTime(2026, 12, 1, 10)), isFalse);
    expect(s.first, DateTime(2026, 12, 1, 10, 10));
    expect(s.contains(DateTime(2026, 12, 1, 10, 30)), isTrue);
  });

  test('cancelled bookings free the slot; past times are hidden', () {
    final taken = [_b(DateTime(2026, 12, 1, 10), 30, s: BookingStatus.cancelled)];
    final s = freeSlots(
        day: day, mode: ConsultMode.office, minutes: 30, existing: taken,
        now: DateTime(2026, 12, 1, 12, 5));
    expect(s.first, DateTime(2026, 12, 1, 12, 30));
  });

  test('repository refuses a double booking', () async {
    SharedPreferences.setMockInitialValues({});
    final repo = LocalBookingsRepository(await SharedPreferences.getInstance(), clock: () => early);
    final start = DateTime(2026, 12, 1, 11);
    final b = await repo.book(
        mode: ConsultMode.call == ConsultMode.office ? ConsultMode.call : ConsultMode.office,
        minutes: 30, topic: ConsultTopic.jc, start: start);
    expect(b.priceEuro, 25);
    // Round 14: a free slot confirms itself; payment is separate (paidAt).
    expect(b.status, BookingStatus.confirmed);
    expect(b.paid, isFalse);
    expect(() => repo.book(mode: ConsultMode.office, minutes: 10, topic: ConsultTopic.kg, start: start),
        throwsA(isA<SlotTakenException>()));
  });

  test('day choice: strip of 14 days, other date up to 2 months ahead', () {
    expect(consultStripDays, 14);
    final now = DateTime(2026, 11, 23, 15);
    expect(lastBookableDay(now), DateTime(2027, 1, 23));
    expect(lastBookableDay(DateTime(2026, 12, 31)), DateTime(2027, 2, 28));
    expect(isBookableDay(DateTime(2026, 11, 23), now), isTrue);
    expect(isBookableDay(DateTime(2027, 1, 23), now), isTrue);
    expect(isBookableDay(DateTime(2027, 1, 24), now), isFalse);
    expect(isBookableDay(DateTime(2026, 11, 22), now), isFalse);
  });

  test('call consultation is confirmed at once, still unpaid (round 14)', () async {
    SharedPreferences.setMockInitialValues({});
    final repo = LocalBookingsRepository(await SharedPreferences.getInstance(), clock: () => early);
    final b = await repo.book(
        mode: ConsultMode.call, minutes: 10, topic: ConsultTopic.jc, start: DateTime(2026, 12, 1, 19));
    expect(b.status, BookingStatus.confirmed);
    expect(b.paid, isFalse);
    expect(b.payMethod, PayMethod.online, reason: 'remote stays online (server constraint)');
    await repo.setStatus(b.id, BookingStatus.confirmed);
    final again = (await repo.list()).single;
    expect(again.status, BookingStatus.confirmed);
    expect(again.mode, ConsultMode.call);
    await repo.setStatus(b.id, BookingStatus.cancelled);
    expect((await repo.list()).single.status, BookingStatus.cancelled);
  });
}
