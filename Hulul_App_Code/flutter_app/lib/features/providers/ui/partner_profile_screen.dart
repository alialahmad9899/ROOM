import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/hidden_services.dart';
import '../../../core/share_link.dart';
import '../../../core/theme/app_theme.dart';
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
        appBar: AppBar(),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpace.l),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.person_search, size: 48, color: AppColors.muted),
              const SizedBox(height: 10),
              Text(t.profileNotFound, textAlign: TextAlign.center),
              const SizedBox(height: 14),
              FilledButton(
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
      appBar: AppBar(
        // Opened from a shared link: nothing to go back to, so offer home.
        leading: Navigator.of(context).canPop()
            ? null
            : IconButton(
                key: const Key('profile-home'),
                onPressed: () => context.go('/'),
                icon: const Icon(Icons.home_outlined)),
        actions: [
          IconButton(
            key: const Key('profile-share'),
            tooltip: t.share,
            onPressed: () => shareText(partnerShareText(t, p)),
            icon: const Icon(Icons.share),
          ),
        ],
      ),
      body: ListView(padding: const EdgeInsets.all(AppSpace.m), children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppColors.softBlue,
            borderRadius: BorderRadius.circular(AppRadius.card),
            border: Border.all(color: AppColors.line),
            boxShadow: appShadow,
          ),
          child: Column(children: [
            Container(
              width: 76,
              height: 76,
              decoration: BoxDecoration(
                color: AppColors.card,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.line),
              ),
              alignment: Alignment.center,
              child: Text(
                initials,
                style: const TextStyle(
                  fontSize: AppText.xxl,
                  fontWeight: FontWeight.w800,
                  color: AppColors.primaryStrong,
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              Flexible(
                child: Text(
                  p.name,
                  key: const Key('profile-name'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: AppColors.ink,
                    fontSize: AppText.xl,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              const Icon(Icons.verified, color: AppColors.primary, size: 20),
            ]),
            const SizedBox(height: 5),
            Text(
              '${providerKindLabel(t, p.kind)} · ${p.city}',
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.muted),
            ),
            const SizedBox(height: 12),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 7,
              runSpacing: 7,
              children: [
                if (p.sworn) _Tag(text: t.intCertifiedTag),
                if (p.level != null) _Tag(text: t.levelTag(levelLabel(t, p.level!))),
                if (founding) _Tag(text: t.foundingPartner),
                _Tag(text: t.profileChecked),
              ],
            ),
          ]),
        ),
        const SizedBox(height: 14),
        AppCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(t.provLangs, style: const TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            Text(p.languages.map((l) => languageLabel(t, l)).join('، ')),
            if (p.address.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(t.provAddress, style: const TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 2),
              InkWell(
                key: const Key('partner-address'),
                onTap: () => launchUrl(
                    Uri.https('www.google.com', '/maps/search/', {'api': '1', 'query': p.address}),
                    mode: LaunchMode.externalApplication),
                child: Row(children: [
                  const Icon(Icons.place_outlined, size: 18, color: AppColors.primary),
                  const SizedBox(width: 4),
                  Expanded(child: Text(p.address, style: const TextStyle(height: 1.4))),
                ]),
              ),
            ],
            if (p.about.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(p.about, style: const TextStyle(height: 1.5)),
            ],
          ]),
        ),
        const SizedBox(height: 14),
        if (showAskTranslator && p.kind == ProviderKind.translator)
          FilledButton.icon(
            key: const Key('profile-ask'),
            onPressed: () => context.push('/interpret', extra: p.name),
            icon: const Icon(Icons.translate),
            label: Text(t.profileAsk),
          ),
        const SizedBox(height: 8),
        Row(children: [
          if (p.phone.isNotEmpty)
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => launchUrl(Uri(scheme: 'tel', path: p.phone)),
                icon: const Icon(Icons.call),
                label: Text(t.call),
              ),
            ),
          if (p.phone.isNotEmpty && wa != null) const SizedBox(width: 8),
          if (wa != null)
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => launchUrl(wa, mode: LaunchMode.externalApplication),
                icon: const Icon(Icons.chat),
                label: const Text('WhatsApp'),
              ),
            ),
        ]),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: () => shareText(partnerShareText(t, p)),
          icon: const Icon(Icons.share),
          label: Text(t.profileShare),
        ),
        const SizedBox(height: 12),
        Text(t.dirProvidersNote,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: AppText.xs, color: AppColors.muted)),
      ]),
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.line),
        ),
        child: Text(
          text,
          style: const TextStyle(
            color: AppColors.primaryStrong,
            fontSize: AppText.s,
            fontWeight: FontWeight.w700,
          ),
        ),
      );
}
