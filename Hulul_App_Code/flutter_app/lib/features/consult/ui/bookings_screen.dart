import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hulul/core/app_flavor.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/berlin_time.dart' show berlinNow;
import '../../../core/router/app_router.dart' show SettingsIconButton;
import '../../../core/server_config.dart' show paymentsLive;
import '../../../core/theme/app_theme.dart';
import '../../../core/design/hulul_design.dart';
import '../../../core/widgets/state_views.dart';
import '../../../core/widgets/choice_pill.dart';
import '../../../l10n/app_localizations.dart';
import '../../arrange/data/appointment_request.dart';
import '../../arrange/data/arrange_repository.dart';
import '../../office/ui/clients_screen.dart' show officeClientsProvider;
import '../../requests/data/requests_repository.dart' show officeTestModeProvider;
import '../../requests/ui/requests_screen.dart' show ArrangeCard;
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
    final canvas = office ? HululDesign.officeCanvas : HululDesign.clientCanvas;
    final ink = office ? HululDesign.officeInk : HululDesign.clientInk;

    return Scaffold(
      backgroundColor: canvas,
      appBar: AppBar(
        backgroundColor: canvas,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: Text(
          office ? t.navBookingsOffice : t.navBookings,
          style: TextStyle(color: ink, fontWeight: FontWeight.w800),
        ),
        actions: [if (isAdminApp) const SettingsIconButton()],
      ),
      body: bookings.when(
        loading: () => const LoadingView(),
        error: (_, _) => ErrorView(
          onRetry: () => ref.invalidate(bookingsProvider),
        ),
        data: (all) {
          final now = berlinNow();
          final sorted = [...all]
            ..sort((a, b) => a.start.compareTo(b.start));
          final List<Booking> shown;
          final List<Booking> past;

          if (office) {
            shown = [
              for (final booking in sorted)
                if (switch (_f) {
                  BookingFilter.today =>
                    booking.status != BookingStatus.cancelled &&
                        _sameDay(booking.start, now),
                  BookingFilter.upcoming => bookingUpcoming(booking, now),
                  BookingFilter.past => !bookingUpcoming(booking, now),
                  BookingFilter.unpaid => bookingWaitsPayment(booking),
                })
                  booking,
            ];
            past = const [];
          } else {
            shown = [
              for (final booking in sorted)
                if (bookingUpcoming(booking, now)) booking,
            ];
            past = [
              for (final booking in sorted.reversed)
                if (!bookingUpcoming(booking, now)) booking,
            ];
          }

          final openArranged = [
            for (final item in arranged)
              if (!office ||
                  item.status == ArrangeStatus.searching ||
                  item.status == ArrangeStatus.waitingForDocuments)
                item,
          ];

          return RefreshIndicator(
            onRefresh: () async {
              ref
                ..invalidate(bookingsProvider)
                ..invalidate(arrangeProvider);
            },
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsetsDirectional.fromSTEB(16, 10, 16, 28),
              children: [
                if (!office) ...[
                  _StartRow(t: t),
                  const SizedBox(height: 20),
                ] else ...[
                  Wrap(
                    spacing: 7,
                    runSpacing: 7,
                    children: [
                      for (final filter in const [
                        BookingFilter.today,
                        BookingFilter.upcoming,
                        BookingFilter.past,
                      ])
                        ChoicePill(
                          key: ValueKey('bf-${filter.name}'),
                          label: switch (filter) {
                            BookingFilter.today => t.bfToday,
                            BookingFilter.upcoming => t.bfUpcoming,
                            _ => t.bfPast,
                          },
                          selected: _f == filter,
                          onTap: () => setState(() => _f = filter),
                        ),
                    ],
                  ),
                  if (sorted.any(bookingWaitsPayment)) ...[
                    const SizedBox(height: 12),
                    HululPanel(
                      key: const Key('bf-unpaid'),
                      padding: const EdgeInsets.all(13),
                      color: _f == BookingFilter.unpaid
                          ? HululDesign.officeRaised
                          : HululDesign.officeWarningBg,
                      borderColor: _f == BookingFilter.unpaid
                          ? HululDesign.officePrimary
                          : HululDesign.officeWarningBg,
                      onTap: () => setState(
                        () => _f = _f == BookingFilter.unpaid
                            ? BookingFilter.upcoming
                            : BookingFilter.unpaid,
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.payments_outlined,
                            color: HululDesign.officeWarning,
                            size: 21,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              t.unpaidBanner(
                                sorted.where(bookingWaitsPayment).length,
                              ),
                              style: const TextStyle(
                                color: HululDesign.officeInk,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const Icon(
                            Icons.chevron_right,
                            color: HululDesign.officeMuted,
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 19),
                ],

                HululSectionHeading(
                  title: office ? t.officeBookings : t.bookUpcoming,
                  color: ink,
                  trailing: HululStatusTag(
                    label: '${shown.length}',
                    foreground: office
                        ? HululDesign.officePrimary
                        : HululDesign.clientPrimary,
                    background: office
                        ? HululDesign.officeRaised
                        : HululDesign.clientRaised,
                  ),
                ),
                if (shown.isEmpty)
                  HululPanel(
                    color: office
                        ? HululDesign.officeSurface
                        : HululDesign.clientSurface,
                    borderColor: office
                        ? HululDesign.officeLine
                        : HululDesign.clientLine,
                    child: Row(
                      children: [
                        Icon(
                          Icons.event_busy_outlined,
                          color: office
                              ? HululDesign.officeMuted
                              : HululDesign.clientMuted,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            t.bookNone,
                            style: TextStyle(
                              color: office
                                  ? HululDesign.officeMuted
                                  : HululDesign.clientMuted,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                for (final booking in shown) ...[
                  BookingCard(booking: booking, office: office),
                  const SizedBox(height: 9),
                ],
                if (openArranged.isNotEmpty) ...[
                  const SizedBox(height: 17),
                  HululSectionHeading(
                    title: office ? t.officeArrange : t.myArranged,
                    color: ink,
                  ),
                  for (final item in openArranged) ...[
                    HululPanel(
                      key: ValueKey('arranged-${item.id}'),
                      padding: EdgeInsets.zero,
                      color: office
                          ? HululDesign.officeSurface
                          : HululDesign.clientSurface,
                      borderColor: office
                          ? HululDesign.officeLine
                          : HululDesign.clientLine,
                      onTap: () => context.push('/arranged/${item.id}'),
                      child: ArrangeCard(request: item, office: office),
                    ),
                    const SizedBox(height: 9),
                  ],
                ],
                if (past.isNotEmpty) ...[
                  const SizedBox(height: 18),
                  HululSectionHeading(
                    title: t.bookPast,
                    color: HululDesign.clientInk,
                  ),
                  for (final booking in past) ...[
                    BookingCard(booking: booking, office: false),
                    const SizedBox(height: 9),
                  ],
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
          style: FilledButton.styleFrom(
            backgroundColor: HululDesign.clientPrimary,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(13),
            ),
          ),
          onPressed: () => context.push('/consult'),
          icon: const Icon(Icons.headset_mic_outlined),
          label: Text(
            t.bookNewConsult,
            textAlign: TextAlign.center,
            style: const TextStyle(fontWeight: FontWeight.w800),
          ),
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
    final booking = this.booking;
    final waiting = bookingWaitsPayment(booking);
    final cancelled = booking.status == BookingStatus.cancelled;
    String? name;

    if (office && booking.userId != null) {
      name = ref
              .watch(officeClientsProvider)
              .where((client) => client.id == booking.userId)
              .firstOrNull
              ?.name ??
          booking.clientName;
    }

    final primary =
        office ? HululDesign.officePrimary : HululDesign.clientPrimary;
    final ink = office ? HululDesign.officeInk : HululDesign.clientInk;
    final muted = office ? HululDesign.officeMuted : HululDesign.clientMuted;
    final raised =
        office ? HululDesign.officeRaised : HululDesign.clientRaised;
    final line = office ? HululDesign.officeLine : HululDesign.clientLine;

    return HululPanel(
      padding: EdgeInsets.zero,
      color: office ? HululDesign.officeSurface : HululDesign.clientSurface,
      borderColor: line,
      child: InkWell(
        key: ValueKey('booking-${booking.id}'),
        onTap: () => context.push('/booking/${booking.id}'),
        borderRadius: BorderRadius.circular(HululDesign.radiusMedium),
        child: Padding(
          padding: const EdgeInsets.all(13),
          child: Row(
            children: [
              Container(
                width: 67,
                padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 5),
                decoration: BoxDecoration(
                  color: cancelled ? raised : (office ? raised : const Color(0xFFE3ECE5)),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  children: [
                    Text(
                      hm(context, booking.start),
                      style: TextStyle(
                        color: cancelled ? muted : primary,
                        fontWeight: FontWeight.w800,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      t.minutes(booking.minutes),
                      style: TextStyle(
                        color: muted,
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (name != null && name.isNotEmpty) ...[
                      Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: primary,
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 3),
                    ],
                    Text(
                      topicLabel(t, booking.topic),
                      style: TextStyle(
                        color: ink,
                        fontWeight: FontWeight.w800,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${dayLabel(context, booking.start)} · ${modeLabel(t, booking.mode)}',
                      style: TextStyle(
                        color: muted,
                        fontSize: 11,
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: 7),
                    HululStatusTag(
                      label: bookingStatusText(t, booking),
                      foreground: cancelled
                          ? muted
                          : waiting
                              ? (office
                                  ? HululDesign.officeWarning
                                  : HululDesign.clientWarning)
                              : (office
                                  ? HululDesign.officeSuccess
                                  : HululDesign.clientSuccess),
                      background: cancelled
                          ? raised
                          : waiting
                              ? (office
                                  ? HululDesign.officeWarningBg
                                  : HululDesign.clientWarningBg)
                              : (office
                                  ? HululDesign.officeSuccessBg
                                  : HululDesign.clientSuccessBg),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 5),
              Icon(
                Directionality.of(context) == TextDirection.rtl
                    ? Icons.chevron_left
                    : Icons.chevron_right,
                color: muted,
                size: 20,
              ),
            ],
          ),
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
