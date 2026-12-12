import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/format.dart' show ltrIsolate;
import '../../../core/design/hulul_design.dart';
import '../../../l10n/app_localizations.dart';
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
      backgroundColor: HululDesign.clientCanvas,
      appBar: AppBar(
        backgroundColor: HululDesign.clientCanvas,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: Text(
          info.kind,
          style: const TextStyle(
            color: HululDesign.clientInk,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsetsDirectional.fromSTEB(17, 8, 17, 28),
        children: [
          HululPanel(
            color: HululDesign.clientPrimaryDeep,
            borderColor: HululDesign.clientPrimaryDeep,
            padding: const EdgeInsets.all(19),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 53,
                  height: 53,
                  decoration: BoxDecoration(
                    color: const Color(0x26FFFFFF),
                    borderRadius: BorderRadius.circular(15),
                  ),
                  alignment: Alignment.center,
                  child: const Icon(
                    Icons.place_outlined,
                    color: Color(0xFFE3EEE6),
                    size: 28,
                  ),
                ),
                const SizedBox(height: 15),
                Directionality(
                  textDirection: TextDirection.ltr,
                  child: Text(
                    info.name,
                    key: const Key('place-name'),
                    textAlign: TextAlign.start,
                    style: const TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.w800,
                      height: 1.3,
                      color: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(height: 11),
                Wrap(
                  spacing: 7,
                  runSpacing: 7,
                  children: [
                    HululStatusTag(
                      label: info.kind,
                      foreground: HululDesign.clientPrimaryDeep,
                      background: const Color(0xFFE3EEE6),
                    ),
                    if (info.arabic)
                      const HululStatusTag(
                        label: 'العربية',
                        foreground: HululDesign.clientPrimaryDeep,
                        background: Color(0xFFF0E5D4),
                      ),
                  ],
                ),
              ],
            ),
          ),
          if (info.address.isNotEmpty) ...[
            const SizedBox(height: 13),
            HululPanel(
              color: HululDesign.clientSurface,
              borderColor: HululDesign.clientLine,
              padding: EdgeInsets.zero,
              onTap: () => _open(context, info.mapsUri),
              child: HululActionRow(
                icon: Icons.location_on_outlined,
                title: t.openInMaps,
                detail: info.address,
                accent: HululDesign.clientPrimary,
                iconBackground: HululDesign.clientRaised,
                titleColor: HululDesign.clientInk,
                detailColor: HululDesign.clientMuted,
                onTap: () => _open(context, info.mapsUri),
              ),
            ),
          ],
          const SizedBox(height: 19),
          HululSectionHeading(
            title: t.directoryContact,
            color: HululDesign.clientInk,
          ),
          if (info.phone.isNotEmpty) ...[
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                key: const Key('place-call'),
                style: FilledButton.styleFrom(
                  backgroundColor: HululDesign.clientPrimary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(13),
                  ),
                ),
                onPressed: () =>
                    _open(context, Uri(scheme: 'tel', path: info.phone)),
                icon: const Icon(Icons.call),
                label: Text(
                  '${t.call}  ${ltrIsolate(info.phone)}',
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ),
            const SizedBox(height: 9),
          ],
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: HululDesign.clientPrimary,
                    side: const BorderSide(color: HululDesign.clientLine),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  onPressed: () => _open(context, info.mapsUri),
                  icon: const Icon(Icons.map_outlined),
                  label: Text(t.openInMaps),
                ),
              ),
              if (web != null && web.hasScheme) ...[
                const SizedBox(width: 9),
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: HululDesign.clientPrimary,
                      side: const BorderSide(color: HululDesign.clientLine),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    onPressed: () => _open(context, web),
                    icon: const Icon(Icons.language),
                    label: Text(t.website),
                  ),
                ),
              ],
            ],
          ),
          if (info.actionLabel != null && info.actionRoute != null) ...[
            const SizedBox(height: 23),
            HululPanel(
              color: HululDesign.clientRaised,
              borderColor: HululDesign.clientRaised,
              padding: const EdgeInsets.all(15),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    t.bookViaHulul,
                    style: const TextStyle(
                      color: HululDesign.clientInk,
                      fontWeight: FontWeight.w800,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    info.actionLabel!,
                    style: const TextStyle(
                      color: HululDesign.clientMuted,
                      fontSize: 12,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 11),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      key: const Key('place-action'),
                      style: FilledButton.styleFrom(
                        backgroundColor: HululDesign.clientPrimaryDeep,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(13),
                        ),
                      ),
                      onPressed: () => context.push(
                        info.actionRoute!,
                        extra: info.actionExtra,
                      ),
                      icon: const Icon(Icons.event_available),
                      label: Text(
                        info.actionLabel!,
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }}
