import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hulul/core/app_flavor.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/berlin_time.dart' show berlinNow;
import '../../../core/format.dart';
import '../../../core/server_config.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/state_views.dart';
import '../../../l10n/app_localizations.dart';
import '../../call/domain/call_rules.dart';
import '../../chat/data/client_thread.dart';
import '../../chat/domain/appointment_mark.dart';
import '../../chat/ui/chat_screen.dart' show CallLogTile, ChatBubble;
import '../../chat/ui/thread_composer.dart';
import '../../office/ui/clients_screen.dart' show officeClientsProvider;
import '../../requests/data/requests_repository.dart' show officeTestModeProvider;
import '../../requests/ui/request_widgets.dart' show Pill;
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
    return Scaffold(
      backgroundColor: const Color(0xFFEFEAE2),
      appBar: AppBar(
        title: Text(t.bookingTitle),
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
              child: Text(t.officeBookingCancel, style: const TextStyle(color: AppColors.error))),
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
    // The office reads the client's conversation; the client reads their own.
    final threadId = office ? (b.userId ?? '') : '';
    final all = ref.watch(clientThreadProvider(threadId)).value ?? const [];
    final mine = [for (final m in all) if (m.appointmentId == b.id) m];
    // Owner round 14: voice, photos and messages only BEFORE and during the
    // appointment; after its end the conversation is closed (the server
    // refuses it too, 0033).
    final open = bookingThreadOpen(b, berlinNow());
    return Column(children: [
      Expanded(
        child: ListView(
          controller: _scroll,
          padding: const EdgeInsets.fromLTRB(10, 10, 10, 8),
          children: [
            _Head(booking: b, office: office),
            const SizedBox(height: 14),
            Text(t.apptTitle,
                textAlign: TextAlign.center,
                style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.navy)),
            const SizedBox(height: 4),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Text(office ? t.apptHintOffice : t.apptHint,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: AppText.s, color: AppColors.muted, height: 1.5)),
            ),
            const SizedBox(height: 10),
            for (final m in mine)
              KeyedSubtree(
                key: ValueKey('appt-msg-${m.id}'),
                child: m.callId != null
                    ? CallLogTile(message: m, mine: m.fromClient != office)
                    : ChatBubble(message: m, mine: m.fromClient != office, tag: false),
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
                .send(forAppointment(b.id, text), files: files, fromClient: !office);
            _toEnd();
          },
          onVoice: (file, secs, wave) async {
            await ref.read(clientThreadProvider(threadId).notifier).sendVoice(file, secs,
                text: appointmentMark(b.id), wave: wave, fromClient: !office);
            _toEnd();
          },
        ),
    ]);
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
    return Material(
      color: Colors.white,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              const Icon(Icons.lock_outline, color: AppColors.muted, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                    booking.status == BookingStatus.cancelled
                        ? t.apptClosedCancelled
                        : (office ? t.apptClosedOffice : t.apptClosed),
                    key: const Key('appt-closed'),
                    style: const TextStyle(color: AppColors.muted, height: 1.4)),
              ),
            ]),
            if (!office) ...[
              const SizedBox(height: 10),
              FilledButton.icon(
                key: const Key('appt-book-again'),
                onPressed: () => context.push('/consult'),
                icon: const Icon(Icons.headset_mic_outlined),
                label: Text(t.apptBookAgain),
              ),
            ],
          ]),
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
    final callNow = serverConfigured && call && confirmed && callWindowOpen(b.start, b.end, now);
    final client = office && b.userId != null
        ? ref.watch(officeClientsProvider).where((c) => c.id == b.userId).firstOrNull
        : null;
    final name = client?.name ?? b.clientName;
    return AppCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(AppSpace.m),
            decoration: const BoxDecoration(
              color: AppColors.softBlue,
              borderRadius: BorderRadius.vertical(
                top: Radius.circular(AppRadius.card),
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: AppColors.card,
                    borderRadius: BorderRadius.circular(AppRadius.tile),
                  ),
                  child: Icon(modeIcon(b.mode), color: AppColors.primary, size: 25),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (office && name.isNotEmpty) ...[
                        Text(
                          name,
                          style: const TextStyle(
                            fontSize: AppText.l,
                            fontWeight: FontWeight.w800,
                            color: AppColors.ink,
                          ),
                        ),
                        const SizedBox(height: 3),
                      ],
                      Text(
                        '${dayLabel(context, b.start)} · ${hm(context, b.start)}–${hm(context, b.end)}',
                        style: const TextStyle(
                          fontSize: AppText.l,
                          fontWeight: FontWeight.w800,
                          color: AppColors.ink,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(AppSpace.m),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  '${modeLabel(t, b.mode)} · ${t.minutes(b.minutes)} · ${topicLabel(t, b.topic)} · '
                  '${euro(context, b.priceEuro)} · ${payMethodLabel(t, b.payMethod)}',
                  style: const TextStyle(
                    color: AppColors.muted,
                    fontSize: AppText.s,
                    height: 1.55,
                  ),
                ),
                if (!cancelled) ...[
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(AppRadius.tile),
                    ),
                    child: Text(
                      westernDigits(bookingCountdown(t, b, now)),
                      key: const Key('booking-countdown'),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: AppText.xl,
                        fontWeight: FontWeight.w800,
                        color: callWindowOpen(b.start, b.end, now)
                            ? AppColors.ok
                            : AppColors.primaryStrong,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 10),
                Center(
                  child: Pill(
                    key: const Key('booking-status'),
                    text: bookingStatusText(t, b),
                    bg: cancelled
                        ? AppColors.surface
                        : (waiting ? AppColors.warningSoft : AppColors.okSoft),
                    fg: cancelled
                        ? AppColors.muted
                        : (waiting ? AppColors.warning : AppColors.ok),
                  ),
                ),
                if (!cancelled && call && !callNow && now.isBefore(b.end)) ...[
                  const SizedBox(height: 8),
                  Text(
                    confirmed ? t.callOpensHint : t.callWaitConfirm,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: AppColors.muted,
                      fontSize: AppText.s,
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
                  const SizedBox(height: 10),
                  FilledButton.icon(
                    key: const Key('booking-pay'),
                    onPressed: () => payNow(context, b.id),
                    icon: const Icon(Icons.lock_outline),
                    label: Text(t.payNow),
                  ),
                ],
                if (office && b.status == BookingStatus.awaitingPayment && b.userId != null) ...[
                  const SizedBox(height: 10),
                  FilledButton.icon(
                    key: const Key('booking-confirm'),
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
                    onPressed: () => ref.read(bookingsProvider.notifier).markPaid(b.id),
                    icon: const Icon(Icons.payments_outlined),
                    label: Text(t.officeMarkPaid),
                  ),
                ],
                if (callNow) ...[
                  const SizedBox(height: 10),
                  FilledButton.icon(
                    key: Key(office ? 'booking-call-client' : 'booking-call'),
                    style: FilledButton.styleFrom(backgroundColor: AppColors.ok),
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
