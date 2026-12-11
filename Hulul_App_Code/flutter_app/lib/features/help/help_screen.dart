import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/theme/app_theme.dart';
import '../../l10n/app_localizations.dart';
import 'help_numbers.dart';

String helpTitle(AppLocalizations t, HelpLine l) => switch (l) {
      HelpLine.emergency => t.helpEmergency,
      HelpLine.police => t.helpPolice,
      HelpLine.doctorOnCall => t.helpDoctor,
      HelpLine.poison => t.helpPoison,
      HelpLine.women => t.helpWomen,
      HelpLine.crisis => t.helpCrisis,
      HelpLine.children => t.helpChildren,
    };

String helpSub(AppLocalizations t, HelpLine l) => switch (l) {
      HelpLine.emergency => t.helpEmergencySub,
      HelpLine.police => t.helpPoliceSub,
      HelpLine.doctorOnCall => t.helpDoctorSub,
      HelpLine.poison => t.helpPoisonSub,
      HelpLine.women => t.helpWomenSub,
      HelpLine.crisis => t.helpCrisisSub,
      HelpLine.children => t.helpChildrenSub,
    };

/// "مساعدة": emergency and help numbers (tap = call) and common questions.
class HelpScreen extends StatelessWidget {
  const HelpScreen({super.key});

  Future<void> _call(BuildContext context, HelpLine l) async {
    final t = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final ok = await launchUrl(telUri(l));
    if (!ok) {
      messenger.showSnackBar(
          SnackBar(content: Text(t.helpCallFailed(helpNumbers[l]!.shown))));
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final h = Theme.of(context).textTheme.titleMedium?.copyWith(
      fontWeight: FontWeight.w800,
      color: AppColors.ink,
    );
    Widget sectionTitle(String value) => Padding(
      padding: const EdgeInsets.only(top: 2, bottom: 1),
      child: Row(
        children: [
          Container(
            width: 4,
            height: 20,
            decoration: BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          const SizedBox(width: 9),
          Expanded(child: Text(value, style: h)),
        ],
      ),
    );
    final faq = [
      (t.faqQ1, t.faqA1),
      (t.faqQ2, t.faqA2),
      (t.faqQ3, t.faqA3),
      (t.faqQ4, t.faqA4),
      (t.faqQ5, t.faqA5),
      (t.faqQ6, t.faqA6),
    ];
    return Scaffold(
      appBar: AppBar(title: Text(t.helpTitle)),
      body: ListView(padding: const EdgeInsets.all(AppSpace.m), children: [
        sectionTitle(t.helpNumbersTitle),
        const SizedBox(height: 4),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.softBlue,
            borderRadius: BorderRadius.circular(AppRadius.tile),
            border: Border.all(color: AppColors.line),
          ),
          child: Text(
            t.helpNumbersSub,
            style: const TextStyle(color: AppColors.ink, fontSize: AppText.s, height: 1.45),
          ),
        ),
        const SizedBox(height: 10),
        for (final l in HelpLine.values)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: AppCard(
              padding: EdgeInsets.zero,
              child: ListTile(
                key: ValueKey('help-${l.name}'),
                onTap: () => _call(context, l),
                leading: CircleAvatar(
                  backgroundColor:
                      isUrgentLine(l) ? AppColors.errorSoft : AppColors.softBlue,
                  child: Icon(
                    Icons.call_outlined,
                    color: isUrgentLine(l) ? AppColors.error : AppColors.primary,
                  ),
                ),
                title: Text(helpTitle(t, l), style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(helpNumbers[l]!.shown,
                      textDirection: TextDirection.ltr,
                      style: TextStyle(
                          fontSize: AppText.l,
                          fontWeight: FontWeight.w700,
                          color: isUrgentLine(l) ? AppColors.error : AppColors.primaryStrong)),
                  Text(helpSub(t, l), style: const TextStyle(fontSize: AppText.s)),
                ]),
                trailing: const Icon(Icons.chevron_right, color: AppColors.muted),
              ),
            ),
          ),
        const SizedBox(height: 14),
        sectionTitle(t.faqTitle),
        const SizedBox(height: 8),
        AppCard(
          padding: EdgeInsets.zero,
          child: Column(children: [
            for (final (q, a) in faq)
              ExpansionTile(
                shape: const Border(),
                title: Text(q, style: const TextStyle(fontWeight: FontWeight.w700)),
                childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                expandedCrossAxisAlignment: CrossAxisAlignment.start,
                children: [Text(a, style: const TextStyle(height: 1.55))],
              ),
          ]),
        ),
      ]),
    );
  }
}
