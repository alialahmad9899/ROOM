import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hulul/core/app_flavor.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/berlin_time.dart' show berlinNow;
import '../../../core/router/app_router.dart' show SettingsIconButton;
import '../../../core/server_config.dart' show paymentsLive;
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/state_views.dart';
import '../../../core/widgets/choice_pill.dart';
import '../../../l10n/app_localizations.dart';
import '../../arrange/data/appointment_request.dart';
import '../../arrange/data/arrange_repository.dart';
import '../../office/ui/clients_screen.dart' show officeClientsProvider;
import '../../requests/data/requests_repository.dart' show officeTestModeProvider;
import '../../requests/ui/requests_screen.dart' show ArrangeCard;
import '../../requests/ui/request_widgets.dart' show Pill;
import '../data/booking.dart';
import '../data/bookings_repository.dart';
import 'consult_labels.dart';

/// Round 11 (owner 2026-12-02): "مواعيدي" / "المواعيد" is its own tab in
/// both apps; every booking opens its own page (it used to open the
/// booking form again).

bool _sameDay(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;

/// Still ahead (or its call is still running).
bool bookingUpcoming(Booking b, DateTime now) =>
    b.status != BookingStatus.cancelled && b.end.add(const Duration(minutes: 10)).isAfter(now);

/// Waiting for money: online when payments work, or at the office.
/// Round 14: a booking confirms itself; "waits for payment" = not paid yet
/// (online only while payments are live; at the office always).
bool bookingWaitsPayment(Booking b) =>
    b.status != BookingStatus.cancelled && !b.paid && (paymentsLive || b.payMethod == PayMethod.office);

/// Office filters (dashboard counters open the matching one).
enum BookingFilter { today, upcoming, past, unpaid }

class BookingsScreen extends ConsumerStatefulWidget {
  const BookingsScreen({super.key, this.filter});

  /// 'today' | 'upcoming' | 'unpaid' | 'all' (office); clients see all.
  final String? filter;

  @override
  ConsumerState<BookingsScreen> createState() => _BookingsScreenState();
}

class _BookingsScreenState extends ConsumerState<BookingsScreen> {
  late BookingFilter _f =
      BookingFilter.values.asNameMap()[widget.filter] ?? BookingFilter.upcoming;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final office = isAdminApp || ref.watch(officeTestModeProvider);
    final bookings = ref.watch(bookingsProvider);
    final arranged = ref.watch(arrangeProvider).value ?? const <AppointmentRequest>[];
    final h = Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800);
    return Scaffold(
      appBar: AppBar(
        title: Text(office ? t.navBookingsOffice : t.navBookings),
        actions: [if (isAdminApp) const SettingsIconButton()],
      ),
      body: bookings.when(
        loading: () => const LoadingView(),
        error: (_, _) => ErrorView(onRetry: () => ref.invalidate(bookingsProvider)),
        data: (all) {
          final now = berlinNow();
          final sorted = [...all]..sort((a, b) => a.start.compareTo(b.start));
          final List<Booking> shown;
          final List<Booking> past;
          if (office) {
            shown = [
              for (final b in sorted)
                if (switch (_f) {
                  BookingFilter.today => b.status != BookingStatus.cancelled && _sameDay(b.start, now),
                  BookingFilter.upcoming => bookingUpcoming(b, now),
                  BookingFilter.past => !bookingUpcoming(b, now),
                  BookingFilter.unpaid => bookingWaitsPayment(b),
                })
                  b
            ];
            past = const [];
          } else {
            shown = [for (final b in sorted) if (bookingUpcoming(b, now)) b];
            past = [for (final b in sorted.reversed) if (!bookingUpcoming(b, now)) b];
          }
          final openArranged = [
            for (final a in arranged)
              if (!office ||
                  a.status == ArrangeStatus.searching ||
                  a.status == ArrangeStatus.waitingForDocuments)
                a
          ];
          return RefreshIndicator(
            onRefresh: () async {
              ref
                ..invalidate(bookingsProvider)
                ..invalidate(arrangeProvider);
            },
            child: ListView(
              padding: const EdgeInsets.fromLTRB(AppSpace.m, AppSpace.m, AppSpace.m, 32),
              children: [
                if (!office) ...[
                  _StartRow(t: t),
                  const SizedBox(height: 18),
                ] else ...[
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final f in const [
                        BookingFilter.today,
                        BookingFilter.upcoming,
                        BookingFilter.past,
                      ])
                        ChoicePill(
                          key: ValueKey('bf-${f.name}'),
                          label: switch (f) {
                            BookingFilter.today => t.bfToday,
                            BookingFilter.upcoming => t.bfUpcoming,
                            _ => t.bfPast,
                          },
                          selected: _f == f,
                          onTap: () => setState(() => _f = f),
                        ),
                    ],
                  ),
                  if (sorted.any(bookingWaitsPayment)) ...[
                    const SizedBox(height: 10),
                    Material(
                      color: _f == BookingFilter.unpaid ? AppColors.softBlue : AppColors.warningSoft,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppRadius.tile),
                        side: BorderSide(
                          color: _f == BookingFilter.unpaid ? AppColors.primary : AppColors.warning.withValues(alpha: .22),
                        ),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: ListTile(
                        key: const Key('bf-unpaid'),
                        dense: true,
                        leading: Icon(
                          Icons.payments_outlined,
                          color: _f == BookingFilter.unpaid ? AppColors.primary : AppColors.warning,
                        ),
                        title: Text(
                          t.unpaidBanner(sorted.where(bookingWaitsPayment).length),
                          style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.ink),
                        ),
                        trailing: Icon(
                          Directionality.of(context) == TextDirection.rtl ? Icons.chevron_left : Icons.chevron_right,
                          color: AppColors.muted,
                        ),
                        onTap: () => setState(() => _f =
                            _f == BookingFilter.unpaid ? BookingFilter.upcoming : BookingFilter.unpaid),
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                ],
                Text(office ? t.officeBookings : t.bookUpcoming, style: h),
                const SizedBox(height: 8),
                if (shown.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Text(t.bookNone, style: const TextStyle(color: AppColors.muted)),
                  ),
                for (final b in shown) ...[BookingCard(booking: b, office: office), const SizedBox(height: 10)],
                if (openArranged.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Text(office ? t.officeArrange : t.myArranged, style: h),
                  const SizedBox(height: 8),
                  for (final a in openArranged) ...[
                    InkWell(
                      key: ValueKey('arranged-${a.id}'),
                      borderRadius: BorderRadius.circular(AppRadius.card),
                      onTap: () => context.push('/arranged/${a.id}'),
                      child: ArrangeCard(request: a, office: office),
                    ),
                    const SizedBox(height: 10),
                  ],
                ],
                if (past.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Text(t.bookPast, style: h),
                  const SizedBox(height: 8),
                  for (final b in past) ...[BookingCard(booking: b, office: office), const SizedBox(height: 10)],
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}

class _StartRow extends StatelessWidget {
  const _StartRow({required this.t});
  final AppLocalizations t;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: double.infinity,
        child: FilledButton.icon(
          key: const Key('bookings-consult'),
          onPressed: () => context.push('/consult'),
          icon: const Icon(Icons.headset_mic_outlined),
          label: Text(t.bookNewConsult, textAlign: TextAlign.center),
        ),
      );
}

/// One booking in a list: time block, topic, status. Tap = its page.
class BookingCard extends ConsumerWidget {
  const BookingCard({super.key, required this.booking, this.office = false});

  final Booking booking;
  final bool office;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final b = booking;
    final waiting = bookingWaitsPayment(b);
    final cancelled = b.status == BookingStatus.cancelled;
    String? name;
    if (office && b.userId != null) {
      name = ref.watch(officeClientsProvider).where((c) => c.id == b.userId).firstOrNull?.name ??
          b.clientName;
    }
    return AppCard(
      padding: EdgeInsets.zero,
      child: InkWell(
        key: ValueKey('booking-${b.id}'),
        onTap: () => context.push('/booking/${b.id}'),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(children: [
            Container(
              width: 68,
              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 5),
              decoration: BoxDecoration(
                color: cancelled ? AppColors.surface : AppColors.softBlue,
                borderRadius: BorderRadius.circular(AppRadius.tile),
                border: Border.all(color: AppColors.line),
              ),
              child: Column(children: [
                Text(
                  hm(context, b.start),
                  style: TextStyle(
                    color: cancelled ? AppColors.muted : AppColors.primaryStrong,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  t.minutes(b.minutes),
                  style: const TextStyle(color: AppColors.muted, fontSize: AppText.xs),
                ),
              ]),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                if (name != null && name.isNotEmpty)
                  Text(name, style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.primary)),
                Text(topicLabel(t, b.topic), style: const TextStyle(fontWeight: FontWeight.w700)),
                Text('${dayLabel(context, b.start)} · ${modeLabel(t, b.mode)}',
                    style: const TextStyle(color: AppColors.muted, fontSize: AppText.s)),
                const SizedBox(height: 6),
                Pill(
                  text: bookingStatusText(t, b),
                  bg: cancelled
                      ? AppColors.surface
                      : waiting
                          ? AppColors.warningSoft
                          : AppColors.okSoft,
                  fg: cancelled
                      ? AppColors.muted
                      : waiting
                          ? AppColors.warning
                          : AppColors.ok,
                ),
              ]),
            ),
            Icon(
              Directionality.of(context) == TextDirection.rtl ? Icons.chevron_left : Icons.chevron_right,
              color: AppColors.muted,
            ),
          ]),
        ),
      ),
    );
  }
}

/// "احجزلي موعد" request: its own page (it used to open the form again).
class ArrangedDetailScreen extends ConsumerWidget {
  const ArrangedDetailScreen({super.key, required this.id});
  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final office = isAdminApp || ref.watch(officeTestModeProvider);
    return Scaffold(
      appBar: AppBar(title: Text(t.serviceArrange)),
      body: ref.watch(arrangeProvider).when(
            loading: () => const LoadingView(),
            error: (_, _) => ErrorView(onRetry: () => ref.invalidate(arrangeProvider)),
            data: (list) {
              final a = list.where((e) => e.id == id).firstOrNull;
              if (a == null) return EmptyView(message: t.bookNotFound);
              return ListView(padding: const EdgeInsets.all(AppSpace.m), children: [
                // Full text on this page for both sides.
                ArrangeCard(request: a, office: true, showUpload: !office),
                const SizedBox(height: 14),
                Text(t.arrNextSteps, style: const TextStyle(color: AppColors.muted, height: 1.5)),
                const SizedBox(height: 10),
                if (!office)
                  OutlinedButton.icon(
                    key: const Key('arranged-ask'),
                    onPressed: () => context.push('/new-request'),
                    icon: const Icon(Icons.chat_bubble_outline),
                    label: Text(t.bookAskOffice),
                  ),
              ]);
            },
          ),
    );
  }
}
