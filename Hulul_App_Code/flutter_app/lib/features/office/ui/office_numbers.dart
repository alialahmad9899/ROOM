import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/format.dart' show westernDigits;
import '../../../core/widgets/state_views.dart';
import '../../../l10n/app_localizations.dart';
import '../../consult/data/booking.dart';
import '../../consult/data/bookings_repository.dart';
import '../../directory/data/directory_marks.dart';
import '../../directory/data/directory_repository.dart';
import '../../directory/data/place.dart';
import '../../directory/ui/directory_screen.dart' show categoryLabel;
import '../../requests/data/requests_repository.dart';
import '../../requests/data/service_request.dart';
import '../../requests/domain/request_rules.dart';
import '../../../core/server_config.dart';
import '../../../core/design/hulul_design.dart';
import '../domain/office_reports.dart';
import 'office_reports_screens.dart' show waitText;
import 'staff_screen.dart' show isAdminRoleProvider;

/// Round 18 (owner point 11): the office's numbers on top of "اليوم", in
/// the admin app (also runs as a web page on the laptop, no paid hosting).
class OfficeNumbers {
  const OfficeNumbers({
    required this.openRequests,
    required this.newRequests,
    required this.newMessages,
    required this.clients,
    required this.paidThisMonthCents,
    required this.waitingPayment,
    required this.ratingsUp,
    required this.ratingsAll,
    required this.deletedByClient,
  });

  final int openRequests;
  final int newRequests;
  final int newMessages;
  final int clients;
  final int paidThisMonthCents;
  final int waitingPayment;
  final int ratingsUp;
  final int ratingsAll;
  final int deletedByClient;
}

/// Pure, for tests: what the dashboard counts.
OfficeNumbers countOffice(List<ServiceRequest> reqs, List<Booking> books, DateTime now,
    {Map<String, DateTime> seen = const {}}) {
  bool thisMonth(DateTime d) => d.year == now.year && d.month == now.month;
  final live = [for (final r in reqs) if (!r.deleted) r];
  var paid = 0;
  var waiting = 0;
  for (final r in live) {
    for (final e in r.entries) {
      if (e.by == EntryBy.offer && e.paidAt != null && thisMonth(e.paidAt!)) paid += e.amountCents ?? 0;
    }
    if (offerPending(r)) waiting++;
  }
  for (final b in books) {
    if (b.paidAt != null && thisMonth(b.paidAt!) && b.status != BookingStatus.cancelled) paid += b.priceEuro * 100;
    if (b.status == BookingStatus.awaitingPayment) waiting++;
  }
  final rated = [for (final r in reqs) if (r.rating != null) r.rating!];
  return OfficeNumbers(
    openRequests: live.where((r) => r.status != RequestStatus.done).length,
    newRequests: live.where((r) => turnOf(r) == Turn.fresh).length,
    newMessages: live.where((r) => hasNewMessage(r, office: true, onPhone: seen[r.id])).length,
    clients: {
      for (final r in reqs)
        if (r.clientId != null) r.clientId!,
      for (final b in books)
        if (b.userId != null) b.userId!,
    }.length,
    paidThisMonthCents: paid,
    waitingPayment: waiting,
    ratingsUp: rated.where((v) => v > 0).length,
    ratingsAll: rated.length,
    deletedByClient: reqs.where((r) => r.deleted).length,
  );
}

/// The tiles on top of "اليوم".
class OfficeNumbersPanel extends ConsumerWidget {
  const OfficeNumbersPanel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final n = countOffice(
      ref.watch(requestsProvider).value ?? const [],
      ref.watch(bookingsProvider).value ?? const [],
      DateTime.now(),
      seen: ref.watch(requestSeenProvider),
    );
    String num(int v) => westernDigits('$v');
    // Round 19: late work + first reply time (tap = the late list).
    final all = ref.watch(requestsProvider).value ?? const <ServiceRequest>[];
    final now = DateTime.now();
    final late = lateRequests(all, now).length;
    final avg = averageFirstReply(all, now);
    final money = !serverConfigured || ref.watch(isAdminRoleProvider);
    final tiles = <(String, String, IconData, String?)>[
      (t.lateCount, num(late), Icons.warning_amber_rounded, '/office-late'),
      (t.avgReply, avg == null ? '–' : westernDigits(waitText(t, avg)), Icons.timer_outlined, '/office-late'),
      (t.dashOpen, num(n.openRequests), Icons.folder_open_outlined, '/requests?f=working'),
      (t.dashNew, num(n.newRequests), Icons.fiber_new_outlined, '/requests?f=received'),
      (t.dashMessages, num(n.newMessages), Icons.mark_chat_unread_outlined, '/requests'),
      (t.dashClients, num(n.clients), Icons.people_outline, '/clients'),
      (t.dashPaid, westernDigits(euroText(n.paidThisMonthCents)), Icons.euro, null),
      (t.dashWaitPay, num(n.waitingPayment), Icons.hourglass_bottom, null),
      (
        t.dashRating,
        n.ratingsAll == 0 ? '–' : westernDigits('${(100 * n.ratingsUp / n.ratingsAll).round()}%'),
        Icons.thumb_up_alt_outlined,
        null
      ),
    ];
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      HululSectionHeading(
        title: t.dashTitle,
        color: HululDesign.officeInk,
        mutedColor: HululDesign.officeMuted,
      ),
      const SizedBox(height: 10),
      LayoutBuilder(builder: (context, c) {
        final cols = c.maxWidth > 900 ? 4 : (c.maxWidth > 520 ? 3 : 2);
        final w = (c.maxWidth - 8 * (cols - 1)) / cols;
        return Wrap(spacing: 8, runSpacing: 8, children: [
          for (final (label, value, icon, to) in tiles)
            SizedBox(
              width: w,
              child: Material(
                color: HululDesign.officeSurface,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: const BorderSide(color: HululDesign.officeLine),
                ),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: to == null
                      ? null
                      : () => to.startsWith('/office-') ? context.push(to) : context.go(to),
                  child: Padding(
                    padding: const EdgeInsets.all(11),
                    child: Row(
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: HululDesign.officeRaised,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          alignment: Alignment.center,
                          child: Icon(icon, color: HululDesign.officePrimary, size: 20),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: AlignmentDirectional.centerStart,
                                child: Text(
                                  value,
                                  maxLines: 1,
                                  style: const TextStyle(
                                    fontSize: 23,
                                    fontWeight: FontWeight.w800,
                                    color: HululDesign.officeInk,
                                  ),
                                ),
                              ),
                              Text(
                                label,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: HululDesign.officeMuted,
                                  height: 1.25,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ]);
      }),
      const SizedBox(height: 8),
      // Round 19 (owner): one tap to all clients; money for the admin.
      Wrap(spacing: 8, runSpacing: 8, children: [
        FilledButton.icon(
          key: const Key('dash-announce'),
          onPressed: () => context.push('/office-announce'),
          icon: const Icon(Icons.campaign_outlined),
          label: Text(t.annTitle),
        ),
        if (money)
          OutlinedButton.icon(
            key: const Key('dash-money'),
            onPressed: () => context.push('/office-money'),
            icon: const Icon(Icons.account_balance_wallet_outlined),
            label: Text(t.moneyTitle),
          ),
        OutlinedButton.icon(
          key: const Key('dash-directory'),
          onPressed: () => context.push('/office-directory'),
          icon: const Icon(Icons.fact_check_outlined),
          label: Text(t.dashDirectory),
        ),
      ]),
      const SizedBox(height: 16),
    ]);
  }
}

/// Admin: check directory entries by hand ("مؤكد من حلول", Arabic yes/no).
class DirectoryReviewScreen extends ConsumerStatefulWidget {
  const DirectoryReviewScreen({super.key});

  @override
  ConsumerState<DirectoryReviewScreen> createState() => _DirectoryReviewScreenState();
}

class _DirectoryReviewScreenState extends ConsumerState<DirectoryReviewScreen> {
  String _q = '';

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final places = ref.watch(placesProvider);
    final marks = ref.watch(directoryMarksProvider).value ?? const <String, DirectoryMark>{};
    final review = ref.watch(arabicReviewProvider).value ?? const <ArabicReviewRow>[];
    return Theme(
      data: Theme.of(context).copyWith(
        scaffoldBackgroundColor: HululDesign.officeCanvas,
        inputDecorationTheme: const InputDecorationTheme(
          filled: true,
          fillColor: HululDesign.officeSurface,
          contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.all(Radius.circular(12)),
            borderSide: BorderSide(color: HululDesign.officeLine),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.all(Radius.circular(12)),
            borderSide: BorderSide(color: HululDesign.officeLine),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.all(Radius.circular(12)),
            borderSide: BorderSide(color: HululDesign.officePrimary, width: 1.5),
          ),
        ),
      ),
      child: Scaffold(
      backgroundColor: HululDesign.officeCanvas,
      appBar: AppBar(
        title: Text(t.dashDirectory, style: const TextStyle(
          color: HululDesign.officeInk, fontWeight: FontWeight.w800,
        )),
        backgroundColor: HululDesign.officeCanvas,
        foregroundColor: HululDesign.officeInk,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
      ),
      body: places.when(
        loading: () => const LoadingView(),
        error: (_, _) => ErrorView(onRetry: () => ref.invalidate(placesProvider)),
        data: (all) {
          final byId = {for (final p in all) p.id: p};
          final q = _q.trim();
          final hits = q.length < 2 ? const <Place>[] : all.where((p) => p.matches(q)).take(40).toList();
          final checked = [for (final m in marks.values) if (byId[m.placeId] != null) byId[m.placeId]!];
          return ListView(
            padding: const EdgeInsetsDirectional.fromSTEB(16, 10, 16, 28),
            children: [
            HululPanel(
              color: HululDesign.officeRaised,
              borderColor: HululDesign.officeRaised,
              padding: const EdgeInsets.all(14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.fact_check_outlined, color: HululDesign.officePrimary, size: 20),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Text(
                      t.dirReviewHint,
                      style: const TextStyle(
                        color: HululDesign.officeInk,
                        height: 1.45,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              key: const Key('dir-review-search'),
              decoration: InputDecoration(prefixIcon: const Icon(Icons.search), hintText: t.dirReviewSearch),
              onChanged: (v) => setState(() => _q = v),
            ),
            const SizedBox(height: 8),
            for (final p in hits) _MarkTile(place: p, mark: marks[p.id]),
            if (review.isNotEmpty) ...[
              const SizedBox(height: 16),
              HululSectionHeading(title: t.dirReviewArabic, color: HululDesign.officeInk),
              const SizedBox(height: 4),
              Text(t.dirReviewArabicSub, style: const TextStyle(fontSize: 12, color: HululDesign.officeMuted)),
              const SizedBox(height: 6),
              for (final r in review)
                if (byId[r.id] != null) _MarkTile(place: byId[r.id]!, mark: marks[r.id], web: r.web),
            ],
            if (checked.isNotEmpty) ...[
              const SizedBox(height: 16),
              HululSectionHeading(
                title: t.dirReviewDone(westernDigits('${checked.length}')),
                color: HululDesign.officeInk,
              ),
              const SizedBox(height: 6),
              for (final p in checked) _MarkTile(place: p, mark: marks[p.id]),
            ],
          ]);
        },
      ),
      ),
    );
  }
}

class _MarkTile extends ConsumerWidget {
  const _MarkTile({required this.place, this.mark, this.web});

  final Place place;
  final DirectoryMark? mark;
  final String? web;

  Future<void> _save(WidgetRef ref, BuildContext context, DirectoryMark m) async {
    final t = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(directoryMarksRepositoryProvider).save(m);
      ref.invalidate(directoryMarksProvider);
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(t.dirReviewFailed)));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final m = mark ?? DirectoryMark(placeId: place.id);
    final site = web ?? place.website;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: HululPanel(
        color: HululDesign.officeSurface,
        borderColor: HululDesign.officeLine,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(place.name, style: const TextStyle(fontWeight: FontWeight.w700)),
          Text('${categoryLabel(t, place.category)} · ${place.address}',
              style: const TextStyle(fontSize: 12, color: HululDesign.officeMuted)),
          if (site.isNotEmpty)
            TextButton.icon(
              style: TextButton.styleFrom(padding: EdgeInsets.zero, visualDensity: VisualDensity.compact),
              onPressed: () => launchUrl(Uri.parse(site), mode: LaunchMode.externalApplication),
              icon: const Icon(Icons.open_in_new, size: 16),
              label: Text(site, maxLines: 1, overflow: TextOverflow.ellipsis, textDirection: TextDirection.ltr),
            ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _OfficeChoice(
                key: ValueKey('mark-ok-${place.id}'),
                icon: Icons.verified_outlined,
                label: t.dirHululOk,
                selected: m.hululOk,
                onTap: () => _save(ref, context, m.copyWith(hululOk: !m.hululOk)),
              ),
              _OfficeChoice(
                key: ValueKey('mark-ar-yes-${place.id}'),
                icon: Icons.check_circle_outline,
                label: t.dirArabicYes,
                selected: m.arabic == true,
                onTap: () => _save(
                  ref,
                  context,
                  m.copyWith(arabic: () => m.arabic == true ? null : true),
                ),
              ),
              _OfficeChoice(
                key: ValueKey('mark-ar-no-${place.id}'),
                icon: Icons.cancel_outlined,
                label: t.dirArabicNo,
                selected: m.arabic == false,
                onTap: () => _save(
                  ref,
                  context,
                  m.copyWith(arabic: () => m.arabic == false ? null : false),
                ),
              ),
            ],
          ),
        ]),
      ),
    );
  }
}

/// Small stateful option for directory quality marks, using the admin palette.
class _OfficeChoice extends StatelessWidget {
  const _OfficeChoice({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => Material(
        color: selected ? HululDesign.officeRaised : HululDesign.officeSurface,
        shape: StadiumBorder(
          side: BorderSide(
            color: selected ? HululDesign.officePrimary : HululDesign.officeLine,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              if (icon != null) ...[
                Icon(icon, size: 17,
                    color: selected ? HululDesign.officePrimary : HululDesign.officeMuted),
                const SizedBox(width: 6),
              ],
              Text(
                label,
                style: TextStyle(
                  color: selected ? HululDesign.officePrimaryDeep : HululDesign.officeInk,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (selected) ...[
                const SizedBox(width: 6),
                const Icon(Icons.check, size: 15, color: HululDesign.officePrimary),
              ],
            ]),
          ),
        ),
      );
}
