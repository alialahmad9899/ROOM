import '../../../core/hidden_services.dart';
import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/theme/app_theme.dart';
import '../../../l10n/app_localizations.dart';
import '../../directory/ui/place_detail_screen.dart';
import '../../providers/data/provider_application.dart';
import '../../providers/ui/provider_screen.dart' show languageLabel, levelLabel;
import '../../requests/ui/request_widgets.dart' show Pill;

/// A translation office from OpenStreetMap / Overture Maps: not checked by Hulul.
class OpenTranslator {
  const OpenTranslator(
      {required this.name,
      required this.plz,
      required this.city,
      required this.addr,
      this.web = '',
      this.phone = ''});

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
        phone: j['tel'] as String? ?? '');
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

/// Round 14 (owner: "translator search is empty"): the office names do not
/// contain "مترجم", so a search for the service itself shows all of them.
bool isTranslatorWord(String query) {
  final q = query.trim().toLowerCase();
  if (q.length < 3) return false;
  const words = ['ترجم', 'ترجمة', 'مترجم', 'übersetz', 'ubersetz', 'uebersetz', 'dolmetsch', 'translat', 'interpret', 'tercüm'];
  return words.any((w) => q.contains(w) || (w.length > q.length && w.startsWith(q)));
}

final openTranslatorsProvider = FutureProvider<List<OpenTranslator>>((ref) async {
  final raw = await rootBundle.loadString('assets/data/translators.json');
  final rows = (jsonDecode(raw) as Map<String, dynamic>)['rows'] as List;
  return [for (final r in rows) ?OpenTranslator.fromJson(r as Map<String, dynamic>)];
});

/// Plain Google Maps search (no Google data stored, Maps terms).
Uri googleTranslatorSearch(String where) => Uri.https('www.google.com', '/maps/search/',
    {'api': '1', 'query': 'Übersetzungsbüro Arabisch ${where.trim().isEmpty ? 'Leipzig' : where.trim()}'});

/// Search text matches the city, the postcode (start) or the name.
bool translatorMatches(ProviderApplication p, String query) {
  final q = query.trim().toLowerCase();
  if (q.isEmpty) return true;
  if (RegExp(r'^\d+$').hasMatch(q)) return p.plz.startsWith(q);
  return p.city.toLowerCase().contains(q) ||
      p.name.toLowerCase().contains(q) ||
      p.address.toLowerCase().contains(q);
}

/// "اطلب مترجم" (owner round 9): every approved translator in a list, search
/// by city or postcode, the client contacts the translator directly. Hulul
/// only connects; agreement and money stay between them. The old request
/// form (Hulul searches for you) stays one tap away at the bottom.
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
      appBar: AppBar(title: Text(t.trTitle)),
      body: ListView(padding: const EdgeInsets.all(AppSpace.m), children: [
        Container(
          padding: const EdgeInsets.all(13),
          decoration: BoxDecoration(
            color: AppColors.softBlue,
            borderRadius: BorderRadius.circular(AppRadius.tile),
            border: Border.all(color: AppColors.line),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.translate, color: AppColors.primary, size: 21),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  t.trIntro,
                  style: const TextStyle(
                    height: 1.5,
                    color: AppColors.ink,
                    fontSize: AppText.s,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        TextField(
          key: const Key('tr-search'),
          controller: _search,
          onChanged: (_) => setState(() {}),
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
            prefixIcon: const Icon(Icons.search),
            labelText: t.trSearch,
            hintText: t.trSearchHint,
          ),
        ),
        const SizedBox(height: 14),
        if (all.isEmpty)
          _Note(text: t.trNone)
        else if (list.isEmpty)
          _Note(text: t.trNoMatch)
        else
          for (final p in list) ...[
            TranslatorCard(partner: p),
            const SizedBox(height: 12),
          ],
        // Owner round 9: other offices too, clearly marked "not checked".
        ..._openPart(context, t),
        const SizedBox(height: 6),
        Text(t.dirProvidersNote,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: AppText.s, color: AppColors.muted, height: 1.5)),
        if (showAskTranslator) ...[
          const SizedBox(height: 18),
          OutlinedButton.icon(
            key: const Key('tr-office'),
            onPressed: () => context.push('/interpret'),
            icon: const Icon(Icons.support_agent),
            label: Text(t.trAskOffice),
          ),
        ],
        const SizedBox(height: AppSpace.l),
      ]),
    );
  }
}

extension on _TranslatorsScreenState {
  List<Widget> _openPart(BuildContext context, AppLocalizations t) {
    final q = _search.text;
    final open = [
      for (final o in ref.watch(openTranslatorsProvider).value ?? const <OpenTranslator>[])
        if (o.matches(q)) o
    ];
    return [
      const SizedBox(height: 10),
      Text(t.trOpenTitle, style: const TextStyle(fontSize: AppText.l, fontWeight: FontWeight.w700)),
      const SizedBox(height: 4),
      Text(t.trOpenSub, style: const TextStyle(fontSize: AppText.s, color: AppColors.muted, height: 1.5)),
      const SizedBox(height: 10),
      for (final o in open.take(30)) ...[
        OpenOfficeCard(office: o),
        const SizedBox(height: 10),
      ],
      OutlinedButton.icon(
        key: const Key('tr-google'),
        onPressed: () =>
            launchUrl(googleTranslatorSearch(q), mode: LaunchMode.externalApplication),
        icon: const Icon(Icons.travel_explore),
        label: Text(t.trGoogle),
      ),
      const SizedBox(height: 12),
    ];
  }
}

class OpenOfficeCard extends StatelessWidget {
  const OpenOfficeCard({super.key, required this.office});

  final OpenTranslator office;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final o = office;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(AppRadius.tile),
        border: Border.all(color: AppColors.line),
        boxShadow: appShadow,
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(
              child: InkWell(
            onTap: () => context.push('/place',
                extra: PlaceInfo(
                  name: o.name,
                  kind: t.trOfficeKind,
                  address: o.addr,
                  mapsUri: o.mapsUri,
                  website: o.web,
                  phone: o.phone,
                  actionLabel: showAskTranslator ? t.trAskOffice : null,
                  actionRoute: showAskTranslator ? '/interpret' : null,
                )),
            child: Text(o.name,
                style: const TextStyle(
                  fontSize: AppText.l,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primaryStrong,
                  decoration: TextDecoration.underline,
                  decorationColor: AppColors.primary,
                )),
          )),
          Pill(text: t.trUnchecked, bg: AppColors.warningSoft, fg: AppColors.warning),
        ]),
        const SizedBox(height: 4),
        Text(o.addr, textDirection: TextDirection.ltr, style: const TextStyle(color: AppColors.muted)),
        const SizedBox(height: 10),
        Wrap(spacing: 8, runSpacing: 8, children: [
          OutlinedButton.icon(
            onPressed: () => launchUrl(o.mapsUri, mode: LaunchMode.externalApplication),
            icon: const Icon(Icons.map_outlined),
            label: Text(t.trOpenGoogle),
          ),
          if (o.web.startsWith('http'))
            OutlinedButton.icon(
              onPressed: () => launchUrl(Uri.parse(o.web), mode: LaunchMode.externalApplication),
              icon: const Icon(Icons.language),
              label: Text(t.trWebsite),
            ),
        ]),
      ]),
    );
  }
}

class _Note extends StatelessWidget {
  const _Note({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) => AppCard(
        child: Row(children: [
          const Icon(Icons.info_outline, color: AppColors.primary),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: const TextStyle(height: 1.5))),
        ]),
      );
}

/// One translator: name, place, languages, direct call / WhatsApp.
class TranslatorCard extends StatelessWidget {
  const TranslatorCard({super.key, required this.partner});

  final ProviderApplication partner;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final p = partner;
    final wa = whatsappUri(p.phone);
    return AppCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        InkWell(
          key: ValueKey('tr-profile-${p.code}'),
          onTap: () => context.push('/t/${p.code}'),
          child: Row(children: [
            CircleAvatar(
              radius: 22,
              backgroundColor: AppColors.softBlue,
              child: Text(
                p.name.trim().isEmpty ? '?' : p.name.trim()[0].toUpperCase(),
                style: const TextStyle(
                  fontSize: AppText.l,
                  fontWeight: FontWeight.w800,
                  color: AppColors.primaryStrong,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Flexible(
                    child: Text(
                      p.name,
                      style: const TextStyle(
                        fontSize: AppText.l,
                        fontWeight: FontWeight.w800,
                        color: AppColors.ink,
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  const Icon(Icons.verified, color: AppColors.ok, size: 18),
                ]),
                const SizedBox(height: 2),
                Pill(text: t.trChecked, bg: AppColors.okSoft, fg: AppColors.ok),
                Text([p.city, p.plz].where((s) => s.isNotEmpty).join(' · '),
                    style: const TextStyle(color: AppColors.muted)),
              ]),
            ),
            Icon(
              Directionality.of(context) == TextDirection.rtl ? Icons.chevron_left : Icons.chevron_right,
              color: AppColors.primary,
            ),
          ]),
        ),
        const SizedBox(height: 10),
        Text(p.languages.map((l) => languageLabel(t, l)).join('، '),
            style: const TextStyle(height: 1.5)),
        if (p.sworn || p.level != null) ...[
          const SizedBox(height: 6),
          Wrap(spacing: 6, runSpacing: 6, children: [
            if (p.sworn)
              Pill(text: t.intCertifiedTag, bg: AppColors.softBlue, fg: AppColors.primaryStrong),
            if (p.level != null)
              Pill(
                  text: t.levelTag(levelLabel(t, p.level!)),
                  bg: AppColors.surface,
                  fg: AppColors.primaryStrong),
          ]),
        ],
        const SizedBox(height: 12),
        Row(children: [
          if (p.phone.isNotEmpty)
            Expanded(
              child: FilledButton.icon(
                key: ValueKey('tr-call-${p.code}'),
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
      ]),
    );
  }
}
