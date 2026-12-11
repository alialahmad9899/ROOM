import 'dart:convert';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/berlin_time.dart';
import '../../auth/auth_repository.dart';
import '../../requests/data/requests_repository.dart' show officeTestModeProvider;
import '../../settings/locale_controller.dart';
import '../domain/booking_rules.dart';
import 'booking.dart';
import 'supabase_bookings_repository.dart';

/// Bookings storage. Today on the device (temporary); later the server
/// replaces this class and also checks the slot and the payment.
abstract interface class BookingsRepository {
  Future<List<Booking>> list();
  Future<Booking> book({
    required ConsultMode mode,
    required int minutes,
    required ConsultTopic topic,
    required DateTime start,
    PayMethod payMethod,
  });

  /// Office: confirm (paid / accepted) or cancel a booking. The server lets
  /// only staff change a booking (RLS staff_change).
  Future<void> setStatus(String id, BookingStatus status);

  /// Office: the client paid outside the app (office, bank transfer).
  Future<void> markPaid(String id);
}

class SlotTakenException implements Exception {}

class LocalBookingsRepository implements BookingsRepository {
  LocalBookingsRepository(this._prefs, {DateTime Function()? clock})
      : _clock = clock ?? berlinNow;

  static const _key = 'bookings_v1';
  final SharedPreferences _prefs;
  final DateTime Function() _clock;

  List<Booking> _read() {
    final raw = _prefs.getString(_key);
    if (raw == null) return [];
    return (jsonDecode(raw) as List)
        .map((e) => Booking.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<List<Booking>> list() async => _read()..sort((a, b) => a.start.compareTo(b.start));

  @override
  Future<Booking> book({
    required ConsultMode mode,
    required int minutes,
    required ConsultTopic topic,
    required DateTime start,
    PayMethod payMethod = PayMethod.online,
  }) async {
    final all = _read();
    if (!payMethodsFor(mode).contains(payMethod)) throw ArgumentError('remote = online only');
    final now = _clock();
    if (!isBookableDay(start, now)) throw SlotTakenException();
    // Same double-booking guard the server will run.
    final free = freeSlots(day: start, mode: mode, minutes: minutes, existing: all, now: now);
    if (!free.contains(start)) throw SlotTakenException();
    final b = Booking(
      id: '${now.microsecondsSinceEpoch}-${Random().nextInt(1 << 20)}',
      mode: mode,
      minutes: minutes,
      topic: topic,
      start: start,
      priceEuro: priceFor(minutes),
      createdAt: now,
      payMethod: payMethod,
      // Round 14 (owner): a free time confirms itself, like the server.
      status: BookingStatus.confirmed,
    );
    all.add(b);
    await _prefs.setString(_key, jsonEncode(all.map((e) => e.toJson()).toList()));
    return b;
  }

  @override
  Future<void> setStatus(String id, BookingStatus status) => _change(id, (b) => b.copyWith(status: status));

  @override
  Future<void> markPaid(String id) => _change(id, (b) => b.copyWith(paidAt: _clock()));

  Future<void> _change(String id, Booking Function(Booking) f) async {
    final all = [for (final b in _read()) b.id == id ? f(b) : b];
    await _prefs.setString(_key, jsonEncode(all.map((e) => e.toJson()).toList()));
  }
}

/// Signed in with a server: the account's bookings (staff with the office
/// view on: everyone's). Else on the device, as before.
final bookingsRepositoryProvider = Provider<BookingsRepository>((ref) {
  if (!ref.watch(serverSignedInProvider)) {
    return LocalBookingsRepository(ref.watch(sharedPreferencesProvider));
  }
  return SupabaseBookingsRepository(
      everyone: ref.watch(officeTestModeProvider) && ref.watch(isStaffProvider));
});

/// Times already taken on a day. Server: every client's (times only, no
/// names); device: this phone's bookings.
final busyDayProvider = FutureProvider.family<List<Booking>, DateTime>((ref, day) async {
  if (ref.watch(serverSignedInProvider)) return loadBusyDay(day);
  return ref.watch(bookingsProvider.future);
});

final bookingsProvider =
    AsyncNotifierProvider<BookingsController, List<Booking>>(BookingsController.new);

class BookingsController extends AsyncNotifier<List<Booking>> {
  @override
  Future<List<Booking>> build() => ref.watch(bookingsRepositoryProvider).list();

  Future<Booking> book({
    required ConsultMode mode,
    required int minutes,
    required ConsultTopic topic,
    required DateTime start,
    PayMethod payMethod = PayMethod.online,
  }) async {
    final repo = ref.read(bookingsRepositoryProvider);
    final b = await repo.book(
        mode: mode, minutes: minutes, topic: topic, start: start, payMethod: payMethod);
    state = AsyncData(await repo.list());
    ref.invalidate(busyDayProvider);
    return b;
  }

  Future<void> setStatus(String id, BookingStatus status) async {
    final repo = ref.read(bookingsRepositoryProvider);
    await repo.setStatus(id, status);
    state = AsyncData(await repo.list());
    ref.invalidate(busyDayProvider);
  }

  Future<void> markPaid(String id) async {
    final repo = ref.read(bookingsRepositoryProvider);
    await repo.markPaid(id);
    state = AsyncData(await repo.list());
  }
}
