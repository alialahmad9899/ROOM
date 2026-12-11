import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/format.dart';
import '../../../core/theme/app_theme.dart';
import '../../../l10n/app_localizations.dart';
import '../../profile/data/profile_repository.dart';
import '../data/subscription_state.dart';
import '../domain/plan_rules.dart';

/// §312k BGB "Verträge hier kündigen" (owner decision 2026-12-11): one page,
/// always reachable (Settings and the plans page): who cancels, which
/// contract, ordinary or extraordinary, the date, a button "Jetzt kündigen".
/// After the press the server's record (date + time) is shown as a receipt.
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
        setState(() => _failed = e.code == 'no_active_subscription' ? t.cancelNoSub : t.cancelFailed);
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
    final muted = const TextStyle(fontSize: AppText.s, color: AppColors.muted, height: 1.5);

    if (receipt != null) {
      return Scaffold(
        appBar: AppBar(title: Text(t.cancelEntry)),
        body: ListView(padding: const EdgeInsets.all(AppSpace.m), children: [
          AppCard(
            key: const Key('cancel-receipt'),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                const Icon(Icons.check_circle, color: AppColors.ok),
                const SizedBox(width: 8),
                Expanded(
                    child: Text(t.cancelDoneTitle,
                        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: AppText.l))),
              ]),
              const SizedBox(height: 10),
              SelectableText('${t.cancelName}: ${_name.text}'),
              const SizedBox(height: 4),
              SelectableText(t.cancelDoneAt(_day(receipt.requestedAt), _time(receipt.requestedAt)),
                  key: const Key('cancel-receipt-at')),
              const SizedBox(height: 4),
              SelectableText(t.cancelEffectiveOn(_day(receipt.effective)),
                  key: const Key('cancel-receipt-eff'),
                  style: const TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 10),
              Text(t.cancelDoneNote, style: muted),
            ]),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            key: const Key('cancel-copy'),
            onPressed: () async {
              final messenger = ScaffoldMessenger.of(context);
              await Clipboard.setData(ClipboardData(text: _receiptText(t, _name.text, receipt)));
              messenger.showSnackBar(SnackBar(content: Text(t.cancelCopied)));
            },
            icon: const Icon(Icons.copy),
            label: Text(t.cancelCopy),
          ),
        ]),
      );
    }

    final billing = sub?.billing ?? Billing.monthly;
    final eff = cancelEffectiveDate(
      billing: billing,
      now: DateTime.now(),
      paidUntil: sub?.paidUntil,
      startedAt: sub?.startedAt,
      extraordinary: _extra,
    );
    return Scaffold(
      appBar: AppBar(title: Text(t.cancelEntry)),
      body: ListView(padding: const EdgeInsets.all(AppSpace.m), children: [
        Text(t.cancelWho, style: const TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 6),
        TextField(
          key: const Key('cancel-name'),
          controller: _name,
          decoration: InputDecoration(labelText: t.cancelName),
        ),
        const SizedBox(height: 16),
        Text(t.cancelWhich, style: const TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 6),
        AppCard(
          child: Text(subscribed
              ? t.cancelContract(billing == Billing.monthly ? t.planMonthly : t.planYearly,
                  sub?.people ?? ref.watch(subscriptionPeopleProvider))
              : t.cancelNoSub),
        ),
        const SizedBox(height: 12),
        RadioGroup<bool>(
          groupValue: _extra,
          onChanged: (v) => setState(() => _extra = v ?? false),
          child: Column(children: [
            RadioListTile<bool>(
              key: const Key('cancel-ordinary'),
              value: false,
              contentPadding: EdgeInsets.zero,
              title: Text(t.cancelKindOrdinary),
            ),
            RadioListTile<bool>(
              key: const Key('cancel-extra'),
              value: true,
              contentPadding: EdgeInsets.zero,
              title: Text(t.cancelKindExtra),
            ),
          ]),
        ),
        if (_extra)
          TextField(
            key: const Key('cancel-reason'),
            controller: _reason,
            minLines: 2,
            maxLines: 4,
            decoration: InputDecoration(labelText: t.cancelReason, errorText: _reasonError),
          ),
        const SizedBox(height: 10),
        Text(t.cancelEffectiveOn(_day(eff)),
            key: const Key('cancel-date'), style: const TextStyle(fontWeight: FontWeight.w700)),
        if (_failed != null) ...[
          const SizedBox(height: 8),
          Text(_failed!, style: const TextStyle(color: AppColors.error)),
        ],
        const SizedBox(height: 16),
        FilledButton(
          key: const Key('cancel-now'),
          onPressed: _busy || !subscribed ? null : () => _press(t),
          child: Text(t.cancelNow),
        ),
      ]),
    );
  }
}
