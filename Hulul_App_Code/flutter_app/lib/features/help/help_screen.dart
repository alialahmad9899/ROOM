import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/design/hulul_design.dart';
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
    final faq = [
      (t.faqQ1, t.faqA1),
      (t.faqQ2, t.faqA2),
      (t.faqQ3, t.faqA3),
      (t.faqQ4, t.faqA4),
      (t.faqQ5, t.faqA5),
      (t.faqQ6, t.faqA6),
    ];

    return Scaffold(
      backgroundColor: HululDesign.clientCanvas,
      appBar: AppBar(
        backgroundColor: HululDesign.clientCanvas,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: Text(
          t.helpTitle,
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
            padding: const EdgeInsets.all(18),
            child: Row(
              children: [
                Container(
                  width: 49,
                  height: 49,
                  decoration: BoxDecoration(
                    color: const Color(0x26FFFFFF),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  alignment: Alignment.center,
                  child: const Icon(
                    Icons.support_agent,
                    size: 27,
                    color: Color(0xFFE3EEE6),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        t.helpNumbersTitle,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: 18,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        t.helpNumbersSub,
                        style: const TextStyle(
                          color: Color(0xFFE3EEE6),
                          fontSize: 12,
                          height: 1.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 21),
          HululSectionHeading(
            title: t.helpNumbersTitle,
            description: t.helpNumbersSub,
            color: HululDesign.clientInk,
          ),
          for (final line in HelpLine.values) ...[
            const SizedBox(height: 8),
            HululPanel(
              key: ValueKey('help-${line.name}'),
              padding: EdgeInsets.zero,
              color: HululDesign.clientSurface,
              borderColor: isUrgentLine(line)
                  ? const Color(0xFFE6C8C0)
                  : HululDesign.clientLine,
              radius: HululDesign.radiusLarge,
              child: InkWell(
                onTap: () => _call(context, line),
                borderRadius: BorderRadius.circular(HululDesign.radiusLarge),
                child: Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(13, 13, 13, 13),
                  child: Row(
                    children: [
                      Container(
                        width: 43,
                        height: 43,
                        decoration: BoxDecoration(
                          color: isUrgentLine(line)
                              ? const Color(0xFFF8E7E2)
                              : HululDesign.clientRaised,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        alignment: Alignment.center,
                        child: Icon(
                          isUrgentLine(line)
                              ? Icons.emergency_outlined
                              : Icons.call_outlined,
                          color: isUrgentLine(line)
                              ? HululDesign.clientWarning
                              : HululDesign.clientPrimary,
                          size: 21,
                        ),
                      ),
                      const SizedBox(width: 11),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              helpTitle(t, line),
                              style: const TextStyle(
                                color: HululDesign.clientInk,
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              helpSub(t, line),
                              style: const TextStyle(
                                color: HululDesign.clientMuted,
                                fontSize: 11,
                                height: 1.35,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 7),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            helpNumbers[line]!.shown,
                            textDirection: TextDirection.ltr,
                            style: TextStyle(
                              color: isUrgentLine(line)
                                  ? HululDesign.clientWarning
                                  : HululDesign.clientPrimary,
                              fontFeatures: const [FontFeature.tabularFigures()],
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 3),
                          const Icon(
                            Icons.call,
                            color: HululDesign.clientMuted,
                            size: 15,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
          const SizedBox(height: 23),
          HululSectionHeading(
            title: t.faqTitle,
            color: HululDesign.clientInk,
          ),
          HululPanel(
            padding: EdgeInsets.zero,
            color: HululDesign.clientSurface,
            borderColor: HululDesign.clientLine,
            child: Column(
              children: [
                for (var index = 0; index < faq.length; index++) ...[
                  if (index > 0)
                    const Padding(
                      padding: EdgeInsetsDirectional.only(start: 16, end: 16),
                      child: Divider(
                        height: 1,
                        color: HululDesign.clientLine,
                      ),
                    ),
                  ExpansionTile(
                    shape: const Border(),
                    collapsedShape: const Border(),
                    tilePadding: const EdgeInsetsDirectional.fromSTEB(15, 3, 12, 3),
                    childrenPadding: const EdgeInsetsDirectional.fromSTEB(15, 0, 15, 16),
                    title: Text(
                      faq[index].$1,
                      style: const TextStyle(
                        color: HululDesign.clientInk,
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        height: 1.4,
                      ),
                    ),
                    iconColor: HululDesign.clientPrimary,
                    collapsedIconColor: HululDesign.clientMuted,
                    children: [
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: Text(
                          faq[index].$2,
                          style: const TextStyle(
                            color: HululDesign.clientMuted,
                            fontSize: 12,
                            height: 1.65,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
