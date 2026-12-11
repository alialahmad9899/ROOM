import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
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
      appBar: AppBar(title: Text(t.provTermsTitle)),
      body: ListView(padding: const EdgeInsets.all(AppSpace.m), children: [
        AppCard(
          child: Text(t.provTermsShort, style: const TextStyle(height: 1.7)),
        ),
        const SizedBox(height: 16),
        Text('Stand: $partnerTermsVersion',
            textDirection: TextDirection.ltr,
            style: const TextStyle(fontSize: AppText.xs, color: AppColors.muted)),
        const SizedBox(height: 8),
        Directionality(
          textDirection: TextDirection.ltr,
          child: SelectableText(
            partnerTermsDe.replaceAll('## ', ''),
            style: const TextStyle(fontSize: AppText.s, height: 1.55),
          ),
        ),
      ]),
    );
  }
}
