import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/early_start_check.dart';
import '../../../core/server_config.dart';
import '../../../core/theme/app_theme.dart';
import '../../../l10n/app_localizations.dart';
import '../../consult/data/supabase_bookings_repository.dart';
import '../data/requests_repository.dart';
import '../data/service_request.dart';

/// Owner 2026-11-24: the client tells the case, the office sends a price in
/// the same chat, the client pays online or at the office, then the work
/// starts. A price card in the request thread.
class OfferCard extends ConsumerStatefulWidget {
  const OfferCard({super.key, required this.request, required this.offer, required this.office});

  final ServiceRequest request;
  final RequestEntry offer;
  final bool office;

  @override
  ConsumerState<OfferCard> createState() => _OfferCardState();
}

class _OfferCardState extends ConsumerState<OfferCard> {
  bool _busy = false;
  bool _earlyStart = false;

  Future<void> _answer(OfferAnswer a) async {
    // Paying online = the express request to start at once. The client
    // ticks the box (EarlyStartCheck) first; the tick is stored with the
    // answer as proof (§ 356 (4) BGB, owner 2026-12-11).
    final startNow = a == OfferAnswer.online;
    setState(() => _busy = true);
    try {
      await ref.read(requestsProvider.notifier).addLine(widget.request.id,
          by: EntryBy.answer,
          answer: a,
          text: startNow
              ? 'Sofortbeginn verlangt; Kenntnis bestätigt, dass das Widerrufsrecht bei vollständiger Erfüllung erlischt (Haken gesetzt).'
              : '');
      if (a == OfferAnswer.online && mounted) await _pay();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _pay() async {
    final t = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    if (!serverConfigured) {
      messenger.showSnackBar(SnackBar(content: Text(t.payNotReady)));
      return;
    }
    try {
      final url = await startOfferPayment(widget.offer.id);
      await launchUrl(url, mode: LaunchMode.externalApplication);
    } on PayStartException catch (e) {
      messenger.showSnackBar(SnackBar(
          content: Text(e.kind == PayStart.notReady ? t.payNotReady : t.payFailed)));
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(t.payFailed)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final o = widget.offer;
    final answerEntry = widget.request.answerTo(o);
    final answer = answerEntry?.answer;
    final paid = o.paidAt != null;
    // Owner 2026-11-25: as soon as the client says yes at the office or
    // pays, the thread shows "work started" with the time (proof that the
    // service began right after his order).
    final startedAt = paid
        ? o.paidAt
        : (answer == OfferAnswer.office ? answerEntry?.at : null);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(AppRadius.tile),
          border: Border.all(color: AppColors.primary, width: 1.5),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            const Icon(Icons.sell_outlined, color: AppColors.primary),
            const SizedBox(width: 8),
            Expanded(
              child: Text(t.offerTitle,
                  style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.muted)),
            ),
            Text(euroText(o.amountCents ?? 0),
                key: ValueKey('offer-amount-${o.id}'),
                textDirection: TextDirection.ltr,
                style: const TextStyle(
                    fontSize: AppText.xl, fontWeight: FontWeight.w800, color: AppColors.primaryStrong)),
          ]),
          if (o.text.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(o.text, style: const TextStyle(height: 1.5)),
          ],
          const SizedBox(height: 10),
          if (startedAt != null) ...[
            _StartedLine(at: startedAt),
            const SizedBox(height: 8),
          ],
          if (paid)
            _Result(icon: Icons.check_circle, color: AppColors.ok, text: t.offerPaid)
          else if (answer == OfferAnswer.office)
            _Result(
                icon: Icons.check_circle,
                color: AppColors.ok,
                text: widget.office ? t.answerYes : t.offerAtOffice)
          else if (answer == OfferAnswer.no)
            _Result(icon: Icons.block, color: AppColors.muted, text: t.answerNo)
          else if (answer == OfferAnswer.online)
            widget.office
                ? _Result(icon: Icons.credit_card, color: AppColors.primaryStrong, text: t.answerOnline)
                : FilledButton.icon(
                    key: ValueKey('offer-paynow-${o.id}'),
                    onPressed: _busy ? null : _pay,
                    icon: const Icon(Icons.credit_card),
                    label: Text(t.offerPayNow),
                  )
          else if (widget.office)
            _Result(icon: Icons.hourglass_top_rounded, color: AppColors.muted, text: t.offerWaiting)
          else ...[
            Text(paymentsLive ? t.offerStartNote : t.offerStartNoteOffice, style: const TextStyle(fontSize: AppText.s, color: AppColors.muted)),
            const SizedBox(height: 4),
            Text(t.offerVmNote, key: const Key('offer-vm-note'), style: const TextStyle(fontSize: AppText.s, color: AppColors.muted, height: 1.4)),
            const SizedBox(height: 8),
            // Owner 2026-11-24: online only once Stripe works; until then
            // "yes" = he comes to the office and pays there.
            if (paymentsLive) ...[
              EarlyStartCheck(
                value: _earlyStart,
                onChanged: (v) => setState(() => _earlyStart = v),
              ),
              FilledButton.icon(
                key: ValueKey('offer-online-${o.id}'),
                onPressed: _busy || !_earlyStart ? null : () => _answer(OfferAnswer.online),
                icon: const Icon(Icons.credit_card),
                label: Text(t.offerPayOnline),
              ),
              const SizedBox(height: 4),
              Text(t.offerNoRefund,
                  key: ValueKey('offer-norefund-${o.id}'),
                  style: const TextStyle(fontSize: AppText.s, color: AppColors.muted, height: 1.4)),
              const SizedBox(height: 6),
              OutlinedButton.icon(
                key: ValueKey('offer-office-${o.id}'),
                onPressed: _busy ? null : () => _answer(OfferAnswer.office),
                icon: const Icon(Icons.storefront_outlined),
                label: Text(t.offerPayOffice),
              ),
            ] else
              FilledButton.icon(
                key: ValueKey('offer-office-${o.id}'),
                onPressed: _busy ? null : () => _answer(OfferAnswer.office),
                icon: const Icon(Icons.check),
                label: Text(t.offerAccept),
              ),
            TextButton(
              key: ValueKey('offer-no-${o.id}'),
              onPressed: _busy ? null : () => _answer(OfferAnswer.no),
              child: Text(t.offerNo, style: const TextStyle(color: AppColors.muted)),
            ),
          ],
        ]),
      ),
    );
  }
}

/// Green line in the request: the office started the work at this time.
class _StartedLine extends StatelessWidget {
  const _StartedLine({required this.at});

  final DateTime at;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final d = at.toLocal();
    String two(int n) => n.toString().padLeft(2, '0');
    final when = '${two(d.day)}.${two(d.month)}.${d.year} ${two(d.hour)}:${two(d.minute)}';
    return Container(
      key: const Key('offer-started'),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: AppColors.okSoft,
        borderRadius: BorderRadius.circular(AppRadius.button),
      ),
      child: Row(children: [
        const Icon(Icons.play_circle_fill, color: AppColors.ok, size: 20),
        const SizedBox(width: 8),
        Expanded(
          child: Text(t.offerStarted(when),
              style: const TextStyle(color: AppColors.ok, fontWeight: FontWeight.w700, height: 1.4)),
        ),
      ]),
    );
  }
}

class _Result extends StatelessWidget {
  const _Result({required this.icon, required this.color, required this.text});

  final IconData icon;
  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) => Row(children: [
        Icon(icon, color: color, size: 20),
        const SizedBox(width: 8),
        Expanded(child: Text(text, style: TextStyle(fontWeight: FontWeight.w700, color: color))),
      ]);
}

/// The client's answer as a short line in the chat.
String answerText(AppLocalizations t, OfferAnswer a) => switch (a) {
      OfferAnswer.online => t.answerOnline,
      OfferAnswer.office => t.answerYes,
      OfferAnswer.no => t.answerNo,
    };


/// Office: "ابعت سعر" – amount + what it includes.
Future<void> sendOffer(BuildContext context, WidgetRef ref, ServiceRequest r) async {
  final t = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.of(context);
  final res = await showDialog<(int, String)>(context: context, builder: (_) => const _OfferDialog());
  if (res == null) return;
  await ref
      .read(requestsProvider.notifier)
      .addLine(r.id, by: EntryBy.offer, amountCents: res.$1, text: res.$2);
  messenger.showSnackBar(SnackBar(content: Text(t.offerSent)));
}

class _OfferDialog extends StatefulWidget {
  // Owner 2026-12-07: no ready lawyer prices; the office types its own
  // estimate per case (empty fields).
  const _OfferDialog();

  @override
  State<_OfferDialog> createState() => _OfferDialogState();
}

class _OfferDialogState extends State<_OfferDialog> {
  final _amount = TextEditingController();
  final _what = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _amount.dispose();
    _what.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(t.offerSend),
      content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(
          key: const Key('offer-amount'),
          controller: _amount,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          textDirection: TextDirection.ltr,
          decoration: InputDecoration(labelText: t.offerAmount, suffixText: '€', errorText: _error),
        ),
        const SizedBox(height: 10),
        TextField(
          key: const Key('offer-what'),
          controller: _what,
          minLines: 2,
          maxLines: 4,
          maxLength: 500,
          decoration: InputDecoration(labelText: t.offerWhat, hintText: t.offerWhatHint),
        ),
      ])),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(t.cancel)),
        FilledButton(
          key: const Key('offer-send'),
          onPressed: () {
            final c = parseEuro(_amount.text);
            if (c == null) {
              setState(() => _error = t.offerAmountBad);
              return;
            }
            Navigator.pop(context, (c, _what.text.trim()));
          },
          child: Text(t.offerSend),
        ),
      ],
    );
  }
}
