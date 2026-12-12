import '../../../core/hidden_services.dart';
import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/design/hulul_design.dart';
import '../../../l10n/app_localizations.dart';
import '../../directory/ui/place_detail_screen.dart';
import '../../providers/data/provider_application.dart';
import '../../providers/ui/provider_screen.dart' show languageLabel, levelLabel;

/// A translation office from OpenStreetMap / Overture Maps: not checked by Hulul.
class OpenTranslator {
  const OpenTranslator({
    required this.name,
    required this.plz,
    required this.city,
    required this.addr,
    this.web = '',
    this.phone = '',
  });

  final String name, plz, city, addr, web, phone;

  static OpenTranslator? fromJson(Map<String, dynamic> j) {
    final name = (j['name'] as String? ?? '').trim();
    if (name.isEmpty) return null;
    return OpenTranslator(
      name: name,
      plz: j['plz'] as String? ?? '',
      city: j['city'] as String? ?? '',
      addr: j['addr'] as String? ?? '',
      web: j['web'] as String? ?? '',
      phone: j['tel'] as String? ?? '',
    );
  }

  bool matches(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty || isTranslatorWord(q)) return true;
    if (RegExp(r'^\d+$').hasMatch(q)) return plz.startsWith(q);
    return city.toLowerCase().contains(q) || name.toLowerCase().contains(q);
  }

  Uri get mapsUri =>
      Uri.https('www.google.com', '/maps/search/', {'api': '1', 'query': '$name, $addr'});
}

/// A service search should reveal offices even when their business name does
/// not literally contain the word "translator".
bool isTranslatorWord(String query) {
  final q = query.trim().toLowerCase();
  if (q.length < 3) return false;
  const words = [
    'ترجم',
    'ترجمة',
    'مترجم',
    'übersetz',
    'ubersetz',
    'uebersetz',
    'dolmetsch',
    'translat',
    'interpret',
    'tercüm',
  ];
  return words.any((w) => q.contains(w) || (w.length > q.length && w.startsWith(q)));
}

final openTranslatorsProvider = FutureProvider<List<OpenTranslator>>((ref) async {
  final raw = await rootBundle.loadString('assets/data/translators.json');
  final rows = (jsonDecode(raw) as Map<String, dynamic>)['rows'] as List;
  return [for (final r in rows) ?OpenTranslator.fromJson(r as Map<String, dynamic>)];
});

/// Plain Google Maps search (no Google data stored, Maps terms).
Uri googleTranslatorSearch(String where) => Uri.https(
      'www.google.com',
      '/maps/search/',
      {'api': '1', 'query': 'Übersetzungsbüro Arabisch ${where.trim().isEmpty ? 'Leipzig' : where.trim()}'},
    );

/// Search text matches the city, postcode (start), or name.
bool translatorMatches(ProviderApplication p, String query) {
  final q = query.trim().toLowerCase();
  if (q.isEmpty) return true;
  if (RegExp(r'^\d+$').hasMatch(q)) return p.plz.startsWith(q);
  return p.city.toLowerCase().contains(q) ||
      p.name.toLowerCase().contains(q) ||
      p.address.toLowerCase().contains(q);
}

/// Approved translators are contacted directly. Other listed offices are
/// explicitly marked as not checked by Hulul.
class TranslatorsScreen extends ConsumerStatefulWidget {
  const TranslatorsScreen({super.key});

  @override
  ConsumerState<TranslatorsScreen> createState() => _TranslatorsScreenState();
}

class _TranslatorsScreenState extends ConsumerState<TranslatorsScreen> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final all = [
      for (final p in ref.watch(approvedProvidersProvider))
        if (p.kind == ProviderKind.translator) p
    ];
    final list = [for (final p in all) if (translatorMatches(p, _search.text)) p];

    return Scaffold(
      backgroundColor: HululDesign.clientCanvas,
      appBar: AppBar(
        title: Text(t.trTitle),
        backgroundColor: HululDesign.clientCanvas,
        foregroundColor: HululDesign.clientInk,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsetsDirectional.fromSTEB(20, 8, 20, 28),
        children: [
          Text(
            t.trTitle,
            style: const TextStyle(
              color: HululDesign.clientInk,
              fontSize: 25,
              height: 1.2,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 7),
          Text(
            t.trIntro,
            style: const TextStyle(
              color: HululDesign.clientMuted,
              fontSize: 14,
              height: 1.6,
            ),
          ),
          const SizedBox(height: 20),
          TextField(
            key: const Key('tr-search'),
            controller: _search,
            onChanged: (_) => setState(() {}),
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              filled: true,
              fillColor: HululDesign.clientSurface,
              prefixIcon: const Icon(Icons.search_rounded, color: HululDesign.clientPrimary),
              labelText: t.trSearch,
              hintText: t.trSearchHint,
              labelStyle: const TextStyle(color: HululDesign.clientMuted),
              hintStyle: const TextStyle(color: HululDesign.clientMuted),
              contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 16),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(15),
                borderSide: const BorderSide(color: HululDesign.clientLine),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(15),
                borderSide: const BorderSide(color: HululDesign.clientPrimary, width: 1.5),
              ),
            ),
          ),
          const SizedBox(height: 23),
          HululSectionHeading(
            title: t.trChecked,
            description: t.dirProvidersNote,
            trailing: HululStatusTag(
              label: all.length.toString(),
              foreground: HululDesign.clientSuccess,
              background: HululDesign.clientSuccessBg,
            ),
          ),
          if (all.isEmpty)
            _Note(text: t.trNone)
          else if (list.isEmpty)
            _Note(text: t.trNoMatch)
          else
            for (final p in list) ...[
              TranslatorCard(partner: p),
              const SizedBox(height: 11),
            ],
          const SizedBox(height: 18),
          _openPart(context, t),
          const SizedBox(height: 8),
          Text(
            t.dirProvidersNote,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 12,
              color: HululDesign.clientMuted,
              height: 1.5,
            ),
          ),
          if (showAskTranslator) ...[
            const SizedBox(height: 18),
            OutlinedButton.icon(
              key: const Key('tr-office'),
              style: OutlinedButton.styleFrom(
                foregroundColor: HululDesign.clientPrimary,
                side: const BorderSide(color: HululDesign.clientLine),
                padding: const EdgeInsets.symmetric(vertical: 13),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              onPressed: () => context.push('/interpret'),
              icon: const Icon(Icons.support_agent_rounded),
              label: Text(t.trAskOffice),
            ),
          ],
        ],
      ),
    );
  }

  Widget _openPart(BuildContext context, AppLocalizations t) {
    final q = _search.text;
    final open = [
      for (final o in ref.watch(openTranslatorsProvider).value ?? const <OpenTranslator>[])
        if (o.matches(q)) o
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        HululSectionHeading(
          title: t.trOpenTitle,
          description: t.trOpenSub,
          color: HululDesign.clientInk,
          mutedColor: HululDesign.clientMuted,
        ),
        if (open.isEmpty)
          _Note(text: t.trOpenSub)
        else
          for (final o in open.take(30)) ...[
            OpenOfficeCard(office: o),
            const SizedBox(height: 10),
          ],
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            key: const Key('tr-google'),
            style: OutlinedButton.styleFrom(
              foregroundColor: HululDesign.clientPrimary,
              side: const BorderSide(color: HululDesign.clientLine),
              padding: const EdgeInsets.symmetric(vertical: 13),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
            onPressed: () => launchUrl(
              googleTranslatorSearch(q),
              mode: LaunchMode.externalApplication,
            ),
            icon: const Icon(Icons.travel_explore_rounded),
            label: Text(t.trGoogle),
          ),
        ),
      ],
    );
  }
}

class OpenOfficeCard extends StatelessWidget {
  const OpenOfficeCard({super.key, required this.office});

  final OpenTranslator office;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final o = office;

    return HululPanel(
      padding: const EdgeInsets.all(15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: InkWell(
                  onTap: () => context.push(
                    '/place',
                    extra: PlaceInfo(
                      name: o.name,
                      kind: t.trOfficeKind,
                      address: o.addr,
                      mapsUri: o.mapsUri,
                      website: o.web,
                      phone: o.phone,
                      actionLabel: showAskTranslator ? t.trAskOffice : null,
                      actionRoute: showAskTranslator ? '/interpret' : null,
                    ),
                  ),
                  child: Text(
                    o.name,
                    style: const TextStyle(
                      fontSize: 15,
                      height: 1.3,
                      fontWeight: FontWeight.w800,
                      color: HululDesign.clientInk,
                      decoration: TextDecoration.underline,
                      decorationColor: HululDesign.clientPrimary,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 9),
              HululStatusTag(
                label: t.trUnchecked,
                foreground: HululDesign.clientWarning,
                background: HululDesign.clientWarningBg,
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            o.addr,
            textDirection: TextDirection.ltr,
            style: const TextStyle(color: HululDesign.clientMuted, fontSize: 13, height: 1.45),
          ),
          const SizedBox(height: 13),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: HululDesign.clientPrimary,
                  side: const BorderSide(color: HululDesign.clientLine),
                ),
                onPressed: () => launchUrl(o.mapsUri, mode: LaunchMode.externalApplication),
                icon: const Icon(Icons.map_outlined),
                label: Text(t.trOpenGoogle),
              ),
              if (o.web.startsWith('http'))
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: HululDesign.clientPrimary,
                    side: const BorderSide(color: HululDesign.clientLine),
                  ),
                  onPressed: () => launchUrl(
                    Uri.parse(o.web),
                    mode: LaunchMode.externalApplication,
                  ),
                  icon: const Icon(Icons.language_rounded),
                  label: Text(t.trWebsite),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Note extends StatelessWidget {
  const _Note({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) => HululPanel(
        color: HululDesign.clientRaised,
        borderColor: HululDesign.clientLine,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.info_outline_rounded, color: HululDesign.clientPrimary),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                text,
                style: const TextStyle(
                  color: HululDesign.clientInk,
                  height: 1.55,
                  fontSize: 13,
                ),
              ),
            ),
          ],
        ),
      );
}

/// One approved translator: public profile, languages and direct contact.
class TranslatorCard extends StatelessWidget {
  const TranslatorCard({super.key, required this.partner});

  final ProviderApplication partner;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final p = partner;
    final wa = whatsappUri(p.phone);
    final initials = p.name.trim().isEmpty ? '?' : p.name.trim()[0].toUpperCase();

    return HululPanel(
      padding: const EdgeInsets.all(15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            key: ValueKey('tr-profile-${p.code}'),
            borderRadius: BorderRadius.circular(12),
            onTap: () => context.push('/t/${p.code}'),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: HululDesign.clientRaised,
                    borderRadius: BorderRadius.circular(15),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    initials,
                    style: const TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                      color: HululDesign.clientPrimaryDeep,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        p.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 15,
                          height: 1.25,
                          fontWeight: FontWeight.w800,
                          color: HululDesign.clientInk,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        [p.city, p.plz].where((s) => s.isNotEmpty).join(' · '),
                        style: const TextStyle(color: HululDesign.clientMuted, fontSize: 12),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                const Icon(Icons.verified_rounded,
                    color: HululDesign.clientSuccess, size: 22),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 7,
            runSpacing: 7,
            children: [
              HululStatusTag(
                label: t.trChecked,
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
            ],
          ),
          const SizedBox(height: 11),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.translate_rounded,
                  color: HululDesign.clientPrimary, size: 18),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  p.languages.map((l) => languageLabel(t, l)).join('، '),
                  style: const TextStyle(
                    color: HululDesign.clientInk,
                    fontSize: 13,
                    height: 1.5,
                  ),
                ),
              ),
            ],
          ),
          if (p.phone.isNotEmpty || wa != null) ...[
            const SizedBox(height: 15),
            Row(
              children: [
                if (p.phone.isNotEmpty)
                  Expanded(
                    child: FilledButton.icon(
                      key: ValueKey('tr-call-${p.code}'),
                      style: FilledButton.styleFrom(
                        backgroundColor: HululDesign.clientPrimary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
                      ),
                      onPressed: () => launchUrl(Uri(scheme: 'tel', path: p.phone)),
                      icon: const Icon(Icons.call_outlined),
                      label: Text(t.call),
                    ),
                  ),
                if (p.phone.isNotEmpty && wa != null) const SizedBox(width: 8),
                if (wa != null)
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: HululDesign.clientPrimary,
                        side: const BorderSide(color: HululDesign.clientLine),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
                      ),
                      onPressed: () => launchUrl(wa, mode: LaunchMode.externalApplication),
                      icon: const Icon(Icons.chat_bubble_outline_rounded),
                      label: const Text('WhatsApp'),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
