import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/format.dart';
import '../../../core/design/hulul_design.dart';
import '../../../l10n/app_localizations.dart';
import '../../arrange/data/arrange_repository.dart';
import '../../arrange/ui/arrange_labels.dart';
import '../../consult/data/booking.dart';
import '../../consult/data/bookings_repository.dart';
import '../../consult/ui/consult_labels.dart';
import '../../requests/data/requests_repository.dart';
import '../../requests/data/service_request.dart';
import '../../requests/domain/request_rules.dart' show withoutMarks;
import '../../requests/ui/request_widgets.dart' show agencyLabel, stepLabelFor;

/// Owner 2026-12-01: ONE conversation per client with everything in it.
/// Requests, their updates (status, price offers, office replies) and
/// bookings appear as cards between the messages, at their own time, so
/// both sides see what was done. Internal office notes never appear.
class CaseEvent {
  const CaseEvent({
    required this.at,
    required this.icon,
    required this.title,
    required this.sub,
    required this.route,
    this.highlight = false,
  });
  final DateTime at;
  final IconData icon;
  final String title;
  final String sub;
  final String route;

  /// Waiting for the client (an unanswered price offer).
  final bool highlight;
}

/// [clientId] null = the signed-in client's own file; else that client (office).
List<CaseEvent> caseEvents(WidgetRef ref, AppLocalizations t, {String? clientId}) {
  final out = <CaseEvent>[];
  final office = clientId != null;
  for (final r in ref.watch(requestsProvider).value ?? const <ServiceRequest>[]) {
    if (office && r.clientId != clientId) continue;
    final route = '/request/${r.id}';
    final type = agencyLabel(t, r.agency);
    final name = r.title.isEmpty ? type : r.title;
    final law = r.kind == RequestKind.lawyerCase;
    out.add(CaseEvent(
      at: r.createdAt,
      icon: law ? Icons.gavel_outlined : Icons.assignment_outlined,
      title: '${law ? t.kindLawyerCase : t.caseNewRequest}: $name',
      sub: '$type · ${stepLabelFor(t, r, r.status)}',
      route: route,
    ));
    for (final e in r.entries) {
      switch (e.by) {
        case EntryBy.offer:
          out.add(CaseEvent(
            at: e.at,
            icon: Icons.request_quote_outlined,
            title: '${t.offerTitle}: ${e.amountCents == null ? '' : euroText(e.amountCents!)}',
            sub: e.paidAt != null
                ? t.casePaid
                : e.answer == null
                    ? t.caseOfferWaiting
                    : t.caseOfferAnswered,
            route: route,
            highlight: e.answer == null && e.paidAt == null && !office,
          ));
        case EntryBy.status when e.status != null:
          out.add(CaseEvent(
            at: e.at,
            icon: Icons.published_with_changes,
            title: '${t.caseStatusChanged}: ${stepLabelFor(t, r, e.status!)}',
            sub: name,
            route: route,
          ));
        case EntryBy.office:
          out.add(CaseEvent(
            at: e.at,
            icon: Icons.reply_outlined,
            title: t.caseOfficeReply,
            sub: withoutMarks(e.text).isEmpty ? name : withoutMarks(e.text),
            route: route,
          ));
        default:
          break; // client lines are in the request; notes are internal
      }
    }
  }
  for (final b in ref.watch(bookingsProvider).value ?? const <Booking>[]) {
    if (office && b.userId != clientId) continue;
    out.add(CaseEvent(
      at: b.createdAt,
      icon: b.mode == ConsultMode.call ? Icons.call_outlined : Icons.storefront_outlined,
      title: '${t.caseBooking}: ${modeLabel(t, b.mode)} · ${t.minutes(b.minutes)}',
      sub: '${westernDigits('${b.start.day}.${b.start.month}.')} ${hmPlain(b.start)} · ${bookingStatusText(t, b)}',
      route: '/booking/${b.id}',
    ));
  }
  if (!office) {
    for (final a in ref.watch(arrangeProvider).value ?? const []) {
      out.add(CaseEvent(
        at: a.createdAt,
        icon: Icons.event_available_outlined,
        title: '${t.caseArrange}: ${categoryLabel(t, a.category)}',
        sub: arrangeStatusLabel(t, a.status),
        route: '/arranged/${a.id}',
      ));
    }
  }
  return out;
}

String hmPlain(DateTime d) =>
    westernDigits('${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}');

class CaseEventCard extends StatelessWidget {
  const CaseEventCard({super.key, required this.event});
  final CaseEvent event;

  @override
  Widget build(BuildContext context) {
    final event = this.event;
    final accent = event.highlight ? HululDesign.clientPrimary : HululDesign.clientMuted;
    final dateText = hmPlain(event.at);
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(20, 5, 20, 5),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          key: ValueKey('case-event-${event.route}-${event.at.microsecondsSinceEpoch}'),
          borderRadius: BorderRadius.circular(HululDesign.radiusLarge),
          onTap: () => context.push(event.route),
          child: HululPanel(
            color: event.highlight ? HululDesign.clientRaised : HululDesign.clientSurface,
            borderColor: event.highlight ? HululDesign.clientPrimary : HululDesign.clientLine,
            radius: HululDesign.radiusLarge,
            padding: const EdgeInsetsDirectional.fromSTEB(13, 12, 12, 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  width: 41,
                  height: 41,
                  decoration: BoxDecoration(
                    color: event.highlight ? HululDesign.clientSurface : HululDesign.clientRaised,
                    borderRadius: BorderRadius.circular(13),
                  ),
                  alignment: Alignment.center,
                  child: Icon(event.icon, size: 20, color: accent),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        event.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: HululDesign.clientInk,
                          fontWeight: FontWeight.w800,
                          fontSize: 13,
                          height: 1.35,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        event.sub,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: HululDesign.clientMuted,
                          fontSize: 11,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      dateText,
                      style: const TextStyle(
                        color: HululDesign.clientMuted,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                    const SizedBox(height: 3),
                    Icon(
                      Directionality.of(context) == TextDirection.rtl
                          ? Icons.chevron_left_rounded
                          : Icons.chevron_right_rounded,
                      size: 18,
                      color: HululDesign.clientMuted,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
