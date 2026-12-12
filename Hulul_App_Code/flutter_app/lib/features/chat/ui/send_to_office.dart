import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/berlin_time.dart' show berlinNow;
import '../../../core/format.dart';
import '../../../core/design/hulul_design.dart';
import '../../../l10n/app_localizations.dart';
import '../../consult/data/booking.dart';
import '../../consult/data/bookings_repository.dart';
import '../../consult/ui/booking_page.dart' show bookingThreadOpen;
import '../../consult/ui/consult_labels.dart';
import '../../documents/data/attachment.dart';
import '../../requests/data/requests_repository.dart';
import '../../requests/data/service_request.dart';
import '../../subscription/data/subscription_state.dart';
import '../data/chat_repository.dart';
import '../domain/appointment_mark.dart';

/// Where a client's paper goes (owner round 14): the general conversation
/// is for subscribers only. Everyone else sends INTO a request (an open one,
/// or a new one) or into a booking that is still open.
sealed class OfficeTarget {
  const OfficeTarget();
}

class ToRequest extends OfficeTarget {
  const ToRequest(this.requestId);
  final String requestId;
}

class ToBooking extends OfficeTarget {
  const ToBooking(this.bookingId);
  final String bookingId;
}

class ToNewRequest extends OfficeTarget {
  const ToNewRequest();
}

/// Pure choice for tests: with a known request, always that one; else null =
/// ask the client (new request / open request / booking). No general chat
/// any more, also not for subscribers (owner 2026-12-06).
OfficeTarget? directTarget({required bool subscriber, String? requestId}) {
  if (requestId != null) return ToRequest(requestId);
  return null;
}

/// Sends [text] + [files] to the office the right way. [requestId] = the
/// request it belongs to (e.g. the Vollmacht the office asked for there).
/// [newTitle] = title of a new request if the client picks that. Returns
/// false when the client closed the choice.
Future<bool> sendToOffice(
  BuildContext context,
  WidgetRef ref, {
  required String text,
  List<PickedFile> files = const [],
  String? requestId,
  required String newTitle,
  Agency agency = Agency.other,
  bool asNewRequest = false,
}) async {
  // Owner 2026-12-07: no general conversation. A paper without a request
  // (e.g. the general Vollmacht from أوراقي) becomes its own request.
  OfficeTarget? target = asNewRequest
      ? const ToNewRequest()
      : directTarget(subscriber: ref.read(isSubscriberProvider), requestId: requestId);
  if (target == null) {
    final requests = [
      for (final r in ref.read(requestsProvider).value ?? const <ServiceRequest>[])
        if (r.status != RequestStatus.done) r
    ];
    final now = berlinNow();
    final bookings = [
      for (final b in ref.read(bookingsProvider).value ?? const <Booking>[])
        if (bookingThreadOpen(b, now)) b
    ];
    if (!context.mounted) return false;
    target = await showModalBottomSheet<OfficeTarget>(
      context: context,
      useRootNavigator: true,
      showDragHandle: true,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (c) => _PickTarget(requests: requests, bookings: bookings),
    );
  }
  if (target == null) return false;
  switch (target) {
    case ToRequest(:final requestId):
      await ref.read(requestsProvider.notifier).addLine(requestId, by: EntryBy.client, text: text, files: files);
    case ToBooking(:final bookingId):
      await ref.read(chatProvider.notifier).send(forAppointment(bookingId, text), files: files);
    case ToNewRequest():
      await ref.read(requestsProvider.notifier).send(
          kind: RequestKind.other, title: newTitle, details: text, urgent: false, files: files, agency: agency);
  }
  return true;
}

class _PickTarget extends StatelessWidget {
  const _PickTarget({required this.requests, required this.bookings});
  final List<ServiceRequest> requests;
  final List<Booking> bookings;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return SafeArea(
      child: ListView(
        shrinkWrap: true,
        padding: const EdgeInsetsDirectional.fromSTEB(20, 3, 20, 22),
        children: [
          Text(
            t.sendWhereTitle,
            style: const TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w800,
              color: HululDesign.clientInk,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            t.sendWhereNote,
            style: const TextStyle(
              color: HululDesign.clientMuted,
              height: 1.5,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 16),
          Material(
            color: HululDesign.clientRaised,
            borderRadius: BorderRadius.circular(14),
            child: InkWell(
              key: const Key('send-new-request'),
              borderRadius: BorderRadius.circular(14),
              onTap: () => Navigator.pop(context, const ToNewRequest()),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: HululDesign.clientSurface,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      alignment: Alignment.center,
                      child: const Icon(
                        Icons.add_circle_outline_rounded,
                        color: HululDesign.clientPrimary,
                      ),
                    ),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Text(
                        t.sendWhereNew,
                        style: const TextStyle(
                          color: HululDesign.clientInk,
                          fontWeight: FontWeight.w800,
                          fontSize: 14,
                        ),
                      ),
                    ),
                    const Icon(
                      Icons.chevron_right_rounded,
                      color: HululDesign.clientMuted,
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (requests.isNotEmpty) ...[
            const SizedBox(height: 19),
            HululSectionHeading(
              title: t.chatToRequests,
              color: HululDesign.clientInk,
              mutedColor: HululDesign.clientMuted,
            ),
            for (final request in requests)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Material(
                  color: HululDesign.clientSurface,
                  borderRadius: BorderRadius.circular(14),
                  child: InkWell(
                    key: ValueKey('send-req-${request.id}'),
                    borderRadius: BorderRadius.circular(14),
                    onTap: () => Navigator.pop(context, ToRequest(request.id)),
                    child: Padding(
                      padding: const EdgeInsets.all(13),
                      child: Row(
                        children: [
                          Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              color: HululDesign.clientRaised,
                              borderRadius: BorderRadius.circular(11),
                            ),
                            alignment: Alignment.center,
                            child: const Icon(
                              Icons.folder_outlined,
                              color: HululDesign.clientPrimary,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              request.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: HululDesign.clientInk,
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                              ),
                            ),
                          ),
                          const Icon(
                            Icons.chevron_right_rounded,
                            color: HululDesign.clientMuted,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
          if (bookings.isNotEmpty) ...[
            const SizedBox(height: 12),
            HululSectionHeading(
              title: t.caseBooking,
              color: HululDesign.clientInk,
              mutedColor: HululDesign.clientMuted,
            ),
            for (final booking in bookings)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Material(
                  color: HululDesign.clientSurface,
                  borderRadius: BorderRadius.circular(14),
                  child: InkWell(
                    key: ValueKey('send-bk-${booking.id}'),
                    borderRadius: BorderRadius.circular(14),
                    onTap: () => Navigator.pop(context, ToBooking(booking.id)),
                    child: Padding(
                      padding: const EdgeInsets.all(13),
                      child: Row(
                        children: [
                          Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              color: HululDesign.clientRaised,
                              borderRadius: BorderRadius.circular(11),
                            ),
                            alignment: Alignment.center,
                            child: const Icon(
                              Icons.event_outlined,
                              color: HululDesign.clientPrimary,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              t.sendWhereBooking(
                                westernDigits('${dayLabel(context, booking.start)} ${hm(context, booking.start)}'),
                              ),
                              style: const TextStyle(
                                color: HululDesign.clientInk,
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                              ),
                            ),
                          ),
                          const Icon(
                            Icons.chevron_right_rounded,
                            color: HululDesign.clientMuted,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }
}
