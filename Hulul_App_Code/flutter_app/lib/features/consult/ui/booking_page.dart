import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hulul/core/app_flavor.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/berlin_time.dart' show berlinNow;
import '../../../core/format.dart';
import '../../../core/design/hulul_design.dart';
import '../../../core/server_config.dart';
import '../../../core/widgets/state_views.dart';
import '../../../l10n/app_localizations.dart';
import '../../call/domain/call_rules.dart';
import '../../chat/data/client_thread.dart';
import '../../chat/domain/appointment_mark.dart';
import '../../chat/ui/chat_screen.dart' show CallLogTile, ChatBubble;
import '../../chat/ui/thread_composer.dart';
import '../../office/ui/clients_screen.dart' show officeClientsProvider;
import '../../requests/data/requests_repository.dart' show officeTestModeProvider;
import '../data/booking.dart';
import '../data/bookings_repository.dart';
import 'bookings_screen.dart' show bookingWaitsPayment;
import 'consult_labels.dart';
import 'pay_now.dart';

/// Where the appointment stands on the clock, in words.
String bookingCountdown(AppLocalizations t, Booking b, DateTime nowBerlin) {
  if (!nowBerlin.isBefore(b.end)) return t.countOver;
  if (callWindowOpen(b.start, b.end, nowBerlin)) {
    return t.countOpen(callClock(b.end.difference(nowBerlin)));
  }
  final left = b.start.difference(nowBerlin);
  return left.inHours >= 24
      ? t.countDays(left.inDays, left.inHours.remainder(24))
      : t.countIn(callClock(left));
}

/// One booking, complete (round 13, owner 2026-12-03): time with a live
/// countdown and the call button on top; below it a conversation just for
/// this appointment: photograph the letter, photo or file, voice, text.
/// The office sees the same, before and during the call.
class BookingDetailScreen extends ConsumerWidget {
  const BookingDetailScreen({super.key, required this.id});
  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final office = isAdminApp || ref.watch(officeTestModeProvider);
    final all = ref.watch(bookingsProvider);
    final b = all.value?.where((e) => e.id == id).firstOrNull;
    final canvas = office ? HululDesign.officeCanvas : HululDesign.clientCanvas;
    final ink = office ? HululDesign.officeInk : HululDesign.clientInk;
    return Scaffold(
      backgroundColor: canvas,
      appBar: AppBar(
        backgroundColor: canvas,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: Text(
          t.bookingTitle,
          style: TextStyle(color: ink, fontWeight: FontWeight.w800),
        ),
        actions: [if (b != null && b.status != BookingStatus.cancelled) _More(booking: b, office: office)],
      ),
      body: b != null
          ? _Body(booking: b, office: office)
          : all.isLoading
              ? const LoadingView()
              : all.hasError
                  ? ErrorView(onRetry: () => ref.invalidate(bookingsProvider))
                  : EmptyView(message: t.bookNotFound),
    );
  }
}

/// The rare actions: microphone test, client file, cancel.
class _More extends ConsumerWidget {
  const _More({required this.booking, required this.office});
  final Booking booking;
  final bool office;

  Future<void> _cancel(BuildContext context, WidgetRef ref) async {
    final t = AppLocalizations.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(t.officeBookingCancelAsk),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(t.cancel)),
          FilledButton(
              key: const Key('booking-cancel-ok'),
              onPressed: () => Navigator.pop(c, true),
              child: Text(t.officeBookingCancel)),
        ],
      ),
    );
    if (ok == true) {
      await ref.read(bookingsProvider.notifier).setStatus(booking.id, BookingStatus.cancelled);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final call = booking.mode == ConsultMode.call;
    if (!office && !call) return const SizedBox.shrink();
    return PopupMenuButton<String>(
      key: const Key('booking-more'),
      tooltip: t.bookingMore,
      onSelected: (v) {
        if (v == 'test') context.push('/call-test');
        if (v == 'cancel') _cancel(context, ref);
      },
      itemBuilder: (_) => [
        if (!office && call)
          PopupMenuItem(key: const Key('booking-test'), value: 'test', child: Text(t.callTestButton)),
        if (office)
          PopupMenuItem(
              key: const Key('booking-cancel'),
              value: 'cancel',
              child: Text(t.officeBookingCancel, style: const TextStyle(color: HululDesign.officeWarning))),
      ],
    );
  }
}

class _Body extends ConsumerStatefulWidget {
  const _Body({required this.booking, required this.office});
  final Booking booking;
  final bool office;

  @override
  ConsumerState<_Body> createState() => _BodyState();
}

class _BodyState extends ConsumerState<_Body> {
  final _scroll = ScrollController();
  // The conversation closes at the booked end (round 14): re-check now and then.
  late final Timer _tick;

  @override
  void initState() {
    super.initState();
    _tick = Timer.periodic(const Duration(seconds: 15), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _tick.cancel();
    _scroll.dispose();
    super.dispose();
  }

  void _toEnd() => WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scroll.hasClients) {
          _scroll.animateTo(_scroll.position.maxScrollExtent,
              duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
        }
      });

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final b = widget.booking;
    final office = widget.office;
    final threadId = office ? (b.userId ?? '') : '';
    final all = ref.watch(clientThreadProvider(threadId)).value ?? const [];
    final mine = [for (final message in all) if (message.appointmentId == b.id) message];
    final open = bookingThreadOpen(b, berlinNow());
    final canvas =
        office ? HululDesign.officeCanvas : HululDesign.clientCanvas;

    return ColoredBox(
      color: canvas,
      child: Column(
        children: [
          Expanded(
            child: ListView(
              controller: _scroll,
              padding: const EdgeInsetsDirectional.fromSTEB(14, 12, 14, 14),
              children: [
                _Head(booking: b, office: office),
                const SizedBox(height: 18),
                HululSectionHeading(
                  title: t.apptTitle,
                  color: office ? HululDesign.officeInk : HululDesign.clientInk,
                ),
                Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(3, 0, 3, 8),
                  child: Text(
                    office ? t.apptHintOffice : t.apptHint,
                    style: TextStyle(
                      fontSize: 12,
                      color: office
                          ? HululDesign.officeMuted
                          : HululDesign.clientMuted,
                      height: 1.5,
                    ),
                  ),
                ),
                for (final message in mine)
                  KeyedSubtree(
                    key: ValueKey('appt-msg-${message.id}'),
                    child: message.callId != null
                        ? CallLogTile(
                            message: message,
                            mine: message.fromClient != office,
                          )
                        : ChatBubble(
                            message: message,
                            mine: message.fromClient != office,
                            tag: false,
                          ),
                  ),
              ],
            ),
          ),
          if (!open)
            _Closed(booking: b, office: office)
          else
            ThreadComposer(
              office: office,
              hint: t.apptWrite,
              onSend: (text, files) async {
                await ref
                    .read(clientThreadProvider(threadId).notifier)
                    .send(
                      forAppointment(b.id, text),
                      files: files,
                      fromClient: !office,
                    );
                _toEnd();
              },
              onVoice: (file, secs, wave) async {
                await ref
                    .read(clientThreadProvider(threadId).notifier)
                    .sendVoice(
                      file,
                      secs,
                      text: appointmentMark(b.id),
                      wave: wave,
                      fromClient: !office,
                    );
                _toEnd();
              },
            ),
        ],
      ),
    );
  }

}

/// Booking conversation open? Not cancelled and the booked end not reached.
bool bookingThreadOpen(Booking b, DateTime nowBerlin) =>
    b.status != BookingStatus.cancelled && nowBerlin.isBefore(b.end);

/// After the appointment: closed, with the way to a new consultation.
class _Closed extends StatelessWidget {
  const _Closed({required this.booking, required this.office});
  final Booking booking;
  final bool office;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final cancelled = booking.status == BookingStatus.cancelled;
    return Material(
      color: office ? HululDesign.officeSurface : HululDesign.clientSurface,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(16, 11, 16, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.lock_outline,
                    color: office
                        ? HululDesign.officeMuted
                        : HululDesign.clientMuted,
                    size: 20,
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Text(
                      cancelled
                          ? t.apptClosedCancelled
                          : (office ? t.apptClosedOffice : t.apptClosed),
                      key: const Key('appt-closed'),
                      style: TextStyle(
                        color: office
                            ? HululDesign.officeMuted
                            : HululDesign.clientMuted,
                        height: 1.4,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
              if (!office) ...[
                const SizedBox(height: 10),
                FilledButton.icon(
                  key: const Key('appt-book-again'),
                  style: FilledButton.styleFrom(
                    backgroundColor: HululDesign.clientPrimary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: () => context.push('/consult'),
                  icon: const Icon(Icons.support_agent),
                  label: Text(
                    t.apptBookAgain,
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Top card: who, when, the live countdown, the state and the main buttons.
class _Head extends ConsumerStatefulWidget {
  const _Head({required this.booking, required this.office});
  final Booking booking;
  final bool office;

  @override
  ConsumerState<_Head> createState() => _HeadState();
}

class _HeadState extends ConsumerState<_Head> {
  late final Timer _tick;

  @override
  void initState() {
    super.initState();
    _tick = Timer.periodic(const Duration(seconds: 1), (_) => setState(() {}));
  }

  @override
  void dispose() {
    _tick.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final b = widget.booking;
    final office = widget.office;
    final now = berlinNow();
    final cancelled = b.status == BookingStatus.cancelled;
    final waiting = bookingWaitsPayment(b);
    final call = b.mode == ConsultMode.call;
    final confirmed = b.status == BookingStatus.confirmed;
    final callNow = serverConfigured &&
        call &&
        confirmed &&
        callWindowOpen(b.start, b.end, now);
    final client = office && b.userId != null
        ? ref.watch(officeClientsProvider)
            .where((item) => item.id == b.userId)
            .firstOrNull
        : null;
    final name = client?.name ?? b.clientName;
    final ink = office ? HululDesign.officeInk : HululDesign.clientInk;
    final muted = office ? HululDesign.officeMuted : HululDesign.clientMuted;
    final primary =
        office ? HululDesign.officePrimary : HululDesign.clientPrimary;
    final raised =
        office ? HululDesign.officeRaised : HululDesign.clientRaised;
    final success =
        office ? HululDesign.officeSuccess : HululDesign.clientSuccess;
    final successBg =
        office ? HululDesign.officeSuccessBg : HululDesign.clientSuccessBg;
    final warning =
        office ? HululDesign.officeWarning : HululDesign.clientWarning;
    final warningBg =
        office ? HululDesign.officeWarningBg : HululDesign.clientWarningBg;

    return HululPanel(
      padding: EdgeInsets.zero,
      color: office ? HululDesign.officeSurface : HululDesign.clientSurface,
      borderColor: office ? HululDesign.officeLine : HululDesign.clientLine,
      radius: HululDesign.radiusLarge,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  width: 49,
                  height: 49,
                  decoration: BoxDecoration(
                    color: raised,
                    borderRadius: BorderRadius.circular(13),
                  ),
                  alignment: Alignment.center,
                  child: Icon(modeIcon(b.mode), color: primary, size: 25),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (office && name.isNotEmpty) ...[
                        Text(
                          name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: ink,
                          ),
                        ),
                        const SizedBox(height: 4),
                      ],
                      Text(
                        '${dayLabel(context, b.start)} · ${hm(context, b.start)}–${hm(context, b.end)}',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: ink,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(16, 0, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  '${modeLabel(t, b.mode)} · ${t.minutes(b.minutes)} · ${topicLabel(t, b.topic)}',
                  style: TextStyle(
                    color: muted,
                    fontSize: 12,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${euro(context, b.priceEuro)} · ${payMethodLabel(t, b.payMethod)}',
                  style: TextStyle(
                    color: muted,
                    fontSize: 12,
                    height: 1.5,
                  ),
                ),
                if (!cancelled) ...[
                  const SizedBox(height: 13),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 10),
                    decoration: BoxDecoration(
                      color: callNow ? successBg : raised,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      westernDigits(bookingCountdown(t, b, now)),
                      key: const Key('booking-countdown'),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: callNow ? success : primary,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: HululStatusTag(
                    key: const Key('booking-status'),
                    label: bookingStatusText(t, b),
                    foreground: cancelled
                        ? muted
                        : (waiting ? warning : success),
                    background: cancelled
                        ? raised
                        : (waiting ? warningBg : successBg),
                  ),
                ),
                if (!cancelled && call && !callNow && now.isBefore(b.end)) ...[
                  const SizedBox(height: 9),
                  Text(
                    confirmed ? t.callOpensHint : t.callWaitConfirm,
                    textAlign: TextAlign.start,
                    style: TextStyle(
                      color: muted,
                      fontSize: 11,
                      height: 1.4,
                    ),
                  ),
                ],
                if (!office &&
                    !cancelled &&
                    serverConfigured &&
                    paymentsLive &&
                    !b.paid &&
                    b.payMethod == PayMethod.online) ...[
                  const SizedBox(height: 11),
                  FilledButton.icon(
                    key: const Key('booking-pay'),
                    style: FilledButton.styleFrom(
                      backgroundColor: HululDesign.clientPrimary,
                      foregroundColor: Colors.white,
                    ),
                    onPressed: () => payNow(context, b.id),
                    icon: const Icon(Icons.lock_outline),
                    label: Text(t.payNow),
                  ),
                ],
                if (office && b.status == BookingStatus.awaitingPayment && b.userId != null) ...[
                  const SizedBox(height: 10),
                  FilledButton.icon(
                    key: const Key('booking-confirm'),
                    style: FilledButton.styleFrom(
                      backgroundColor: HululDesign.officePrimary,
                      foregroundColor: Colors.white,
                    ),
                    onPressed: () => ref
                        .read(bookingsProvider.notifier)
                        .setStatus(b.id, BookingStatus.confirmed),
                    icon: const Icon(Icons.check),
                    label: Text(t.officeBookingConfirm),
                  ),
                ],
                if (office && !cancelled && !b.paid && b.userId != null) ...[
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    key: const Key('booking-mark-paid'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: HululDesign.officePrimary,
                      side: const BorderSide(color: HululDesign.officeLine),
                    ),
                    onPressed: () =>
                        ref.read(bookingsProvider.notifier).markPaid(b.id),
                    icon: const Icon(Icons.payments_outlined),
                    label: Text(t.officeMarkPaid),
                  ),
                ],
                if (callNow) ...[
                  const SizedBox(height: 10),
                  FilledButton.icon(
                    key: Key(office ? 'booking-call-client' : 'booking-call'),
                    style: FilledButton.styleFrom(
                      backgroundColor: success,
                      foregroundColor: Colors.white,
                    ),
                    onPressed: () => office
                        ? context.push('/call-out/${b.userId}?booking=${b.id}', extra: name)
                        : context.push('/call-office'),
                    icon: const Icon(Icons.call),
                    label: Text(office ? t.callButton : t.callOfficeNow),
                  ),
                ],
                if (office && b.userId != null) ...[
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    key: const Key('booking-client-file'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: HululDesign.officePrimary,
                      side: const BorderSide(color: HululDesign.officeLine),
                    ),
                    onPressed: () => context.push('/client/${b.userId}'),
                    icon: const Icon(Icons.folder_shared_outlined),
                    label: Text(t.officeClientFile),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
