import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/router/app_router.dart' show SettingsIconButton;
import '../../core/widgets/hulul_mark.dart';

import 'package:material_ui/material_ui.dart';

import '../notifications/inbox.dart';
import 'announcement_card.dart';
import '../settings/locale_controller.dart';
import '../wallet/data/wallet_repository.dart';
import '../wallet/domain/wallet_rules.dart';
import '../../core/berlin_time.dart';
import '../../core/hidden_services.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_theme.dart';
import '../../l10n/app_localizations.dart';
import '../consult/data/booking.dart';
import '../consult/data/bookings_repository.dart';
import '../consult/domain/booking_rules.dart';
import '../settings/language_button.dart';
import '../subscription/data/subscription_state.dart';
import '../subscription/domain/plan_rules.dart' show basePrice;
import '../profile/data/profile_repository.dart';

const _pageBg = AppColors.background;

/// Earliest free office consultation (10 min) today or tomorrow, as
/// "اليوم 14:30" / "بكرة 10:00"; null while loading or when nothing is free.
/// Same rule as the booking screen (freeSlots), so the home never promises
/// a time the booking screen would not offer.
String? _nextConsult(WidgetRef ref, AppLocalizations t) {
  final now = berlinNow();
  final today = DateTime(now.year, now.month, now.day);
  for (final (i, day) in [today, today.add(const Duration(days: 1))].indexed) {
    final busy = ref.watch(busyDayProvider(day));
    if (!busy.hasValue) return null;
    final slots = freeSlots(
      day: day,
      mode: ConsultMode.office,
      minutes: consultDurations.first,
      existing: busy.value ?? const <Booking>[],
      now: now,
    );
    if (slots.isNotEmpty) {
      final s = slots.first;
      final hm =
          '${s.hour.toString().padLeft(2, '0')}:${s.minute.toString().padLeft(2, '0')}';
      return '${i == 0 ? t.homeToday : t.homeTomorrow} ${t.homeAtHour} $hm';
    }
  }
  return null;
}

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final note = theme.textTheme.bodySmall?.copyWith(color: AppColors.muted);
    final now = DateTime.now();
    // Watch the wallet so the banner updates after changes; read only the
    // end dates (no details, works while the wallet is locked).
    ref.watch(walletProvider);
    final papersEnding = readExpiryIndex(ref.watch(sharedPreferencesProvider))
        .where(
          (e) => {
            ExpiryState.soon,
            ExpiryState.expired,
          }.contains(expiryOf(e, now)),
        )
        .length;
    final next = _nextConsult(ref, t);

    final name =
        ref.watch(profileProvider).value?.name.trim().split(' ').first ?? '';

    return Scaffold(
      // Ice / Modern Tech home: clear hierarchy and service categories.
      backgroundColor: _pageBg,
      appBar: AppBar(
        // Round 20: the logo next to the name.
        title: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            const HululMark(key: Key('home-logo'), height: 28),
            const SizedBox(width: 8),
            BrandTitle(a: t.brandA, b: t.brandB, color: AppColors.primary),
          ]),
        ),
        // Round 11: "حسابي" moved from the bottom bar to this round icon.
        actions: const [InboxBell(), LanguageButton(), SettingsIconButton()],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(AppSpace.m, 18, AppSpace.m, AppSpace.xl),
        children: [
          Text.rich(
            key: const Key('home-greeting'),
            TextSpan(
              children: [
                TextSpan(
                  text: name.isEmpty ? t.homeHi : t.homeHiName(name),
                  style: const TextStyle(
                    color: AppColors.ink,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                TextSpan(
                  text: ' ${t.homeAsk}',
                  style: const TextStyle(color: AppColors.muted),
                ),
              ],
            ),
            style: const TextStyle(fontSize: AppText.xl, height: 1.35),
          ),
          const SizedBox(height: 16),
          _SearchBox(
            hint: t.homeSearchHint,
            onTap: () => context.push('/directory'),
          ),
          const SizedBox(height: 18),
          const AnnouncementCard(),
          if (papersEnding > 0) ...[
            Material(
              color: AppColors.errorSoft,
              borderRadius: BorderRadius.circular(AppRadius.tile),
              child: InkWell(
                key: const Key('home-papers-warn'),
                borderRadius: BorderRadius.circular(AppRadius.tile),
                onTap: () => context.go('/wallet'),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      const Icon(Icons.description_outlined, color: AppColors.error),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          t.homePapersWarn,
                          style: const TextStyle(
                            color: AppColors.error,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      Icon(
                        Directionality.of(context) == TextDirection.rtl
                            ? Icons.chevron_left
                            : Icons.chevron_right,
                        color: AppColors.error,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 18),
          ],
          Text(
            t.homeAllServices,
            style: const TextStyle(
              color: AppColors.ink,
              fontSize: AppText.xl,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 12),
          _ServiceCategoryCard(
            icon: Icons.assignment_outlined,
            title: t.categoryRequests,
            subtitle: t.categoryRequestsSub,
            children: [
              _ServiceAction(
                tapKey: const Key('home-letter'),
                icon: Icons.mail_outline,
                title: t.homeMainLetter,
                subtitle: t.homeHeroSub,
                primary: true,
                onTap: () => context.push('/new-request'),
              ),
              if (showAuthority)
                _ServiceAction(
                  tapKey: const Key('home-authority'),
                  icon: Icons.account_balance_outlined,
                  title: t.authTile,
                  subtitle: t.authTileSub,
                  onTap: () => context.push('/authority'),
                ),
              _ServiceAction(
                tapKey: const Key('home-lawyer'),
                icon: Icons.gavel_outlined,
                title: t.homeLawyer,
                subtitle: t.homeLawyerSub,
                onTap: () => context.push('/new-request?kind=lawyer'),
              ),
            ],
          ),
          _ServiceCategoryCard(
            icon: Icons.support_agent,
            title: t.categoryAdvice,
            subtitle: t.categoryAdviceSub,
            children: [
              _ServiceAction(
                tapKey: const Key('home-consult'),
                icon: Icons.headset_mic_outlined,
                title: t.homeBook,
                subtitle: next ?? t.consultSub,
                positive: next != null,
                onTap: () => context.push('/consult'),
              ),
              _ServiceAction(
                tapKey: const Key('home-help'),
                icon: Icons.medical_services_outlined,
                title: t.homeHelpShort,
                subtitle: t.homeHelpShortSub,
                onTap: () => context.push('/help'),
              ),
              if (showArrangeEntries)
                _ServiceAction(
                  tapKey: const Key('home-arrange'),
                  icon: Icons.event_available_outlined,
                  title: t.serviceArrange,
                  subtitle: t.cardArrangeSub,
                  onTap: () => context.push('/arrange'),
                ),
              if (showAskTranslator)
                _ServiceAction(
                  tapKey: const Key('home-interpret'),
                  icon: Icons.translate,
                  title: t.serviceInterpret,
                  subtitle: t.cardInterpretSub,
                  onTap: () => context.push('/translators'),
                ),
              if (showLetters)
                _ServiceAction(
                  tapKey: const Key('home-letters'),
                  icon: Icons.edit_note,
                  title: t.lettersTile,
                  subtitle: t.homeLettersSub,
                  onTap: () => context.push('/letters'),
                ),
            ],
          ),
          _ServiceCategoryCard(
            icon: Icons.location_on_outlined,
            title: t.categoryDirectory,
            subtitle: t.categoryDirectorySub,
            children: [
              _ServiceAction(
                tapKey: const Key('home-directory'),
                icon: Icons.travel_explore_outlined,
                title: t.homeDirectorySection,
                subtitle: t.homeSearchHint,
                onTap: () => context.push('/directory'),
              ),
            ],
          ),
          if (!ref.watch(isSubscriberProvider)) ...[
            const SizedBox(height: 4),
            const _PlanCard(),
          ],
          const SizedBox(height: 20),
          Text(
            t.socialNote,
            textAlign: TextAlign.center,
            style: note?.copyWith(fontSize: AppText.xs, height: 1.5),
          ),
        ],
      ),
    );
  }
}

/// A category groups related actions so the home screen stays easy to scan.
class _ServiceCategoryCard extends StatelessWidget {
  const _ServiceCategoryCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.children,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: AppCard(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: AppColors.softBlue,
                      borderRadius: BorderRadius.circular(AppRadius.button),
                    ),
                    child: Icon(icon, color: AppColors.primary, size: 23),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: const TextStyle(
                            color: AppColors.ink,
                            fontSize: AppText.l,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          subtitle,
                          style: const TextStyle(
                            color: AppColors.muted,
                            fontSize: AppText.s,
                            height: 1.35,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              for (var i = 0; i < children.length; i++) ...[
                Divider(
                  height: 1,
                  color: AppColors.line,
                  indent: 56,
                ),
                children[i],
              ],
            ],
          ),
        ),
      );
}

/// One clear action inside a service category.
class _ServiceAction extends StatelessWidget {
  const _ServiceAction({
    required this.tapKey,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.primary = false,
    this.positive = false,
  });

  final Key tapKey;
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final bool primary;
  final bool positive;

  @override
  Widget build(BuildContext context) {
    final tint = primary ? AppColors.primary : AppColors.softBlue;
    final iconColor = primary ? Colors.white : AppColors.primary;
    final arrow = Directionality.of(context) == TextDirection.rtl
        ? Icons.chevron_left
        : Icons.chevron_right;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        key: tapKey,
        borderRadius: BorderRadius.circular(AppRadius.button),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 11),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: tint,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(icon, color: iconColor, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        color: AppColors.ink,
                        fontSize: AppText.m,
                        fontWeight: primary ? FontWeight.w800 : FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: positive ? AppColors.ok : AppColors.muted,
                        fontSize: AppText.s,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(arrow, color: AppColors.muted, size: 21),
            ],
          ),
        ),
      ),
    );
  }
}

/// Subscription invitation: a focused brand-gradient card with the key
/// benefits, price and one clear action. Tap anywhere = plans.
class _PlanCard extends StatelessWidget {
  const _PlanCard();

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    Widget point(IconData icon, String text) => Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: AppColors.card,
            borderRadius: BorderRadius.circular(AppRadius.pill),
            border: Border.all(color: AppColors.line),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, size: 16, color: AppColors.primary),
            const SizedBox(width: 6),
            Text(text,
                style: const TextStyle(
                  color: AppColors.ink,
                  fontSize: AppText.s,
                  fontWeight: FontWeight.w600,
                )),
          ]),
        );
    return Material(
      color: Colors.transparent,
      child: Ink(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppRadius.tile + 4),
          color: AppColors.softBlue,
          border: Border.all(color: AppColors.line),
          boxShadow: appShadow,
        ),
        child: InkWell(
          key: const Key('home-plan'),
          borderRadius: BorderRadius.circular(AppRadius.tile + 4),
          onTap: () => context.push('/plans'),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: AppColors.card,
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.line),
                  ),
                  child: const Icon(
                    Icons.workspace_premium_outlined,
                    color: AppColors.primary,
                    size: 25,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(t.homePlanTitle,
                        style: const TextStyle(
                            color: AppColors.ink,
                            fontSize: AppText.l,
                            fontWeight: FontWeight.w800,
                            height: 1.3,
                          )),
                    const SizedBox(height: 4),
                    Text(t.homePlanBody,
                        style: TextStyle(
                            color: AppColors.muted,
                            fontSize: AppText.s,
                            height: 1.45,
                          )),
                  ]),
                ),
              ]),
              const SizedBox(height: 12),
              Wrap(spacing: 6, runSpacing: 6, children: [
                point(Icons.mark_email_read_outlined, t.homePlanChip1),
                point(Icons.support_agent, t.homePlanChip2),
                point(Icons.family_restroom, t.homePlanChip3),
              ]),
              const SizedBox(height: 14),
              Row(children: [
                Expanded(
                  child: Text.rich(TextSpan(children: [
                    TextSpan(
                        text: '$basePrice €',
                        style: const TextStyle(
                          color: AppColors.primaryStrong,
                          fontSize: AppText.xl,
                          fontWeight: FontWeight.w800,
                        )),
                    TextSpan(
                        text: ' ${t.homePlanPerMonth}',
                        style: const TextStyle(color: AppColors.muted, fontSize: AppText.s)),
                  ])),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Text(t.homePlanGo,
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
                    const SizedBox(width: 4),
                    Icon(
                      Directionality.of(context) == TextDirection.rtl ? Icons.chevron_left : Icons.chevron_right,
                      color: Colors.white,
                      size: 20,
                    ),
                  ]),
                ),
              ]),
            ]),
          ),
        ),
      ),
    );
  }
}

/// Search field look (thin line); opens the directory search.
class _SearchBox extends StatelessWidget {
  const _SearchBox({required this.hint, required this.onTap});

  final String hint;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppRadius.tile),
      side: const BorderSide(color: AppColors.line),
    ),
    child: InkWell(
      key: const Key('home-search'),
      borderRadius: BorderRadius.circular(AppRadius.tile),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        child: Row(
          children: [
            const Icon(Icons.search, color: AppColors.muted),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                hint,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.muted,
                  fontSize: AppText.m,
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

