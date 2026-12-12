import '../auth/auth_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app_flavor.dart';
import '../../core/format.dart';
import '../../core/design/hulul_design.dart';
import '../../core/theme/app_icons.dart';
import '../../l10n/app_localizations.dart';
import '../auth/account_tile.dart';
import '../legal/legal_screen.dart';
import 'push_status_tile.dart';
import '../legal/legal_texts.dart';
import '../office/ui/provider_applications.dart';
import '../office/ui/staff_screen.dart' show isAdminRoleProvider;
import '../providers/data/provider_application.dart';
import '../profile/data/profile_repository.dart';
import '../subscription/data/subscription_state.dart';
import '../requests/data/requests_repository.dart';
import '../requests/data/service_request.dart';
import '../subscription/domain/plan_rules.dart';

const appVersion = '0.1.0';

/// "حسابي" in 3 groups (owner 2026-11-23: calmer): you, work with us,
/// help & legal. Legal texts folded into one row.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final partner = ref.watch(myPartnerProvider) != null;

    final office = isAdminApp;
    final canvas = office ? HululDesign.officeCanvas : HululDesign.clientCanvas;
    final ink = office ? HululDesign.officeInk : HululDesign.clientInk;
    final muted = office ? HululDesign.officeMuted : HululDesign.clientMuted;
    return Scaffold(
      backgroundColor: canvas,
      appBar: AppBar(
        backgroundColor: canvas,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: Text(
          t.navSettings,
          style: TextStyle(color: ink, fontWeight: FontWeight.w800),
        ),
        leading: context.canPop()
            ? null
            : IconButton(
                key: const Key('settings-home'),
                icon: const BackButtonIcon(),
                onPressed: () => context.go('/'),
              ),
      ),
      body: ListView(
        padding: const EdgeInsetsDirectional.fromSTEB(16, 12, 16, 25),
        children: <Widget>[
          const _ProfileHeader(),
          const SizedBox(height: 12),
          const AccountTile(),
          const PushStatusTile(),
          // Admin app (owner 2026-12-01): no personal info, papers,
          // consents or legal pages; the office panel is on the home page.
          if (!isAdminApp) _Group(title: t.setYou, tiles: [
            // Round 14: "معلوماتي" left حسابي (it lives in أوراقي).
            // Admin app (2026-11-26): no client plans or partner sign-up.
            if (!isAdminApp) _Row(
              key: const Key('settings-plans'),
              icon: Ph.crownSimple,
              gold: true,
              title: t.planTile,
              sub: t.planTileSub,
              onTap: () => context.push('/plans'),
            ),
            // §312k BGB: the cancel button is always reachable here.
            if (!isAdminApp) _Row(
              key: const Key('settings-cancel'),
              icon: Ph.calendarCheck,
              title: t.cancelEntry,
              sub: ref.watch(cancelReceiptProvider) == null
                  ? t.cancelEntrySub
                  : t.cancelledOn(formatDateIn(
                      localeTag(context), numericDate, ref.watch(cancelReceiptProvider)!.effective)),
              onTap: () => context.push('/cancel-subscription'),
            ),
          ]),
          if (!isAdminApp) _Group(title: t.setWork, tiles: [
            if (partner)
              _Row(
                key: const Key('settings-partner'),
                icon: Ph.trayDuo,
                gold: true,
                title: t.partnerTile,
                sub: t.partnerTileSub,
                onTap: () => context.push('/partner'),
              )
            else
              _Row(
                key: const Key('settings-provider'),
                icon: Ph.translate,
                title: t.provTile,
                sub: t.provTileSub,
                onTap: () => context.push('/provider'),
              ),
            if (partner)
              _Row(
                key: const Key('settings-provider'),
                icon: Ph.translate,
                title: t.provTitle,
                onTap: () => context.push('/provider'),
              ),
          ]),
          // Admin app: partner sign-ups are decided here (round 13).
          if (isAdminApp) const ProviderApplications(),
          // Owner round 14: only the admin adds assistants.
          if (isAdminApp && ref.watch(isAdminRoleProvider))
            _Group(title: t.staffTitle, tiles: [
              _Row(
                key: const Key('settings-staff'),
                icon: Ph.identificationBadge,
                title: t.staffTitle,
                sub: t.staffSub,
                onTap: () => context.push('/staff'),
              ),
            ]),
          if (!isAdminApp) _Group(title: t.setHelp, tiles: [
            _Row(
              key: const Key('settings-help'),
              icon: Ph.lifebuoy,
              title: t.helpTitle,
              sub: t.helpTileSub,
              onTap: () => context.push('/help'),
            ),
            _Row(
              key: const Key('settings-consents'),
              icon: Ph.shieldCheck,
              title: t.consentTitle,
              onTap: () => context.push('/consents'),
            ),
            Theme(
              data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
              child: ExpansionTile(
                key: const Key('settings-legal'),
                leading: const _IconDisc(icon: Ph.gavel),
                title: Text(t.legalSection),
                childrenPadding: const EdgeInsetsDirectional.only(start: 16),
                children: [
                  for (final d in LegalDoc.values)
                    ListTile(
                      key: ValueKey('legal-${d.name}'),
                      dense: true,
                      leading: Icon(legalIcon(d), color: muted, size: 20),
                      title: Text(legalTitle(t, d)),
                      trailing: Icon(
                        Directionality.of(context) == TextDirection.rtl ? Icons.chevron_left : Icons.chevron_right,
                      ),
                      onTap: () => context.push('/legal/${d.name}'),
                    ),
                ],
              ),
            ),
          ]),
          const SizedBox(height: 8),
          // The office account is not deleted from inside the office app.
          if (!isAdminApp) ...[
            const DeleteAccountButton(),
            const SizedBox(height: AppSpace.s),
          ],
          Center(
            child: Text('${t.appName} · ${t.version(appVersion)}\n${t.privateOfficeNote}\n${t.osmAttribution}',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 11, color: muted, height: 1.5)),
          ),
        ],
      ),
    );
  }
}

/// A titled white card holding rows, thin lines between them.
class _Group extends StatelessWidget {
  const _Group({required this.title, required this.tiles});

  final String title;
  final List<Widget> tiles;

  @override
  Widget build(BuildContext context) {
    final office = isAdminApp;
    final ink = office ? HululDesign.officeInk : HululDesign.clientInk;
    final surface = office
        ? HululDesign.officeSurface
        : HululDesign.clientSurface;
    final line = office ? HululDesign.officeLine : HululDesign.clientLine;

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          HululSectionHeading(
            title: title,
            color: ink,
          ),
          HululPanel(
            padding: EdgeInsets.zero,
            color: surface,
            borderColor: line,
            child: Column(
              children: [
                for (var index = 0; index < tiles.length; index++) ...[
                  if (index > 0)
                    Padding(
                      padding: const EdgeInsetsDirectional.only(
                        start: 66,
                        end: 14,
                      ),
                      child: Divider(height: 1, color: line),
                    ),
                  tiles[index],
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({
    super.key,
    required this.icon,
    required this.title,
    this.sub,
    this.gold = false,
    required this.onTap,
  });

  final DuoIconData icon;
  final String title;
  final String? sub;
  final bool gold;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final office = isAdminApp;
    final ink = office ? HululDesign.officeInk : HululDesign.clientInk;
    final muted = office ? HululDesign.officeMuted : HululDesign.clientMuted;
    final arrow = Directionality.of(context) == TextDirection.rtl
        ? Icons.chevron_left
        : Icons.chevron_right;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(13, 12, 13, 12),
          child: Row(
            children: [
              _IconDisc(icon: icon, gold: gold),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        color: ink,
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                      ),
                    ),
                    if (sub != null) ...[
                      const SizedBox(height: 3),
                      Text(
                        sub!,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: muted,
                          fontSize: 11,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(arrow, color: muted, size: 20),
            ],
          ),
        ),
      ),
    );
  }
}

/// Round soft disc behind a two-tone icon (gold disc for the paid plan / partner).
class _IconDisc extends StatelessWidget {
  const _IconDisc({required this.icon, this.gold = false});

  final DuoIconData icon;
  final bool gold;

  @override
  Widget build(BuildContext context) {
    final office = isAdminApp;
    final background = office
        ? (gold ? const Color(0xFFE4EDF4) : HululDesign.officeRaised)
        : (gold ? const Color(0xFFE9E5D9) : HululDesign.clientRaised);
    final primary =
        office ? HululDesign.officePrimary : HululDesign.clientPrimary;
    return Container(
      width: 41,
      height: 41,
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(12),
      ),
      alignment: Alignment.center,
      child: DuoIcon(
        icon,
        size: 21,
        color: primary,
        shapeColor: primary,
        shapeOpacity: gold ? 0.65 : 0.25,
      ),
    );
  }
}

/// Navy card on top of حسابي (owner 2026-11-25 "stronger screens"): first
/// letter in a gold disc, name, e-mail and the subscription state.
class _ProfileHeader extends ConsumerWidget {
  const _ProfileHeader();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final email = ref.watch(authEmailProvider).value;
    final name = ref.watch(profileProvider).value?.name.trim() ?? '';
    final subscriber = ref.watch(isSubscriberProvider);
    final initial = name.isNotEmpty ? name.characters.first : '';
    final office = isAdminApp;
    final ink = office ? HululDesign.officeInk : HululDesign.clientInk;
    final muted = office ? HululDesign.officeMuted : HululDesign.clientMuted;
    final primary =
        office ? HululDesign.officePrimary : HululDesign.clientPrimary;
    final raised =
        office ? HululDesign.officeRaised : HululDesign.clientRaised;

    return HululPanel(
      key: const Key('settings-header'),
      padding: const EdgeInsets.all(16),
      color: office ? HululDesign.officeSurface : HululDesign.clientSurface,
      borderColor: office ? HululDesign.officeLine : HululDesign.clientLine,
      child: Row(
        children: [
          Container(
            width: 55,
            height: 55,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: raised,
              borderRadius: BorderRadius.circular(17),
            ),
            child: initial.isEmpty
                ? Icon(Icons.person_rounded, color: primary, size: 30)
                : Text(
                    initial,
                    style: TextStyle(
                      color: primary,
                      fontSize: 25,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name.isEmpty ? t.setGuest : name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: ink,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  email ?? t.setGuestSub,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: muted, fontSize: 11),
                ),
                if (!office) ...[
                  const SizedBox(height: 8),
                  HululStatusTag(
                    key: const Key('settings-header-plan'),
                    label: subscriber ? t.setSubActive : t.setSubNone,
                    foreground: subscriber
                        ? (office
                            ? HululDesign.officeSuccess
                            : HululDesign.clientSuccess)
                        : primary,
                    background: subscriber
                        ? (office
                            ? HululDesign.officeSuccessBg
                            : HululDesign.clientSuccessBg)
                        : raised,
                  ),
                  if (subscriber) ...[
                    const SizedBox(height: 6),
                    Text(
                      t.planUsed(
                        mattersThisMonth(
                          [
                            for (final request
                                in ref.watch(requestsProvider).value ??
                                    const <ServiceRequest>[])
                              request.createdAt,
                          ],
                          DateTime.now(),
                        ),
                        mattersCap(ref.watch(subscriptionPeopleProvider)),
                      ),
                      key: const Key('settings-plan-used'),
                      style: TextStyle(color: muted, fontSize: 10),
                    ),
                  ],
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileHeader extends ConsumerWidget {
  const _ProfileHeader();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final email = ref.watch(authEmailProvider).value;
    final name = ref.watch(profileProvider).value?.name.trim() ?? '';
    final sub = ref.watch(isSubscriberProvider);
    final initial = name.isNotEmpty ? name.characters.first : '';
    return Container(
      key: const Key('settings-header'),
      padding: const EdgeInsets.all(16),
      // Light look (owner 2026-12-02): soft blue, no dark block.
      decoration: BoxDecoration(
        color: AppColors.softBlue,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.line),
        boxShadow: appShadow,
      ),
      child: Row(children: [
        Container(
          width: 56,
          height: 56,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: AppColors.card,
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.line),
          ),
          child: initial.isEmpty
              ? const Icon(Icons.person_rounded, color: AppColors.primary, size: 30)
              : Text(
                  initial,
                  style: const TextStyle(
                    color: AppColors.primaryStrong,
                    fontSize: AppText.xxl,
                    fontWeight: FontWeight.w800,
                  ),
                ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(name.isEmpty ? t.setGuest : name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    color: AppColors.ink, fontSize: AppText.xl, fontWeight: FontWeight.w800)),
            Text(email ?? t.setGuestSub,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: AppColors.muted, fontSize: AppText.s)),
            if (!isAdminApp) const SizedBox(height: 8),
            // Status only (phase 8, 2026-11-26): the row "اشتراك حلول" below
            // is the one way to the plans page.
            if (!isAdminApp) Container(
                key: const Key('settings-header-plan'),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: sub ? AppColors.okSoft : AppColors.softBlue,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(sub ? t.setSubActive : t.setSubNone,
                    style: TextStyle(
                        color: sub ? AppColors.okInk : AppColors.primaryStrong,
                        fontSize: AppText.s,
                        fontWeight: FontWeight.w700)),
              ),
            // Owner round 14: "استعملت X من 10 هالشهر" for subscribers.
            if (!isAdminApp && sub) ...[
              const SizedBox(height: 6),
              Text(
                  t.planUsed(
                      mattersThisMonth(
                          [for (final r in ref.watch(requestsProvider).value ?? const <ServiceRequest>[]) r.createdAt],
                          DateTime.now()),
                      mattersCap(ref.watch(subscriptionPeopleProvider))),
                  key: const Key('settings-plan-used'),
                  style: const TextStyle(color: AppColors.muted, fontSize: AppText.s)),
            ],
          ]),
        ),
      ]),
    );
  }
}
