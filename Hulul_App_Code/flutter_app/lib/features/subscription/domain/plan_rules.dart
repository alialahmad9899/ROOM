/// Subscription prices (owner spec 2026-11-22, changed round 14 2026-12-04).
/// Pure Dart, so the server and Stripe later use exactly the same numbers.
///
/// Monthly: 50 € for the first person + 10 € for each family member; the
/// first payment covers the first 3 months (150 € for one person).
/// Yearly (owner round 18, 2026-12-08): 12 months paid at once, 40 € a
/// month for the first person + 8 € a month per member (= 20 % off), no
/// refund, then month by month.
/// Launch offer removed (owner 2026-12-04).
library;

enum Billing { monthly, yearly }

const basePrice = 50;
const memberPrice = 10;
const yearlyDiscountPercent = 20;
const yearlyBasePrice = 40;
const yearlyMemberPrice = 8;
const maxPeople = 10;

/// Price of one post handled, used only for the refund in the first months.
const postPrice = 15;

/// Owner 2026-12-01: booked consultations (office or call) are ALWAYS paid,
/// also for subscribers; chat + voice messages in the app are included.
// Owner round 9: no minute limit any more ("خذف ال ١٠ دقايق").

/// Fair use (owner round 9 + round 14): only posts dated after the start
/// are included. New matters per month: 10 for one person, 20 for a family;
/// more = a discounted price agreed first. The monthly plan runs at least
/// [minMonths] months (paid at once), then monthly.
const mattersPerPerson = 10;
const mattersPerFamily = 20;
const minMonths = 3;

int mattersCap(int people) => people <= 1 ? mattersPerPerson : mattersPerFamily;

int monthlyPrice(int people) {
  if (people < 1 || people > maxPeople) throw ArgumentError.value(people, 'people');
  return basePrice + memberPrice * (people - 1);
}

/// One person 480 €, family of 3: (40 + 2 x 8) x 12 = 672 €.
int yearlyPrice(int people) {
  if (people < 1 || people > maxPeople) throw ArgumentError.value(people, 'people');
  return (yearlyBasePrice + yearlyMemberPrice * (people - 1)) * 12;
}

/// What a yearly payer saves compared with 12 monthly payments.
int yearlySaving(int people) => monthlyPrice(people) * 12 - yearlyPrice(people);

/// The first payment: monthly = the first [minMonths] months at once.
int firstPayment(int people, Billing billing) => switch (billing) {
      Billing.yearly => yearlyPrice(people),
      Billing.monthly => monthlyPrice(people) * minMonths,
    };

/// Cancelled within the first [minMonths] months: everything paid comes
/// back minus the services used at their normal price (each consultation at
/// its price, each post [postPrice]). Never below 0.
int refundOnEarlyCancel({required int paid, required int consultEuros, required int posts}) {
  final r = paid - consultEuros - posts * postPrice;
  return r < 0 ? 0 : r;
}

/// New matters (requests) opened in the month of [now].
int mattersThisMonth(Iterable<DateTime> created, DateTime now) =>
    created.where((d) => d.year == now.year && d.month == now.month).length;

/// Date-only value (no time of day).
DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);

/// Last day of the month of [d].
DateTime _endOfMonth(DateTime d) => DateTime(d.year, d.month + 1, 0);

/// [d] plus one month, clamped to the end of a shorter month.
DateTime _plusOneMonth(DateTime d) {
  final last = DateTime(d.year, d.month + 2, 0).day;
  return DateTime(d.year, d.month + 1, d.day > last ? last : d.day);
}

/// §312k cancel button (2026-12-11): the day a cancellation pressed on
/// [now] takes effect, per AGB 8. Same rule as the SQL function
/// public.client_cancel_subscription (migration 0041).
///  - extraordinary: today.
///  - yearly: the later of the paid end and today + 1 month.
///  - monthly inside the first [minMonths] months (from [startedAt]): end
///    of the current month (the office handles the refund, AGB 8b).
///  - monthly afterwards: the end of the paid month ([paidUntil]), never
///    before today; without a paid date the end of the current month.
DateTime cancelEffectiveDate({
  required Billing billing,
  required DateTime now,
  DateTime? paidUntil,
  DateTime? startedAt,
  bool extraordinary = false,
}) {
  final today = _day(now);
  if (extraordinary) return today;
  final paid = paidUntil == null ? null : _day(paidUntil);
  if (billing == Billing.yearly) {
    final notice = _plusOneMonth(today);
    final base = paid ?? today;
    return base.isAfter(notice) ? base : notice;
  }
  final inMinimum = startedAt != null &&
      now.isBefore(DateTime(startedAt.year, startedAt.month + minMonths, startedAt.day,
          startedAt.hour, startedAt.minute));
  if (inMinimum) return _endOfMonth(today);
  final eff = paid ?? _endOfMonth(today);
  return eff.isBefore(today) ? today : eff;
}
