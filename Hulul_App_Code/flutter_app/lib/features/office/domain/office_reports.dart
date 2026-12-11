import '../../consult/data/booking.dart';
import '../../requests/data/service_request.dart';
import '../../requests/domain/request_rules.dart';
import '../../subscription/data/subscription_state.dart' show Subscription;
import '../../subscription/domain/plan_rules.dart';

/// Round 19 (owner 2026-12-09): the admin dashboard, points 2 (late work)
/// and 3 (money). Pure functions over what the office app already loads,
/// so the numbers are always the same as the lists and need no server.

// ---- 2) late work ------------------------------------------------------------

/// A client waits for the office longer than this = late.
const lateAfter = Duration(hours: 24);

/// Since when the client waits for the office, or null when he does not
/// (done, deleted, the office wrote last, or the client must act).
DateTime? waitingSince(ServiceRequest r) {
  if (r.deleted || r.status == RequestStatus.done) return null;
  if (needsClient(r)) return null;
  DateTime? since = r.createdAt;
  for (final e in r.entries) {
    switch (e.by) {
      case EntryBy.office || EntryBy.offer:
        since = null; // answered; a later client line starts a new wait
      case EntryBy.client || EntryBy.answer:
        since ??= e.at;
      case EntryBy.note || EntryBy.status:
        break;
    }
  }
  return since;
}

/// Requests the office has left unanswered for more than [lateAfter],
/// longest wait first.
List<ServiceRequest> lateRequests(List<ServiceRequest> reqs, DateTime now) {
  final late = [
    for (final r in reqs)
      if (waitingSince(r) case final s? when now.difference(s) > lateAfter) r
  ];
  late.sort((a, b) => waitingSince(a)!.compareTo(waitingSince(b)!));
  return late;
}

/// Average time from a new request to the office's first line, over the
/// requests opened in the last [days] days that already got one. Null =
/// nothing to measure yet.
Duration? averageFirstReply(List<ServiceRequest> reqs, DateTime now, {int days = 30}) {
  final from = now.subtract(Duration(days: days));
  final waits = <Duration>[];
  for (final r in reqs) {
    if (r.createdAt.isBefore(from)) continue;
    final first = r.entries
        .where((e) => e.by == EntryBy.office || e.by == EntryBy.offer)
        .map((e) => e.at)
        .fold<DateTime?>(null, (a, b) => a == null || b.isBefore(a) ? b : a);
    if (first != null && !first.isBefore(r.createdAt)) waits.add(first.difference(r.createdAt));
  }
  if (waits.isEmpty) return null;
  final total = waits.fold<int>(0, (s, d) => s + d.inMinutes);
  return Duration(minutes: (total / waits.length).round());
}

/// Office lines per staff member in the month of [now] (name -> count),
/// most first. Lines without a name count under ''.
List<(String, int)> staffWork(List<ServiceRequest> reqs, DateTime now) {
  final n = <String, int>{};
  for (final r in reqs) {
    for (final e in r.entries) {
      if ((e.by == EntryBy.office || e.by == EntryBy.offer) && e.at.year == now.year && e.at.month == now.month) {
        n[e.staff.trim()] = (n[e.staff.trim()] ?? 0) + 1;
      }
    }
  }
  return [for (final e in n.entries) (e.key, e.value)]..sort((a, b) => b.$2.compareTo(a.$2));
}

// ---- 3) money ------------------------------------------------------------------

enum PaymentKind { service, consult }

/// One payment the app knows (service price paid online, consultation).
class PaymentRow {
  const PaymentRow({
    required this.at,
    required this.client,
    required this.what,
    required this.cents,
    required this.kind,
    required this.online,
  });

  final DateTime at;
  final String client;
  final String what;
  final int cents;
  final PaymentKind kind;
  final bool online;
}

/// Payments in the given month, oldest first. Subscriptions are paid
/// through Stripe outside the app's tables: they come from Stripe's own
/// report (the CSV says so in its last line).
List<PaymentRow> monthPayments(List<ServiceRequest> reqs, List<Booking> books, int year, int month) {
  bool inMonth(DateTime d) => d.year == year && d.month == month;
  final out = <PaymentRow>[
    for (final r in reqs)
      for (final e in r.entries)
        if (e.by == EntryBy.offer && e.paidAt != null && inMonth(e.paidAt!) && (e.amountCents ?? 0) > 0)
          PaymentRow(
              at: e.paidAt!,
              client: r.clientName,
              what: r.title,
              cents: e.amountCents!,
              kind: PaymentKind.service,
              online: true),
    for (final b in books)
      if (b.paidAt != null && inMonth(b.paidAt!) && b.status != BookingStatus.cancelled)
        PaymentRow(
            at: b.paidAt!,
            client: b.clientName,
            what: 'Beratung ${b.minutes} min',
            cents: b.priceEuro * 100,
            kind: PaymentKind.consult,
            online: b.payMethod == PayMethod.online),
  ];
  return out..sort((a, b) => a.at.compareTo(b.at));
}

/// For the tax adviser (German, ";" like German Excel, comma decimals).
String paymentsCsv(List<PaymentRow> rows, int year, int month) {
  String q(String v) => '"${v.replaceAll('"', '""')}"';
  String d(DateTime t) =>
      '${t.day.toString().padLeft(2, '0')}.${t.month.toString().padLeft(2, '0')}.${t.year}';
  String eur(int c) => '${c ~/ 100},${(c % 100).toString().padLeft(2, '0')}';
  final b = StringBuffer('Datum;Kunde;Leistung;Art;Zahlung;Betrag EUR\r\n');
  var sum = 0;
  for (final r in rows) {
    sum += r.cents;
    b.write([
      d(r.at),
      q(r.client),
      q(r.what),
      r.kind == PaymentKind.consult ? 'Beratung' : 'Dienstleistung',
      r.online ? 'online' : 'im Büro',
      eur(r.cents),
    ].join(';'));
    b.write('\r\n');
  }
  b.write(';;;;Summe;${eur(sum)}\r\n');
  b.write(q('Hulul – Monat ${month.toString().padLeft(2, '0')}/$year. Abos laufen über Stripe: '
      'Stripe-Bericht dazu nehmen.'));
  b.write('\r\n');
  return b.toString();
}

/// The subscriptions at a glance.
class SubscriptionSummary {
  const SubscriptionSummary({
    required this.active,
    required this.monthly,
    required this.yearly,
    required this.people,
    required this.ending,
    required this.unpaid,
    required this.monthlyIncomeEuro,
  });

  final int active;
  final int monthly;
  final int yearly;

  /// People covered by active plans (person + family members).
  final int people;

  /// Cancelled, still paid until a day in the future (they leave).
  final int ending;

  /// Signed up but not paid.
  final int unpaid;

  /// What the active plans bring per month (yearly / 12).
  final int monthlyIncomeEuro;
}

SubscriptionSummary summarizeSubscriptions(List<Subscription> subs, DateTime now) {
  var active = 0, monthly = 0, yearly = 0, people = 0, ending = 0, unpaid = 0, income = 0;
  for (final s in subs) {
    if (s.status == 'unpaid') {
      unpaid++;
      continue;
    }
    if (s.status == 'cancelled') {
      final u = s.paidUntil;
      if (u != null && !DateTime(u.year, u.month, u.day).isBefore(DateTime(now.year, now.month, now.day))) {
        ending++;
      }
      continue;
    }
    if (!s.activeOn(now)) {
      unpaid++; // paid time ran out
      continue;
    }
    active++;
    people += s.people;
    if (s.billing == Billing.yearly) {
      yearly++;
      income += (yearlyPrice(s.people) / 12).round();
    } else {
      monthly++;
      income += monthlyPrice(s.people);
    }
  }
  return SubscriptionSummary(
    active: active,
    monthly: monthly,
    yearly: yearly,
    people: people,
    ending: ending,
    unpaid: unpaid,
    monthlyIncomeEuro: income,
  );
}
