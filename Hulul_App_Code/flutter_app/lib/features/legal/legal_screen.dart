import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';
import '../../l10n/app_localizations.dart';
import 'legal_texts.dart';

String legalTitle(AppLocalizations t, LegalDoc d) => switch (d) {
      LegalDoc.impressum => t.legalImpressum,
      LegalDoc.agb => t.legalAgb,
      LegalDoc.privacy => t.legalPrivacy,
      LegalDoc.widerruf => t.legalWiderruf,
    };

IconData legalIcon(LegalDoc d) => switch (d) {
      LegalDoc.impressum => Icons.info_outline,
      LegalDoc.agb => Icons.gavel_outlined,
      LegalDoc.privacy => Icons.privacy_tip_outlined,
      LegalDoc.widerruf => Icons.undo,
    };

/// One legal page, Arabic translation or binding German text.
class LegalScreen extends ConsumerStatefulWidget {
  const LegalScreen({super.key, required this.doc});

  final LegalDoc doc;

  @override
  ConsumerState<LegalScreen> createState() => _LegalScreenState();
}

class _LegalScreenState extends ConsumerState<LegalScreen> {
  String? _lang;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final lang = _lang ?? (Localizations.localeOf(context).languageCode == 'ar' ? 'ar' : 'de');
    final texts = ref.watch(legalTextsProvider);

    return Scaffold(
      appBar: AppBar(title: Text(legalTitle(t, widget.doc))),
      body: texts.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => Center(child: Text(t.legalLoadError)),
        data: (lt) {
          final blocks = lt.blocks(widget.doc, lang);
          final ltr = lang == 'de';
          return ListView(padding: const EdgeInsets.all(AppSpace.m), children: [
            SegmentedButton<String>(
              segments: [
                ButtonSegment(value: 'ar', label: Text(t.legalArabic)),
                ButtonSegment(value: 'de', label: Text(t.legalGerman)),
              ],
              selected: {lang},
              onSelectionChanged: (s) => setState(() => _lang = s.first),
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.goldSoft,
                borderRadius: BorderRadius.circular(AppRadius.button),
              ),
              child: Text(t.legalNote,
                  style: const TextStyle(fontSize: AppText.s, color: AppColors.goldInk)),
            ),
            const SizedBox(height: 12),
            Directionality(
              textDirection: ltr ? TextDirection.ltr : TextDirection.rtl,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                for (final b in blocks)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: b.heading
                        ? Text(b.text,
                            style: const TextStyle(
                                fontSize: AppText.xl, fontWeight: FontWeight.w700, color: AppColors.navy))
                        : Text.rich(
                            TextSpan(children: [
                              for (final (s, bold) in boldParts(b.text))
                                TextSpan(
                                    text: s,
                                    style: bold
                                        ? const TextStyle(fontWeight: FontWeight.w700)
                                        : null),
                            ]),
                            style: const TextStyle(height: 1.6, color: AppColors.ink),
                          ),
                  ),
              ]),
            ),
            Text(t.legalVersion(lt.version),
                style: const TextStyle(fontSize: AppText.xs, color: AppColors.muted)),
          ]);
        },
      ),
    );
  }
}
