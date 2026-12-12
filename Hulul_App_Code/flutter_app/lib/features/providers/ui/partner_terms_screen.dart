import 'package:material_ui/material_ui.dart';

import '../../../core/design/hulul_design.dart';
import '../../../l10n/app_localizations.dart';
import '../partner_terms.dart';

/// Partner terms for translators: short Arabic points, then the German text
/// (the binding one). Owner 2026-11-24: accepted in the app when applying.
class PartnerTermsScreen extends StatelessWidget {
  const PartnerTermsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: HululDesign.clientCanvas,
      appBar: AppBar(
        title: Text(t.provTermsTitle),
        backgroundColor: HululDesign.clientCanvas,
        foregroundColor: HululDesign.clientInk,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsetsDirectional.fromSTEB(20, 12, 20, 32),
        children: [
          Text(
            t.provTermsShort,
            style: const TextStyle(
              color: HululDesign.clientInk,
              fontSize: 14,
              height: 1.65,
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'VERTRAGSTEXT · DEUTSCH',
                  textDirection: TextDirection.ltr,
                  style: TextStyle(
                    color: HululDesign.clientMuted,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: .7,
                  ),
                ),
              ),
              HululStatusTag(
                label: 'Stand: ' + partnerTermsVersion,
                foreground: HululDesign.clientPrimaryDeep,
                background: HululDesign.clientRaised,
              ),
            ],
          ),
          const SizedBox(height: 10),
          HululPanel(
            padding: const EdgeInsets.all(20),
            radius: HululDesign.radiusLarge,
            child: Directionality(
              textDirection: TextDirection.ltr,
              child: SelectableText(
                partnerTermsDe.replaceAll('## ', ''),
                style: const TextStyle(
                  color: HululDesign.clientInk,
                  fontSize: 14,
                  height: 1.65,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
