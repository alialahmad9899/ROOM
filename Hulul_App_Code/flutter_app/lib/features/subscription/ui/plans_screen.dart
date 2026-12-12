import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design/hulul_design.dart';
import '../../../core/early_start_check.dart';
import '../../../core/format.dart';
import '../../../core/server_config.dart';
import '../../../l10n/app_localizations.dart';
import '../../consult/ui/consult_labels.dart';
import '../../requests/data/requests_repository.dart';
import '../../requests/data/service_request.dart';
import '../data/subscription_state.dart';
import '../domain/plan_rules.dart';

/// Subscription choice and transparent pricing for the whole family.
/// Until server payments are enabled, the action creates a request for the office.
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
              _people,
              _billing == Billing.monthly ? t.planMonthly : t.planYearly,
              euros,
            ),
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
    final receipt = ref.watch(cancelReceiptProvider);

    return Scaffold(
      backgroundColor: HululDesign.clientCanvas,
      appBar: AppBar(
        title: Text(t.planTitle),
        backgroundColor: HululDesign.clientCanvas,
        foregroundColor: HululDesign.clientInk,
        elevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsetsDirectional.fromSTEB(18, 8, 18, 28),
        children: [
          if (!serverConfigured) ...[
            const SubscriberTestSwitch(),
            const SizedBox(height: 18),
          ],
          _PlanIntro(
            title: t.planHero,
            subtitle: t.planHeroSub,
            benefits: [t.planInc1, t.planInc2, t.planConsultPaid, t.planInc4],
          ),
          const SizedBox(height: 26),
          HululSectionHeading(
            title: t.planPeople,
            description: t.planPeopleSub(
              euro(context, basePrice),
              euro(context, memberPrice),
            ),
          ),
          _PeopleSelector(
            people: _people,
            onDecrease: _people > 1 ? () => setState(() => _people--) : null,
            onIncrease: _people < maxPeople ? () => setState(() => _people++) : null,
          ),
          const SizedBox(height: 25),
          HululSectionHeading(
            title: t.planHowPay,
            description: t.planHeroSub,
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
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
            ],
          ),
          const SizedBox(height: 18),
          _PaymentSummary(
            title: t.planFirstPay,
            amount: euro(context, first),
            continuation: _billing == Billing.monthly
                ? t.planThenMonthly3(euro(context, monthly))
                : t.planThenYearly(euro(context, monthly)),
          ),
          const SizedBox(height: 24),
          HululSectionHeading(title: t.planTitle),
          _PlanRules(
            rules: [
              _billing == Billing.monthly ? t.planRuleMonthly : t.planRuleYearly,
              t.planRuleNew,
              t.planRuleCap(mattersPerPerson, mattersPerFamily),
              if (_billing == Billing.monthly)
                t.planRuleEarlyCancel(euro(context, postPrice)),
              t.planRuleWiderruf,
              t.planRuleUnpaid,
            ],
          ),
          const SizedBox(height: 18),
          if (!subscribed) ...[
            EarlyStartCheck(
              value: _earlyStart,
              onChanged: (value) => setState(() => _earlyStart = value),
            ),
            const SizedBox(height: 12),
          ],
          FilledButton(
            key: const Key('plan-subscribe'),
            style: FilledButton.styleFrom(
              backgroundColor: HululDesign.clientPrimary,
              foregroundColor: Colors.white,
              minimumSize: const Size.fromHeight(52),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(HululDesign.radiusMedium),
              ),
            ),
            onPressed: subscribed || _sending || !_earlyStart ? null : () => _ask(t),
            child: _sending
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                  )
                : Text(subscribed ? t.setSubActive : (paymentsLive ? t.planSoon : t.planWant)),
          ),
          const SizedBox(height: 9),
          Text(
            paymentsLive ? t.planSoonNote : t.planWantNote,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: HululDesign.clientMuted,
              fontSize: 12,
              height: 1.5,
            ),
          ),
          if (receipt case final c?) ...[
            const SizedBox(height: 12),
            HululPanel(
              color: HululDesign.clientSuccessBg,
              borderColor: HululDesign.clientSuccessBg,
              child: Text(
                t.cancelledOn(formatDateIn(localeTag(context), numericDate, c.effective)),
                key: const Key('plan-cancelled'),
                style: const TextStyle(
                  color: HululDesign.clientSuccess,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
          const SizedBox(height: 8),
          TextButton.icon(
            key: const Key('plan-cancel-entry'),
            style: TextButton.styleFrom(foregroundColor: HululDesign.clientAccent),
            onPressed: () => context.push('/cancel-subscription'),
            icon: const Icon(Icons.event_busy_outlined),
            label: Text(t.cancelEntry),
          ),
        ],
      ),
    );
  }
}

class _PlanIntro extends StatelessWidget {
  const _PlanIntro({
    required this.title,
    required this.subtitle,
    required this.benefits,
  });

  final String title;
  final String subtitle;
  final List<String> benefits;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: HululDesign.clientPrimaryDeep,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.verified_user_outlined, color: Color(0xFFD8E8D9), size: 27),
            const SizedBox(height: 15),
            Text(
              title,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 23,
                height: 1.25,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 7),
            Text(
              subtitle,
              style: const TextStyle(color: Color(0xFFE0EAE2), height: 1.5),
            ),
            const SizedBox(height: 18),
            for (final benefit in benefits)
              Padding(
                padding: const EdgeInsets.only(bottom: 9),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.check, color: Color(0xFFBBD8C0), size: 18),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Text(
                        benefit,
                        style: const TextStyle(color: Colors.white, height: 1.4),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      );
}

class _PeopleSelector extends StatelessWidget {
  const _PeopleSelector({
    required this.people,
    required this.onDecrease,
    required this.onIncrease,
  });

  final int people;
  final VoidCallback? onDecrease;
  final VoidCallback? onIncrease;

  @override
  Widget build(BuildContext context) => HululPanel(
        padding: const EdgeInsetsDirectional.fromSTEB(16, 15, 16, 15),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    AppLocalizations.of(context).planPeopleCount(people, people - 1),
                    style: const TextStyle(
                      color: HululDesign.clientInk,
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    AppLocalizations.of(context).planPeopleSub(
                      euro(context, basePrice),
                      euro(context, memberPrice),
                    ),
                    style: const TextStyle(color: HululDesign.clientMuted, fontSize: 11),
                  ),
                ],
              ),
            ),
            _RoundButton(key: const Key('people-minus'), icon: Icons.remove, onTap: onDecrease),
            SizedBox(
              width: 42,
              child: Text(
                westernDigits('$people'),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: HululDesign.clientInk,
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            _RoundButton(key: const Key('people-plus'), icon: Icons.add, onTap: onIncrease),
          ],
        ),
      );
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({super.key, required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Material(
        color: onTap == null ? HululDesign.clientLine : HululDesign.clientPrimary,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(
            width: 36,
            height: 36,
            child: Icon(icon, color: Colors.white, size: 19),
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
        color: selected ? HululDesign.clientRaised : HululDesign.clientSurface,
        borderRadius: BorderRadius.circular(HululDesign.radiusMedium),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(HululDesign.radiusMedium),
          child: Container(
            constraints: const BoxConstraints(minHeight: 150),
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 15),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(HululDesign.radiusMedium),
              border: Border.all(
                color: selected ? HululDesign.clientPrimary : HululDesign.clientLine,
                width: selected ? 2 : 1,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        style: const TextStyle(
                          color: HululDesign.clientInk,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    Icon(
                      selected ? Icons.radio_button_checked : Icons.radio_button_off,
                      color: selected ? HululDesign.clientPrimary : HululDesign.clientMuted,
                      size: 19,
                    ),
                  ],
                ),
                const SizedBox(height: 17),
                Text(
                  price,
                  style: const TextStyle(
                    color: HululDesign.clientPrimaryDeep,
                    fontSize: 25,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  sub,
                  style: const TextStyle(color: HululDesign.clientMuted, fontSize: 11),
                ),
                if (badge != null) ...[
                  const SizedBox(height: 10),
                  HululStatusTag(
                    label: badge!,
                    foreground: HululDesign.clientSuccess,
                    background: HululDesign.clientSuccessBg,
                  ),
                ],
              ],
            ),
          ),
        ),
      );
}

class _PaymentSummary extends StatelessWidget {
  const _PaymentSummary({
    required this.title,
    required this.amount,
    required this.continuation,
  });

  final String title;
  final String amount;
  final String continuation;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(17),
        decoration: BoxDecoration(
          color: HululDesign.clientSurface,
          border: Border(
            top: BorderSide(color: HululDesign.clientPrimary, width: 3),
            bottom: BorderSide(color: HululDesign.clientLine),
            left: BorderSide(color: HululDesign.clientLine),
            right: BorderSide(color: HululDesign.clientLine),
          ),
          borderRadius: BorderRadius.circular(HululDesign.radiusMedium),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(color: HululDesign.clientMuted, fontSize: 12)),
            const SizedBox(height: 7),
            Text(
              amount,
              key: const Key('first-pay'),
              style: const TextStyle(
                color: HululDesign.clientInk,
                fontSize: 30,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              continuation,
              style: const TextStyle(
                color: HululDesign.clientMuted,
                fontSize: 12,
                height: 1.4,
              ),
            ),
          ],
        ),
      );
}

class _PlanRules extends StatelessWidget {
  const _PlanRules({required this.rules});
  final List<String> rules;

  @override
  Widget build(BuildContext context) => Column(
        children: [
          for (var i = 0; i < rules.length; i++)
            Padding(
              padding: const EdgeInsetsDirectional.only(bottom: 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${i + 1}.',
                    style: const TextStyle(
                      color: HululDesign.clientAccent,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Text(
                      rules[i],
                      style: const TextStyle(
                        color: HululDesign.clientMuted,
                        fontSize: 12,
                        height: 1.5,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      );
}

/// Test-only switch for previewing subscriber features before live payments.
class SubscriberTestSwitch extends ConsumerWidget {
  const SubscriberTestSwitch({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final on = ref.watch(isSubscriberProvider);
    return HululPanel(
      color: HululDesign.clientRaised,
      borderColor: HululDesign.clientLine,
      padding: const EdgeInsetsDirectional.fromSTEB(14, 5, 10, 5),
      child: SwitchListTile(
        key: const Key('sub-test'),
        contentPadding: EdgeInsets.zero,
        value: on,
        activeTrackColor: HululDesign.clientPrimary,
        onChanged: (value) => ref.read(isSubscriberProvider.notifier).setTest(value),
        title: Text(
          t.subTest,
          style: const TextStyle(
            color: HululDesign.clientInk,
            fontWeight: FontWeight.w700,
          ),
        ),
        subtitle: Text(
          on ? t.subTestOn : t.subTestOff,
          style: const TextStyle(color: HululDesign.clientMuted, fontSize: 11),
        ),
      ),
    );
  }
}
