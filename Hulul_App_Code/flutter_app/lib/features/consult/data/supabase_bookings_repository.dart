import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../../../core/berlin_time.dart';
import '../domain/booking_rules.dart';
import 'booking.dart';
import 'bookings_repository.dart';

/// Consultation bookings on the server (owner 2026-11-24). Times are Berlin
/// wall time in the app and UTC on the server. The database itself refuses a
/// double booking (exclusion constraint) and a wrong price.
class SupabaseBookingsRepository implements BookingsRepository {
  SupabaseBookingsRepository({this.everyone = false});

  /// Office board of a staff member: every client's bookings (RLS).
  final bool everyone;
  sb.SupabaseClient get _db => sb.Supabase.instance.client;

  String get _uid {
    final id = _db.auth.currentUser?.id;
    if (id == null) throw StateError('not signed in');
    return id;
  }

  static const _select =
      'id, user_id, mode, minutes, topic, starts_at, price_euro, status, pay_method, created_at, paid_at, '
      'profiles(name, phone)';

  @override
  Future<List<Booking>> list() async {
    var q = _db.from('bookings').select(_select);
    if (!everyone) q = q.eq('user_id', _uid);
    final rows = await q.order('starts_at', ascending: true);
    return [for (final r in rows) bookingFromRow(r)];
  }

  @override
  Future<void> setStatus(String id, BookingStatus status) =>
      _db.from('bookings').update({'status': status.name}).eq('id', id);

  @override
  Future<void> markPaid(String id) => _db
      .from('bookings')
      .update({'paid_at': DateTime.now().toUtc().toIso8601String(), 'payment_ref': 'office'})
      .eq('id', id);

  @override
  Future<Booking> book({
    required ConsultMode mode,
    required int minutes,
    required ConsultTopic topic,
    required DateTime start,
    PayMethod payMethod = PayMethod.online,
  }) async {
    if (!payMethodsFor(mode).contains(payMethod)) throw ArgumentError('remote = online only');
    try {
      final row = await _db
          .from('bookings')
          .insert({
            'user_id': _uid,
            'mode': mode.name,
            'minutes': minutes,
            'topic': topic.name,
            'starts_at': berlinWallToUtc(start).toIso8601String(),
            'price_euro': priceFor(minutes),
            'pay_method': payMethod.name,
          })
          .select(_select)
          .single();
      return bookingFromRow(row);
    } on sb.PostgrestException catch (e) {
      // 23P01 = the time was taken in the meantime (no_overlap).
      if (e.code == '23P01') throw SlotTakenException();
      rethrow;
    }
  }
}

Booking bookingFromRow(Map<String, dynamic> r) => Booking(
      id: r['id'] as String,
      mode: ConsultMode.values.asNameMap()[r['mode']] ?? ConsultMode.office,
      minutes: r['minutes'] as int,
      topic: ConsultTopic.values.asNameMap()[r['topic']] ?? ConsultTopic.other,
      start: toBerlinWall(DateTime.parse(r['starts_at'] as String)),
      priceEuro: r['price_euro'] as int,
      createdAt: DateTime.parse(r['created_at'] as String).toLocal(),
      status: BookingStatus.values.asNameMap()[r['status']] ?? BookingStatus.awaitingPayment,
      payMethod: PayMethod.values.asNameMap()[r['pay_method']] ?? PayMethod.online,
      userId: r['user_id'] as String?,
      clientName: (r['profiles'] as Map<String, dynamic>?)?['name'] as String? ?? '',
      clientPhone: (r['profiles'] as Map<String, dynamic>?)?['phone'] as String? ?? '',
      paidAt: r['paid_at'] == null ? null : DateTime.parse(r['paid_at'] as String).toLocal(),
    );

/// Taken times on one Berlin day, from every client but without names
/// (server function busy_slots). Shaped as bookings so the slot rules stay
/// the same.
Future<List<Booking>> loadBusyDay(DateTime day) async {
  final from = berlinWallToUtc(DateTime(day.year, day.month, day.day));
  final to = berlinWallToUtc(DateTime(day.year, day.month, day.day + 1));
  final rows = await sb.Supabase.instance.client.rpc('busy_slots',
      params: {'from_ts': from.toIso8601String(), 'to_ts': to.toIso8601String()}) as List;
  return [
    for (final r in rows)
      busyAsBooking(DateTime.parse(r['starts_at'] as String), DateTime.parse(r['ends_at'] as String)),
  ];
}

Booking busyAsBooking(DateTime startsUtc, DateTime endsUtc) {
  final start = toBerlinWall(startsUtc);
  return Booking(
    id: 'busy-${start.toIso8601String()}',
    mode: ConsultMode.office,
    minutes: endsUtc.difference(startsUtc).inMinutes,
    topic: ConsultTopic.other,
    start: start,
    priceEuro: 0,
    createdAt: start,
    status: BookingStatus.confirmed,
  );
}

/// Why online payment could not start.
enum PayStart { notReady, failed }

class PayStartException implements Exception {
  const PayStartException(this.kind);
  final PayStart kind;
}

/// Asks the server (Edge Function "checkout") for the Stripe page of one of
/// the client's own bookings. The price comes from the database.
Future<Uri> startOnlinePayment(String bookingId) => _checkout({'booking_id': bookingId});

/// Same for a price offer in a request (0019); the price comes from the line.
Future<Uri> startOfferPayment(String offerId) => _checkout({'offer_id': offerId});

Future<Uri> _checkout(Map<String, String> body) async {
  final sb.FunctionResponse r;
  try {
    r = await sb.Supabase.instance.client.functions.invoke('checkout', body: body);
  } on sb.FunctionException catch (e) {
    throw PayStartException(e.status == 503 ? PayStart.notReady : PayStart.failed);
  }
  final url = (r.data is Map) ? (r.data as Map)['url'] as String? : null;
  if (url == null || !url.startsWith('https://')) throw const PayStartException(PayStart.failed);
  return Uri.parse(url);
}
