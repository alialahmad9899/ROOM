import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/berlin_time.dart' show berlinNow;
import '../../../core/format.dart';
import '../../../core/theme/app_theme.dart';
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
    return ListView(shrinkWrap: true, padding: const EdgeInsets.fromLTRB(16, 0, 16, 16), children: [
      Text(t.sendWhereTitle, style: const TextStyle(fontSize: AppText.l, fontWeight: FontWeight.w800)),
      const SizedBox(height: 4),
      Text(t.sendWhereNote, style: const TextStyle(color: AppColors.muted, height: 1.4)),
      const SizedBox(height: 10),
      ListTile(
        key: const Key('send-new-request'),
        leading: const Icon(Icons.add_circle_outline, color: AppColors.primary),
        title: Text(t.sendWhereNew, style: const TextStyle(fontWeight: FontWeight.w700)),
        onTap: () => Navigator.pop(context, const ToNewRequest()),
      ),
      for (final r in requests)
        ListTile(
          key: ValueKey('send-req-${r.id}'),
          leading: const Icon(Icons.folder_outlined, color: AppColors.primary),
          title: Text(r.title, maxLines: 1, overflow: TextOverflow.ellipsis),
          onTap: () => Navigator.pop(context, ToRequest(r.id)),
        ),
      for (final b in bookings)
        ListTile(
          key: ValueKey('send-bk-${b.id}'),
          leading: const Icon(Icons.event_outlined, color: AppColors.primary),
          title: Text(t.sendWhereBooking(
              westernDigits('${dayLabel(context, b.start)} ${hm(context, b.start)}'))),
          onTap: () => Navigator.pop(context, ToBooking(b.id)),
        ),
    ]);
  }
}
