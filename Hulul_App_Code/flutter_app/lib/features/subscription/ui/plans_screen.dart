import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/early_start_check.dart';
import '../../../core/server_config.dart';
import '../data/subscription_state.dart';

import '../../../core/format.dart';
import '../../../core/theme/app_theme.dart';
import '../../../l10n/app_localizations.dart';
import '../../consult/ui/consult_labels.dart';
import '../domain/plan_rules.dart';
import '../../requests/data/requests_repository.dart';
import '../../requests/data/service_request.dart';

/// "الاشتراك": what the subscription includes and what it costs for the
/// family. Payment comes with the server (Stripe); until then the button
/// says so instead of pretending.
class PlansScreen extends ConsumerStatefulWidget {
  const PlansScreen({super.key});

  @override
  ConsumerState<PlansScreen> createState() => _PlansScreenState();
}

class _PlansScreenState extends ConsumerState<PlansScreen> {
  int _people = 1;
  Billing _billing = Billing.monthly;
  bool _sending = false;
  bool _earlyStart = false;

  Future<void> _ask(AppLocalizations t) async {
    setState(() => _sending = true);
    final messenger = ScaffoldMessenger.of(context);
    final euros = euro(context, firstPayment(_people, _billing));
    try {
      await ref.read(requestsProvider.notifier).send(
            kind: RequestKind.other,
            title: t.planWantTitle,
            details: t.planWantDetails(
                _people, _billing == Billing.monthly ? t.planMonthly : t.planYearly, euros),
            urgent: false,
          );
      messenger.showSnackBar(SnackBar(content: Text(t.planWantSent)));
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(t.bkFailed)));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final monthly = monthlyPrice(_people);
    final yearly = yearlyPrice(_people);
    final first = firstPayment(_people, _billing);
    final subscribed = ref.watch(isSubscriberProvider);
    final h = Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700);

    return Scaffold(
      appBar: AppBar(title: Text(t.planTitle)),
      body: ListView(padding: const EdgeInsets.all(AppSpace.m), children: [
        if (!serverConfigured) ...[const SubscriberTestSwitch(), const SizedBox(height: 12)],
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: AppColors.softBlue,
            borderRadius: BorderRadius.circular(AppRadius.card),
            border: Border.all(color: AppColors.line),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(
              t.planHero,
              style: const TextStyle(
                color: AppColors.primaryStrong,
                fontSize: AppText.xl,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 4),
            Text(t.planHeroSub, style: const TextStyle(color: AppColors.ink)),
            const SizedBox(height: 14),
            for (final line in [
              t.planInc1,
              t.planInc2,
              t.planConsultPaid,
              t.planInc4,
            ])
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Icon(Icons.check_circle, color: AppColors.primary, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                      child: Text(line,
                          style: const TextStyle(color: AppColors.ink, height: 1.45))),
                ]),
              ),
          ]),
        ),
        const SizedBox(height: 18),
        Text(t.planPeople, style: h),
        const SizedBox(height: 8),
        AppCard(
          child: Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(t.planPeopleCount(_people, _people - 1),
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: AppText.l)),
                Text(t.planPeopleSub(euro(context, basePrice), euro(context, memberPrice)),
                    style: const TextStyle(fontSize: AppText.s, color: AppColors.muted)),
              ]),
            ),
            _RoundButton(
              key: const Key('people-minus'),
              icon: Icons.remove,
              onTap: _people > 1 ? () => setState(() => _people--) : null,
            ),
            SizedBox(
              width: 40,
              child: Text(westernDigits('$_people'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: AppText.xl, fontWeight: FontWeight.w700)),
            ),
            _RoundButton(
              key: const Key('people-plus'),
              icon: Icons.add,
              onTap: _people < maxPeople ? () => setState(() => _people++) : null,
            ),
          ]),
        ),
        const SizedBox(height: 18),
        Text(t.planHowPay, style: h),
        const SizedBox(height: 8),
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
            child: _BillingTile(
              key: const Key('bill-monthly'),
              selected: _billing == Billing.monthly,
              title: t.planMonthly,
              price: euro(context, monthly),
              sub: t.planPerMonth,
              onTap: () => setState(() => _billing = Billing.monthly),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _BillingTile(
              key: const Key('bill-yearly'),
              selected: _billing == Billing.yearly,
              title: t.planYearly,
              price: euro(context, yearly),
              sub: t.planPerYear,
              badge: t.planSave(euro(context, yearlySaving(_people))),
              onTap: () => setState(() => _billing = Billing.yearly),
            ),
          ),
        ]),
        const SizedBox(height: 14),
        AppCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(child: Text(t.planFirstPay)),
              Text(euro(context, first),
                  key: const Key('first-pay'),
                  style: const TextStyle(fontSize: AppText.xl, fontWeight: FontWeight.w700)),
            ]),
            const SizedBox(height: 4),
            Text(
                _billing == Billing.monthly
                    ? t.planThenMonthly3(euro(context, monthly))
                    : t.planThenYearly(euro(context, monthly)),
                style: const TextStyle(fontSize: AppText.s, color: AppColors.muted)),
          ]),
        ),
        const SizedBox(height: 14),
        for (final rule in [
          _billing == Billing.monthly ? t.planRuleMonthly : t.planRuleYearly,
          t.planRuleNew,
          t.planRuleCap(mattersPerPerson, mattersPerFamily),
          if (_billing == Billing.monthly) t.planRuleEarlyCancel(euro(context, postPrice)),
          // Round 18 (owner): the unused-consultation line left the plans
          // screen; the rule stays in the AGB.
          t.planRuleWiderruf,
          t.planRuleUnpaid,
        ])
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Padding(
                padding: EdgeInsets.only(top: 7),
                child: Icon(Icons.circle, size: 6, color: AppColors.muted),
              ),
              const SizedBox(width: 8),
              Expanded(
                  child: Text(rule,
                      style: const TextStyle(fontSize: AppText.s, color: AppColors.muted, height: 1.5))),
            ]),
          ),
        const SizedBox(height: 14),
        if (!subscribed)
          EarlyStartCheck(
            value: _earlyStart,
            onChanged: (v) => setState(() => _earlyStart = v),
          ),
        // Payments not live yet (owner round 14): "بدي اشترك" goes to the
        // office as a request; the office switches the plan on after payment.
        FilledButton(
          key: const Key('plan-subscribe'),
          onPressed: subscribed || _sending || !_earlyStart ? null : () => _ask(t),
          child: Text(subscribed ? t.setSubActive : (paymentsLive ? t.planSoon : t.planWant)),
        ),
        const SizedBox(height: 6),
        Text(paymentsLive ? t.planSoonNote : t.planWantNote,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: AppText.s, color: AppColors.muted)),
        // §312k BGB: the cancel entry is always reachable from here.
        const SizedBox(height: 6),
        if (ref.watch(cancelReceiptProvider) case final c?)
          Text(t.cancelledOn(formatDateIn(localeTag(context), numericDate, c.effective)),
              key: const Key('plan-cancelled'),
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: AppText.s, color: AppColors.error, fontWeight: FontWeight.w700)),
        TextButton.icon(
          key: const Key('plan-cancel-entry'),
          onPressed: () => context.push('/cancel-subscription'),
          icon: const Icon(Icons.cancel_outlined),
          label: Text(t.cancelEntry),
        ),
      ]),
    );
  }
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({super.key, required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Material(
        color: onTap == null ? AppColors.line : AppColors.primary,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Icon(icon, color: Colors.white, size: 20),
          ),
        ),
      );
}

class _BillingTile extends StatelessWidget {
  const _BillingTile({
    super.key,
    required this.selected,
    required this.title,
    required this.price,
    required this.sub,
    required this.onTap,
    this.badge,
  });

  final bool selected;
  final String title;
  final String price;
  final String sub;
  final String? badge;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
        color: selected ? AppColors.softBlue : AppColors.card,
        borderRadius: BorderRadius.circular(AppRadius.tile),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.tile),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadius.tile),
              border: Border.all(
                color: selected ? AppColors.primary : AppColors.line,
                width: selected ? 1.5 : 1,
              ),
            ),
            child: Column(children: [
              Text(
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  color: AppColors.primaryStrong,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                price,
                style: const TextStyle(
                  fontSize: AppText.xl,
                  fontWeight: FontWeight.w800,
                  color: AppColors.ink,
                ),
              ),
              Text(
                sub,
                style: const TextStyle(fontSize: AppText.xs, color: AppColors.muted),
              ),
              if (badge != null) ...[
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                      color: AppColors.okSoft, borderRadius: BorderRadius.circular(20)),
                  child: Text(badge!,
                      style: const TextStyle(
                          fontSize: AppText.xs, fontWeight: FontWeight.w700, color: AppColors.ok)),
                ),
              ],
            ]),
          ),
        ),
      );
}

/// Test version only: lets the owner see the app as a subscriber
/// (voice messages, free arranging) before payments exist.
class SubscriberTestSwitch extends ConsumerWidget {
  const SubscriberTestSwitch({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final on = ref.watch(isSubscriberProvider);
    return Material(
      color: AppColors.softBlue,
      borderRadius: BorderRadius.circular(AppRadius.card),
      clipBehavior: Clip.antiAlias,
      child: SwitchListTile(
        key: const Key('sub-test'),
        value: on,
        onChanged: (v) => ref.read(isSubscriberProvider.notifier).setTest(v),
        title: Text(t.subTest, style: const TextStyle(fontWeight: FontWeight.w700)),
        subtitle: Text(on ? t.subTestOn : t.subTestOff, style: const TextStyle(fontSize: AppText.s)),
      ),
    );
  }
}
