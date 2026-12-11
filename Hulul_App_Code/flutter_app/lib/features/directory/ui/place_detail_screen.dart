import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/format.dart' show ltrIsolate;
import '../../../core/theme/app_theme.dart';
import '../../../l10n/app_localizations.dart';
import '../../requests/ui/request_widgets.dart' show Pill;
import 'directory_screen.dart' show ArabicBadge;

/// What the detail page shows: a doctor, lawyer, translation office ...
/// from the open directory (owner round 9: tap the name -> its own page,
/// below it "book through Hulul").
class PlaceInfo {
  const PlaceInfo({
    required this.name,
    required this.kind,
    required this.address,
    required this.mapsUri,
    this.website = '',
    this.phone = '',
    this.arabic = false,
    this.actionLabel,
    this.actionRoute,
    this.actionExtra,
  });

  final String name;
  final String kind;
  final String address;
  final Uri mapsUri;
  final String website;
  final String phone;
  final bool arabic;

  /// Main button at the bottom (e.g. "احجزلي عن طريق حلول").
  final String? actionLabel;
  final String? actionRoute;
  final Object? actionExtra;
}

class PlaceDetailScreen extends StatelessWidget {
  const PlaceDetailScreen({super.key, required this.info});

  final PlaceInfo info;

  Future<void> _open(BuildContext context, Uri uri) async {
    final t = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok) messenger.showSnackBar(SnackBar(content: Text(t.couldNotOpenLink)));
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final web = Uri.tryParse(info.website);
    return Scaffold(
      appBar: AppBar(title: Text(info.kind)),
      body: ListView(padding: const EdgeInsets.all(AppSpace.m), children: [
        AppCard(
          padding: EdgeInsets.zero,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.all(AppSpace.m),
                decoration: const BoxDecoration(
                  color: AppColors.softBlue,
                  borderRadius: BorderRadius.vertical(
                    top: Radius.circular(AppRadius.card),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Directionality(
                      textDirection: TextDirection.ltr,
                      child: Text(
                        info.name,
                        key: const Key('place-name'),
                        style: const TextStyle(
                          fontSize: AppText.xl,
                          fontWeight: FontWeight.w800,
                          height: 1.3,
                          color: AppColors.ink,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Pill(
                          text: info.kind,
                          bg: AppColors.card,
                          fg: AppColors.primaryStrong,
                        ),
                        if (info.arabic) const ArabicBadge(),
                      ],
                    ),
                  ],
                ),
              ),
              if (info.address.isNotEmpty)
                InkWell(
                  onTap: () => _open(context, info.mapsUri),
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpace.m),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.place_outlined, color: AppColors.primary),
                        const SizedBox(width: 9),
                        Expanded(
                          child: Text(
                            info.address,
                            textDirection: TextDirection.ltr,
                            textAlign: TextAlign.start,
                            style: const TextStyle(
                              fontSize: AppText.m,
                              height: 1.5,
                              color: AppColors.ink,
                            ),
                          ),
                        ),
                        const Icon(Icons.open_in_new, size: 16, color: AppColors.muted),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        // Directory 2026-11-26: most places now come with their phone.
        if (info.phone.isNotEmpty) ...[
          FilledButton.icon(
            key: const Key('place-call'),
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
            onPressed: () => _open(context, Uri(scheme: 'tel', path: info.phone)),
            icon: const Icon(Icons.call),
            label: Text('${t.call}  ${ltrIsolate(info.phone)}'),
          ),
          const SizedBox(height: 8),
        ],
        Row(children: [
          Expanded(
            child: OutlinedButton.icon(
              onPressed: () => _open(context, info.mapsUri),
              icon: const Icon(Icons.map_outlined),
              label: Text(t.openInMaps),
            ),
          ),
          if (web != null && web.hasScheme) ...[
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => _open(context, web),
                icon: const Icon(Icons.language),
                label: Text(t.website),
              ),
            ),
          ],
        ]),
        if (info.actionLabel != null && info.actionRoute != null) ...[
          const SizedBox(height: 18),
          FilledButton.icon(
            key: const Key('place-action'),
            style: FilledButton.styleFrom(),
            onPressed: () => context.push(info.actionRoute!, extra: info.actionExtra),
            icon: const Icon(Icons.event_available),
            label: Text(info.actionLabel!, style: const TextStyle(fontWeight: FontWeight.w700)),
          ),
        ],
      ]),
    );
  }
}
