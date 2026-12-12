import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/design/hulul_design.dart';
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
      LegalDoc.widerruf => Icons.undo_rounded,
    };

/// Editorial reading layout for legal and policy documents.
/// The German source remains the binding text; Arabic is its translation.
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
    final lang = _lang ??
        (Localizations.localeOf(context).languageCode == 'ar' ? 'ar' : 'de');
    final texts = ref.watch(legalTextsProvider);
    final rtl = lang == 'ar';

    return Scaffold(
      backgroundColor: HululDesign.clientCanvas,
      appBar: AppBar(
        backgroundColor: HululDesign.clientCanvas,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: Text(
          legalTitle(t, widget.doc),
          style: const TextStyle(
            color: HululDesign.clientInk,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      body: texts.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: HululDesign.clientPrimary),
        ),
        error: (_, _) => Center(
          child: HululPanel(
            color: HululDesign.clientSurface,
            child: Text(
              t.legalLoadError,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: HululDesign.clientMuted,
                fontSize: 13,
              ),
            ),
          ),
        ),
        data: (legal) {
          final blocks = legal.blocks(widget.doc, lang);
          return ListView(
            padding: const EdgeInsetsDirectional.fromSTEB(17, 8, 17, 28),
            children: [
              HululPanel(
                color: HululDesign.clientPrimaryDeep,
                borderColor: HululDesign.clientPrimaryDeep,
                padding: const EdgeInsets.all(18),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: const Color(0x26FFFFFF),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      alignment: Alignment.center,
                      child: Icon(
                        legalIcon(widget.doc),
                        color: const Color(0xFFE3EEE6),
                        size: 25,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            legalTitle(t, widget.doc),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              height: 1.3,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            t.legalVersion(legal.version),
                            style: const TextStyle(
                              color: Color(0xFFD7E6DC),
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 15),
              HululPanel(
                padding: const EdgeInsets.all(5),
                child: Row(
                  children: [
                    Expanded(
                      child: _LegalLanguageChoice(
                        label: t.legalArabic,
                        selected: lang == 'ar',
                        onTap: () => setState(() => _lang = 'ar'),
                      ),
                    ),
                    const SizedBox(width: 5),
                    Expanded(
                      child: _LegalLanguageChoice(
                        label: t.legalGerman,
                        selected: lang == 'de',
                        onTap: () => setState(() => _lang = 'de'),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 13),
              HululPanel(
                color: HululDesign.clientRaised,
                borderColor: HululDesign.clientRaised,
                padding: const EdgeInsets.all(13),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.info_outline,
                      color: HululDesign.clientPrimary,
                      size: 19,
                    ),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Text(
                        t.legalNote,
                        style: const TextStyle(
                          color: HululDesign.clientInk,
                          fontSize: 12,
                          height: 1.55,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 17),
              Directionality(
                textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
                child: HululPanel(
                  color: HululDesign.clientSurface,
                  borderColor: HululDesign.clientLine,
                  radius: HululDesign.radiusLarge,
                  padding: const EdgeInsetsDirectional.fromSTEB(17, 19, 17, 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var i = 0; i < blocks.length; i++) ...[
                        if (i > 0 && blocks[i].heading)
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 12),
                            child: Divider(
                              height: 1,
                              color: HululDesign.clientLine,
                            ),
                          ),
                        if (blocks[i].heading)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8, top: 2),
                            child: Text(
                              blocks[i].text,
                              style: const TextStyle(
                                color: HululDesign.clientPrimaryDeep,
                                fontSize: 17,
                                height: 1.4,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          )
                        else
                          Padding(
                            padding: const EdgeInsets.only(bottom: 14),
                            child: Text.rich(
                              TextSpan(
                                children: [
                                  for (final (part, bold) in boldParts(blocks[i].text))
                                    TextSpan(
                                      text: part,
                                      style: bold
                                          ? const TextStyle(
                                              fontWeight: FontWeight.w800,
                                              color: HululDesign.clientInk,
                                            )
                                          : null,
                                    ),
                                ],
                              ),
                              textAlign: TextAlign.start,
                              style: const TextStyle(
                                color: HululDesign.clientInk,
                                fontSize: 14,
                                height: 1.75,
                              ),
                            ),
                          ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: HululStatusTag(
                  label: t.legalVersion(legal.version),
                  foreground: HululDesign.clientMuted,
                  background: HululDesign.clientRaised,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _LegalLanguageChoice extends StatelessWidget {
  const _LegalLanguageChoice({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
        color: selected
            ? HululDesign.clientPrimaryDeep
            : Colors.transparent,
        borderRadius: BorderRadius.circular(11),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(11),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: selected ? Colors.white : HululDesign.clientMuted,
                fontSize: 12,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ),
      );
}
