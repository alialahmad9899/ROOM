import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/design/hulul_design.dart';
import '../../../core/hidden_services.dart';
import '../../../core/share_link.dart';
import '../../../l10n/app_localizations.dart';
import '../data/provider_application.dart';
import 'provider_screen.dart' show providerKindLabel, languageLabel, levelLabel;

/// Text that goes with a shared profile link.
String partnerShareText(AppLocalizations t, ProviderApplication p) =>
    t.profileShareText(p.name, providerKindLabel(t, p.kind), partnerLink(p.code).toString());

/// Public profile of an approved translator/specialist. Opened from the
/// directory or from a shared link https://hulul.de/t/<code>.
class PartnerProfileScreen extends ConsumerWidget {
  const PartnerProfileScreen({super.key, required this.code});

  final String code;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final p = partnerByCode(ref.watch(approvedProvidersProvider), code);
    if (p == null) {
      return Scaffold(
        backgroundColor: HululDesign.clientCanvas,
        appBar: AppBar(
          backgroundColor: HululDesign.clientCanvas,
          foregroundColor: HululDesign.clientInk,
          elevation: 0,
          scrolledUnderElevation: 0,
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Container(
                width: 68,
                height: 68,
                decoration: BoxDecoration(
                  color: HululDesign.clientRaised,
                  borderRadius: BorderRadius.circular(22),
                ),
                alignment: Alignment.center,
                child: const Icon(Icons.person_search_rounded,
                    size: 32, color: HululDesign.clientMuted),
              ),
              const SizedBox(height: 16),
              Text(
                t.profileNotFound,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: HululDesign.clientInk,
                  fontSize: 16,
                  height: 1.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 18),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: HululDesign.clientPrimary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 13),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                onPressed: () => context.go('/directory'),
                child: Text(t.dirProviders),
              ),
            ]),
          ),
        ),
      );
    }

    final initials = p.name
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .take(2)
        .map((w) => w[0].toUpperCase())
        .join();
    final wa = whatsappUri(p.phone);
    final founding = p.freeUntil != null && DateTime.now().isBefore(p.freeUntil!);

    return Scaffold(
      backgroundColor: HululDesign.clientCanvas,
      appBar: AppBar(
        backgroundColor: HululDesign.clientCanvas,
        foregroundColor: HululDesign.clientInk,
        elevation: 0,
        scrolledUnderElevation: 0,
        // A shared link may be the app's entry point, so give it a safe home route.
        leading: Navigator.of(context).canPop()
            ? null
            : IconButton(
                key: const Key('profile-home'),
                onPressed: () => context.go('/'),
                icon: const Icon(Icons.home_outlined),
              ),
        actions: [
          IconButton(
            key: const Key('profile-share'),
            tooltip: t.share,
            onPressed: () => shareText(partnerShareText(t, p)),
            icon: const Icon(Icons.share_outlined),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: ListView(
        padding: const EdgeInsetsDirectional.fromSTEB(20, 8, 20, 30),
        children: [
          HululPanel(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
            radius: 26,
            child: Column(
              children: [
                Container(
                  width: 78,
                  height: 78,
                  decoration: BoxDecoration(
                    color: HululDesign.clientRaised,
                    shape: BoxShape.circle,
                    border: Border.all(color: HululDesign.clientLine),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    initials,
                    style: const TextStyle(
                      fontSize: 25,
                      fontWeight: FontWeight.w800,
                      color: HululDesign.clientPrimaryDeep,
                    ),
                  ),
                ),
                const SizedBox(height: 15),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Flexible(
                      child: Text(
                        p.name,
                        key: const Key('profile-name'),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: HululDesign.clientInk,
                          fontSize: 22,
                          height: 1.2,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(width: 7),
                    const Icon(Icons.verified_rounded,
                        color: HululDesign.clientSuccess, size: 21),
                  ],
                ),
                const SizedBox(height: 7),
                Text(
                  '${providerKindLabel(t, p.kind)} · ${p.city}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: HululDesign.clientMuted,
                    fontSize: 13,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 15),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 7,
                  runSpacing: 7,
                  children: [
                    HululStatusTag(
                      label: t.profileChecked,
                      foreground: HululDesign.clientSuccess,
                      background: HululDesign.clientSuccessBg,
                    ),
                    if (p.sworn)
                      HululStatusTag(
                        label: t.intCertifiedTag,
                        foreground: HululDesign.clientPrimaryDeep,
                        background: HululDesign.clientRaised,
                      ),
                    if (p.level != null)
                      HululStatusTag(
                        label: t.levelTag(levelLabel(t, p.level!)),
                        foreground: HululDesign.clientPrimaryDeep,
                        background: HululDesign.clientRaised,
                      ),
                    if (founding)
                      HululStatusTag(
                        label: t.foundingPartner,
                        foreground: HululDesign.clientWarning,
                        background: HululDesign.clientWarningBg,
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          HululSectionHeading(title: t.provLangs),
          HululPanel(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.translate_rounded,
                    color: HululDesign.clientPrimary, size: 21),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    p.languages.map((l) => languageLabel(t, l)).join('، '),
                    style: const TextStyle(
                      color: HululDesign.clientInk,
                      fontSize: 14,
                      height: 1.6,
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (p.address.isNotEmpty) ...[
            const SizedBox(height: 18),
            HululSectionHeading(title: t.provAddress),
            HululPanel(
              padding: EdgeInsets.zero,
              child: InkWell(
                key: const Key('partner-address'),
                borderRadius: BorderRadius.circular(HululDesign.radiusMedium),
                onTap: () => launchUrl(
                  Uri.https('www.google.com', '/maps/search/', {'api': '1', 'query': p.address}),
                  mode: LaunchMode.externalApplication,
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: HululDesign.clientRaised,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        alignment: Alignment.center,
                        child: const Icon(Icons.place_outlined,
                            color: HululDesign.clientPrimary),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          p.address,
                          style: const TextStyle(
                            color: HululDesign.clientInk,
                            height: 1.45,
                          ),
                        ),
                      ),
                      const Icon(Icons.open_in_new_rounded,
                          size: 18, color: HululDesign.clientMuted),
                    ],
                  ),
                ),
              ),
            ),
          ],
          if (p.about.isNotEmpty) ...[
            const SizedBox(height: 18),
            HululPanel(
              child: Text(
                p.about,
                style: const TextStyle(
                  color: HululDesign.clientInk,
                  height: 1.65,
                  fontSize: 14,
                ),
              ),
            ),
          ],
          if (showAskTranslator && p.kind == ProviderKind.translator) ...[
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                key: const Key('profile-ask'),
                style: FilledButton.styleFrom(
                  backgroundColor: HululDesign.clientPrimary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                ),
                onPressed: () => context.push('/interpret', extra: p.name),
                icon: const Icon(Icons.translate_rounded),
                label: Text(t.profileAsk),
              ),
            ),
          ],
          const SizedBox(height: 20),
          HululSectionHeading(
            title: t.call,
            description: t.dirProvidersNote,
          ),
          if (p.phone.isNotEmpty || wa != null)
            Row(
              children: [
                if (p.phone.isNotEmpty)
                  Expanded(
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: HululDesign.clientPrimary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      onPressed: () => launchUrl(Uri(scheme: 'tel', path: p.phone)),
                      icon: const Icon(Icons.call_outlined),
                      label: Text(t.call),
                    ),
                  ),
                if (p.phone.isNotEmpty && wa != null) const SizedBox(width: 9),
                if (wa != null)
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: HululDesign.clientPrimary,
                        side: const BorderSide(color: HululDesign.clientLine),
                        backgroundColor: HululDesign.clientSurface,
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      onPressed: () => launchUrl(wa, mode: LaunchMode.externalApplication),
                      icon: const Icon(Icons.chat_bubble_outline_rounded),
                      label: const Text('WhatsApp'),
                    ),
                  ),
              ],
            ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: HululDesign.clientInk,
              side: const BorderSide(color: HululDesign.clientLine),
              padding: const EdgeInsets.symmetric(vertical: 13),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
            onPressed: () => shareText(partnerShareText(t, p)),
            icon: const Icon(Icons.share_outlined),
            label: Text(t.profileShare),
          ),
        ],
      ),
    );
  }
}
