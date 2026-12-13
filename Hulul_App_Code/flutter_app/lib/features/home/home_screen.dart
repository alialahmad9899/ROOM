import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/berlin_time.dart';
import '../../core/design/hulul_design.dart';
import '../../core/hidden_services.dart';
import '../../core/router/app_router.dart' show SettingsIconButton;
import '../../core/widgets/hulul_mark.dart';
import '../../l10n/app_localizations.dart';
import '../consult/data/booking.dart';
import '../consult/data/bookings_repository.dart';
import '../consult/domain/booking_rules.dart';
import '../notifications/inbox.dart';
import '../profile/data/profile_repository.dart';
import '../settings/language_button.dart';
import '../settings/locale_controller.dart';
import '../subscription/data/subscription_state.dart';
import '../subscription/domain/plan_rules.dart' show basePrice;
import '../wallet/data/wallet_repository.dart';
import '../wallet/domain/wallet_rules.dart';
import 'announcement_card.dart';

/// Earliest free office consultation (10 min) today or tomorrow.
/// Uses the same slot rules as the booking screen.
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
      final slot = slots.first;
      final time =
          '${slot.hour.toString().padLeft(2, '0')}:${slot.minute.toString().padLeft(2, '0')}';
      return '${i == 0 ? t.homeToday : t.homeTomorrow} ${t.homeAtHour} $time';
    }
  }
  return null;
}

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final now = DateTime.now();

    // Watch wallet changes, but inspect only the expiry index. The wallet may
    // remain PIN-locked and its private document contents are never opened here.
    ref.watch(walletProvider);
    final papersEnding = readExpiryIndex(ref.watch(sharedPreferencesProvider))
        .where((entry) => {
              ExpiryState.soon,
              ExpiryState.expired,
            }.contains(expiryOf(entry, now)))
        .length;

    final nextConsultation = _nextConsult(ref, t);
    final name =
        ref.watch(profileProvider).value?.name.trim().split(' ').first ?? '';

    return Scaffold(
      backgroundColor: HululDesign.clientCanvas,
      appBar: AppBar(
        backgroundColor: HululDesign.clientCanvas,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        titleSpacing: MediaQuery.sizeOf(context).width < 400 ||
                MediaQuery.textScalerOf(context).scale(16) > 18
            ? 8
            : 20,
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const HululMark(key: Key('home-logo'), height: 28),
            const SizedBox(width: 9),
            if (MediaQuery.sizeOf(context).width >= 420 &&
                MediaQuery.textScalerOf(context).scale(16) <= 18)
              Flexible(
                child: Text.rich(
                  TextSpan(children: [
                    TextSpan(
                      text: t.brandA,
                      style: const TextStyle(
                        color: HululDesign.clientInk,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    TextSpan(
                      text: ' ${t.brandB}',
                      style: const TextStyle(
                        color: HululDesign.clientPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ]),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
          ],
        ),
        actions: [
          const InboxBell(),
          const LanguageButton(),
          const SettingsIconButton(),
          SizedBox(width: MediaQuery.sizeOf(context).width < 400 ? 0 : 6),
        ],
      ),
      body: ListView(
        padding: const EdgeInsetsDirectional.fromSTEB(20, 12, 20, 30),
        children: [
          Text(
            name.isEmpty ? t.homeHi : t.homeHiName(name),
            key: const Key('home-greeting'),
            style: const TextStyle(
              color: HululDesign.clientInk,
              fontSize: 26,
              fontWeight: FontWeight.w800,
              height: 1.25,
            ),
          ),
          const SizedBox(height: 7),
          Text(
            t.homeAsk,
            style: const TextStyle(
              color: HululDesign.clientMuted,
              fontSize: 15,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 20),

          // Search is a way into the service catalogue, not a decorative field.
          HululPanel(
            key: const Key('home-search'),
            padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 15),
            onTap: () => context.push('/directory'),
            child: Row(
              children: [
                const Icon(Icons.search, color: HululDesign.clientMuted, size: 22),
                const SizedBox(width: 11),
                Expanded(
                  child: Text(
                    t.homeSearchHint,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: HululDesign.clientMuted,
                      fontSize: 14,
                    ),
                  ),
                ),
                Icon(
                  Directionality.of(context) == TextDirection.rtl
                      ? Icons.chevron_left
                      : Icons.chevron_right,
                  size: 20,
                  color: HululDesign.clientMuted,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const AnnouncementCard(),

          if (papersEnding > 0) ...[
            const SizedBox(height: 14),
            HululPanel(
              key: const Key('home-papers-warn'),
              color: HululDesign.clientWarningBg,
              borderColor: HululDesign.clientWarningBg,
              padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 14),
              onTap: () => context.go('/wallet'),
              child: Row(
                children: [
                  const Icon(
                    Icons.description_outlined,
                    color: HululDesign.clientWarning,
                    size: 23,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      t.homePapersWarn,
                      style: const TextStyle(
                        color: HululDesign.clientWarning,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        height: 1.4,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Icon(
                    Icons.arrow_forward_ios_rounded,
                    color: HululDesign.clientWarning,
                    size: 15,
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: 22),

          // A single next step gives a new user a clear entry point.
          HululPanel(
            color: HululDesign.clientPrimaryDeep,
            borderColor: HululDesign.clientPrimaryDeep,
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 17),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.near_me_outlined,
                      color: Color(0xFFCFE2D4),
                      size: 19,
                    ),
                    const SizedBox(width: 7),
                    Text(
                      t.homeAllServices,
                      style: const TextStyle(
                        color: Color(0xFFCFE2D4),
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 9),
                Text(
                  t.homeMainLetter,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  t.homeHeroSub,
                  style: const TextStyle(
                    color: Color(0xFFE1EBE4),
                    fontSize: 13,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 15),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: FilledButton(
                    key: const Key('home-letter'),
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFFFFFDFA),
                      foregroundColor: HululDesign.clientPrimaryDeep,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 12,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: () => context.push('/new-request'),
                    child: Text(
                      t.homeMainLetter,
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 26),

          HululSectionHeading(
            title: t.categoryRequests,
            description: t.categoryRequestsSub,
          ),
          _HomeServiceGroup(
            children: [
              if (showAuthority)
                _HomeService(
                  key: const Key('home-authority'),
                  icon: Icons.account_balance_outlined,
                  title: t.authTile,
                  detail: t.authTileSub,
                  onTap: () => context.push('/authority'),
                ),
              _HomeService(
                key: const Key('home-lawyer'),
                icon: Icons.gavel_outlined,
                title: t.homeLawyer,
                detail: t.homeLawyerSub,
                onTap: () => context.push('/new-request?kind=lawyer'),
              ),
            ],
          ),

          const SizedBox(height: 22),
          HululSectionHeading(
            title: t.categoryAdvice,
            description: t.categoryAdviceSub,
          ),
          _HomeServiceGroup(
            children: [
              _HomeService(
                key: const Key('home-consult'),
                icon: Icons.support_agent,
                title: t.homeBook,
                detail: nextConsultation ?? t.consultSub,
                detailColor: nextConsultation == null
                    ? HululDesign.clientMuted
                    : HululDesign.clientSuccess,
                onTap: () => context.push('/consult'),
              ),
              _HomeService(
                key: const Key('home-help'),
                icon: Icons.help_outline_rounded,
                title: t.homeHelpShort,
                detail: t.homeHelpShortSub,
                onTap: () => context.push('/help'),
              ),
              if (showArrangeEntries)
                _HomeService(
                  key: const Key('home-arrange'),
                  icon: Icons.event_available_outlined,
                  title: t.serviceArrange,
                  detail: t.cardArrangeSub,
                  onTap: () => context.push('/arrange'),
                ),
              if (showAskTranslator)
                _HomeService(
                  key: const Key('home-interpret'),
                  icon: Icons.translate_rounded,
                  title: t.serviceInterpret,
                  detail: t.cardInterpretSub,
                  onTap: () => context.push('/translators'),
                ),
              if (showLetters)
                _HomeService(
                  key: const Key('home-letters'),
                  icon: Icons.edit_note,
                  title: t.lettersTile,
                  detail: t.homeLettersSub,
                  onTap: () => context.push('/letters'),
                ),
            ],
          ),

          const SizedBox(height: 22),
          HululSectionHeading(
            title: t.categoryDirectory,
            description: t.categoryDirectorySub,
          ),
          _HomeServiceGroup(
            children: [
              _HomeService(
                key: const Key('home-directory'),
                icon: Icons.travel_explore_outlined,
                title: t.homeDirectorySection,
                detail: t.homeSearchHint,
                onTap: () => context.push('/directory'),
              ),
            ],
          ),

          if (!ref.watch(isSubscriberProvider)) ...[
            const SizedBox(height: 24),
            _MembershipInvitation(onTap: () => context.push('/plans')),
          ],
          const SizedBox(height: 22),
          Text(
            t.socialNote,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: HululDesign.clientMuted,
              fontSize: 11,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}

class _HomeServiceGroup extends StatelessWidget {
  const _HomeServiceGroup({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => HululPanel(
        padding: EdgeInsets.zero,
        child: Column(
          children: [
            for (var i = 0; i < children.length; i++) ...[
              if (i > 0)
                const Padding(
                  padding: EdgeInsetsDirectional.only(start: 68, end: 14),
                  child: Divider(height: 1, color: HululDesign.clientLine),
                ),
              children[i],
            ],
          ],
        ),
      );
}

class _HomeService extends StatelessWidget {
  const _HomeService({
    super.key,
    required this.icon,
    required this.title,
    required this.detail,
    required this.onTap,
    this.detailColor = HululDesign.clientMuted,
  });

  final IconData icon;
  final String title;
  final String detail;
  final VoidCallback onTap;
  final Color detailColor;

  @override
  Widget build(BuildContext context) => HululActionRow(
        icon: icon,
        title: title,
        detail: detail,
        onTap: onTap,
        accent: HululDesign.clientPrimary,
        iconBackground: HululDesign.clientRaised,
        titleColor: HululDesign.clientInk,
        detailColor: detailColor,
      );
}

class _MembershipInvitation extends StatelessWidget {
  const _MembershipInvitation({required this.onTap});

  final VoidCallback onTap;

  Widget _benefit(String label) => HululStatusTag(
        label: label,
        foreground: HululDesign.clientPrimary,
        background: HululDesign.clientRaised,
      );

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return HululPanel(
      key: const Key('home-plan'),
      onTap: onTap,
      color: const Color(0xFFF0E7DA),
      borderColor: const Color(0xFFE4D7C5),
      padding: const EdgeInsets.all(17),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.workspace_premium_outlined,
                color: HululDesign.clientPrimaryDeep,
                size: 27,
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      t.homePlanTitle,
                      style: const TextStyle(
                        color: HululDesign.clientInk,
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      t.homePlanBody,
                      style: const TextStyle(
                        color: HululDesign.clientMuted,
                        fontSize: 12,
                        height: 1.45,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 13),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              _benefit(t.homePlanChip1),
              _benefit(t.homePlanChip2),
              _benefit(t.homePlanChip3),
            ],
          ),
          const SizedBox(height: 15),
          Row(
            children: [
              Expanded(
                child: Text.rich(
                  TextSpan(children: [
                    TextSpan(
                      text: '$basePrice €',
                      style: const TextStyle(
                        color: HululDesign.clientPrimaryDeep,
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    TextSpan(
                      text: ' ${t.homePlanPerMonth}',
                      style: const TextStyle(
                        color: HululDesign.clientMuted,
                        fontSize: 12,
                      ),
                    ),
                  ]),
                ),
              ),
              Text(
                t.homePlanGo,
                style: const TextStyle(
                  color: HululDesign.clientPrimary,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(width: 4),
              Icon(
                Directionality.of(context) == TextDirection.rtl
                    ? Icons.chevron_left
                    : Icons.chevron_right,
                size: 18,
                color: HululDesign.clientPrimary,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
