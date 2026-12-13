import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design/hulul_design.dart';
import '../../../core/format.dart';
import '../../../l10n/app_localizations.dart';
import '../../profile/data/profile_repository.dart';
import '../data/subscription_state.dart';
import '../domain/plan_rules.dart';

/// §312k BGB cancellation flow. The server receipt remains the source of truth.
class CancelSubscriptionScreen extends ConsumerStatefulWidget {
  const CancelSubscriptionScreen({super.key});

  @override
  ConsumerState<CancelSubscriptionScreen> createState() => _CancelSubscriptionScreenState();
}

class _CancelSubscriptionScreenState extends ConsumerState<CancelSubscriptionScreen> {
  final _name = TextEditingController();
  final _reason = TextEditingController();
  bool _extra = false;
  bool _busy = false;
  bool _nameFilled = false;
  String? _reasonError;
  String? _failed;
  CancelReceipt? _done;

  @override
  void dispose() {
    _name.dispose();
    _reason.dispose();
    super.dispose();
  }

  String _day(DateTime d) => formatDateIn(localeTag(context), numericDate, d);

  String _time(DateTime d) =>
      '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

  Future<void> _press(AppLocalizations t) async {
    if (_extra && _reason.text.trim().isEmpty) {
      setState(() => _reasonError = t.cancelReasonNeeded);
      return;
    }
    setState(() {
      _busy = true;
      _failed = null;
      _reasonError = null;
    });
    try {
      final r = await ref
          .read(cancelReceiptProvider.notifier)
          .cancel(kind: _extra ? 'extraordinary' : 'ordinary', reason: _extra ? _reason.text : null);
      if (mounted) setState(() => _done = r);
    } on CancelException catch (e) {
      if (mounted) {
        setState(() {
          _failed = e.code == 'no_active_subscription' ? t.cancelNoSub : t.cancelFailed;
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _receiptText(AppLocalizations t, String name, CancelReceipt r) => [
        t.cancelDoneTitle,
        '${t.cancelName}: $name',
        t.cancelDoneAt(_day(r.requestedAt), _time(r.requestedAt)),
        t.cancelEffectiveOn(_day(r.effective)),
      ].join('\n');

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final sub = ref.watch(mySubscriptionProvider).value;
    final subscribed = ref.watch(isSubscriberProvider);
    final existing = ref.watch(cancelReceiptProvider);
    if (!_nameFilled) {
      final n = ref.watch(profileProvider).value?.name.trim() ?? '';
      if (n.isNotEmpty) {
        _name.text = n;
        _nameFilled = true;
      }
    }
    final receipt = _done ?? existing;

    return Scaffold(
      backgroundColor: HululDesign.clientCanvas,
      appBar: AppBar(
        title: Text(t.cancelEntry),
        backgroundColor: HululDesign.clientCanvas,
        foregroundColor: HululDesign.clientInk,
        elevation: 0,
      ),
      body: receipt != null
          ? _CancellationReceipt(
              receipt: receipt,
              name: _name.text,
              day: _day,
              receiptText: _receiptText(t, _name.text, receipt),
              note: t.cancelDoneNote,
              copiedLabel: t.cancelCopy,
              copiedMessage: t.cancelCopied,
            )
          : _CancellationForm(
              name: _name,
              reason: _reason,
              extra: _extra,
              busy: _busy,
              subscribed: subscribed,
              billing: sub?.billing ?? Billing.monthly,
              people: sub?.people ?? ref.watch(subscriptionPeopleProvider),
              paidUntil: sub?.paidUntil,
              startedAt: sub?.startedAt,
              reasonError: _reasonError,
              failed: _failed,
              day: _day,
              onExtraChanged: (value) => setState(() {
                _extra = value;
                _reasonError = null;
              }),
              onSubmit: () => _press(t),
            ),
    );
  }
}

class _CancellationForm extends StatelessWidget {
  const _CancellationForm({
    required this.name,
    required this.reason,
    required this.extra,
    required this.busy,
    required this.subscribed,
    required this.billing,
    required this.people,
    required this.paidUntil,
    required this.startedAt,
    required this.reasonError,
    required this.failed,
    required this.day,
    required this.onExtraChanged,
    required this.onSubmit,
  });

  final TextEditingController name;
  final TextEditingController reason;
  final bool extra;
  final bool busy;
  final bool subscribed;
  final Billing billing;
  final int people;
  final DateTime? paidUntil;
  final DateTime? startedAt;
  final String? reasonError;
  final String? failed;
  final String Function(DateTime) day;
  final ValueChanged<bool> onExtraChanged;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final effective = cancelEffectiveDate(
      billing: billing,
      now: DateTime.now(),
      paidUntil: paidUntil,
      startedAt: startedAt,
      extraordinary: extra,
    );
    final muted = const TextStyle(
      color: HululDesign.clientMuted,
      fontSize: 12,
      height: 1.5,
    );

    return ListView(
      padding: const EdgeInsetsDirectional.fromSTEB(18, 8, 18, 28),
      children: [
        Text(
          t.cancelWho,
          style: const TextStyle(
            color: HululDesign.clientInk,
            fontSize: 18,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 6),
        Text(t.cancelName, style: muted),
        const SizedBox(height: 8),
        TextField(
          key: const Key('cancel-name'),
          controller: name,
          decoration: _decoration(t.cancelName),
        ),
        const SizedBox(height: 24),
        const _EditorialDivider(),
        const SizedBox(height: 18),
        Text(
          t.cancelWhich,
          style: const TextStyle(
            color: HululDesign.clientInk,
            fontSize: 18,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 9),
        Container(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            color: HululDesign.clientSurface,
            border: Border.all(color: HululDesign.clientLine),
            borderRadius: BorderRadius.circular(HululDesign.radiusMedium),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                subscribed
                    ? t.cancelContract(
                        billing == Billing.monthly ? t.planMonthly : t.planYearly,
                        people,
                      )
                    : t.cancelNoSub,
                style: const TextStyle(
                  color: HululDesign.clientInk,
                  fontWeight: FontWeight.w700,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 5),
              Text(t.cancelWhich, style: muted),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Text(
          t.cancelEntry,
          style: const TextStyle(
            color: HululDesign.clientInk,
            fontSize: 16,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 6),
        RadioGroup<bool>(
          groupValue: extra,
          onChanged: (value) => onExtraChanged(value ?? false),
          child: Column(
            children: [
              RadioListTile<bool>(
                key: const Key('cancel-ordinary'),
                value: false,
                contentPadding: EdgeInsets.zero,
                activeColor: HululDesign.clientPrimary,
                title: Text(t.cancelKindOrdinary),
              ),
              RadioListTile<bool>(
                key: const Key('cancel-extra'),
                value: true,
                contentPadding: EdgeInsets.zero,
                activeColor: HululDesign.clientPrimary,
                title: Text(t.cancelKindExtra),
              ),
            ],
          ),
        ),
        if (extra) ...[
          const SizedBox(height: 6),
          TextField(
            key: const Key('cancel-reason'),
            controller: reason,
            minLines: 3,
            maxLines: 5,
            decoration: _decoration(t.cancelReason, error: reasonError),
          ),
        ],
        const SizedBox(height: 20),
        Container(
          padding: const EdgeInsetsDirectional.fromSTEB(15, 13, 15, 13),
          decoration: BoxDecoration(
            color: HululDesign.clientWarningBg,
            borderRadius: BorderRadius.circular(HululDesign.radiusMedium),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.event_note_outlined, color: HululDesign.clientWarning, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      t.cancelEffectiveOn(day(effective)),
                      key: const Key('cancel-date'),
                      style: const TextStyle(
                        color: HululDesign.clientInk,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(t.cancelDoneNote, style: muted),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (failed != null) ...[
          const SizedBox(height: 12),
          Text(
            failed!,
            style: const TextStyle(
              color: HululDesign.clientAccent,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
        const SizedBox(height: 20),
        FilledButton(
          key: const Key('cancel-now'),
          onPressed: busy || !subscribed ? null : onSubmit,
          style: FilledButton.styleFrom(
            backgroundColor: HululDesign.clientAccent,
            foregroundColor: Colors.white,
            minimumSize: const Size.fromHeight(52),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(HululDesign.radiusMedium),
            ),
          ),
          child: busy
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                )
              : Text(t.cancelNow),
        ),
      ],
    );
  }
}

class _CancellationReceipt extends StatelessWidget {
  const _CancellationReceipt({
    required this.receipt,
    required this.name,
    required this.day,
    required this.receiptText,
    required this.note,
    required this.copiedLabel,
    required this.copiedMessage,
  });

  final CancelReceipt receipt;
  final String name;
  final String Function(DateTime) day;
  final String receiptText;
  final String note;
  final String copiedLabel;
  final String copiedMessage;

  String _time(DateTime d) =>
      '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) => ListView(
        padding: const EdgeInsetsDirectional.fromSTEB(18, 12, 18, 28),
        children: [
          Container(
            key: const Key('cancel-receipt'),
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: HululDesign.clientSuccessBg,
              borderRadius: BorderRadius.circular(HululDesign.radiusLarge),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.verified_outlined, color: HululDesign.clientSuccess, size: 30),
                const SizedBox(height: 15),
                Text(
                  AppLocalizations.of(context).cancelDoneTitle,
                  style: const TextStyle(
                    color: HululDesign.clientInk,
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 16),
                _ReceiptLine(label: AppLocalizations.of(context).cancelName, value: name),
                _ReceiptLine(
                  label: AppLocalizations.of(context).cancelDoneTitle,
                  value: AppLocalizations.of(context).cancelDoneAt(
                    day(receipt.requestedAt),
                    _time(receipt.requestedAt),
                  ),
                  valueKey: const Key('cancel-receipt-at'),
                ),
                _ReceiptLine(
                  label: AppLocalizations.of(context).cancelEffectiveOn(day(receipt.effective)),
                  value: day(receipt.effective),
                  valueKey: const Key('cancel-receipt-eff'),
                ),
                const SizedBox(height: 12),
                Text(note, style: const TextStyle(color: HululDesign.clientMuted, height: 1.5)),
              ],
            ),
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            key: const Key('cancel-copy'),
            onPressed: () async {
              final messenger = ScaffoldMessenger.of(context);
              await Clipboard.setData(ClipboardData(text: receiptText));
              messenger.showSnackBar(SnackBar(content: Text(copiedMessage)));
            },
            style: OutlinedButton.styleFrom(
              foregroundColor: HululDesign.clientPrimary,
              minimumSize: const Size.fromHeight(50),
              side: const BorderSide(color: HululDesign.clientLine),
            ),
            icon: const Icon(Icons.copy_outlined),
            label: Text(copiedLabel),
          ),
        ],
      );
}

class _ReceiptLine extends StatelessWidget {
  const _ReceiptLine({
    required this.label,
    required this.value,
    this.valueKey,
  });

  final String label;
  final String value;
  final Key? valueKey;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(color: HululDesign.clientMuted, fontSize: 11)),
            const SizedBox(height: 3),
            SelectableText(
              value,
              key: valueKey,
              style: const TextStyle(
                color: HululDesign.clientInk,
                fontWeight: FontWeight.w700,
                height: 1.4,
              ),
            ),
          ],
        ),
      );
}

class _EditorialDivider extends StatelessWidget {
  const _EditorialDivider();

  @override
  Widget build(BuildContext context) => const Divider(
        height: 1,
        thickness: 1,
        color: HululDesign.clientLine,
      );
}

InputDecoration _decoration(String label, {String? error}) => InputDecoration(
      labelText: label,
      errorText: error,
      filled: true,
      fillColor: HululDesign.clientSurface,
      labelStyle: const TextStyle(color: HululDesign.clientMuted),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(HululDesign.radiusSmall),
        borderSide: const BorderSide(color: HululDesign.clientLine),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(HululDesign.radiusSmall),
        borderSide: const BorderSide(color: HululDesign.clientLine),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(HululDesign.radiusSmall),
        borderSide: const BorderSide(color: HululDesign.clientPrimary, width: 1.5),
      ),
    );
