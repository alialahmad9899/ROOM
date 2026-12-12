import '../../providers/ui/partner_profile_screen.dart' show partnerShareText;
import '../../../core/share_link.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../providers/data/provider_application.dart';
import '../../providers/ui/provider_screen.dart' show providerKindLabel, languageLabel;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/hidden_services.dart';
import '../../interpret/ui/translators_screen.dart'
    show OpenOfficeCard, OpenTranslator, isTranslatorWord, openTranslatorsProvider;

import '../../../core/theme/app_theme.dart';
import '../../../core/design/hulul_design.dart';
import '../../../core/widgets/choice_pill.dart';
import '../../../core/widgets/state_views.dart';
import '../../../l10n/app_localizations.dart';
import '../data/directory_repository.dart';
import '../data/place.dart';
import 'place_detail_screen.dart';

String categoryLabel(AppLocalizations t, PlaceCategory c) => switch (c) {
      PlaceCategory.doctor => t.catDoctor,
      PlaceCategory.dentist => t.catDentist,
      PlaceCategory.psy => t.catPsy,
      PlaceCategory.lawyer => t.catLawyer,
      PlaceCategory.tax => t.catTax,
      PlaceCategory.driving => t.catDriving,
      PlaceCategory.language => t.catLanguage,
      PlaceCategory.car => t.catCar,
      PlaceCategory.moving => t.catMoving,
      PlaceCategory.cleaning => t.catCleaning,
      PlaceCategory.realestate => t.catRealestate,
      PlaceCategory.hair => t.catHair,
      PlaceCategory.jobs => t.catJobs,
    };

/// Selected category; the home screen sets it before opening the directory.
final directoryCategoryProvider =
    NotifierProvider<DirectoryCategory, PlaceCategory?>(DirectoryCategory.new);

class DirectoryCategory extends Notifier<PlaceCategory?> {
  @override
  PlaceCategory? build() => null;

  void select(PlaceCategory? c) => state = c;
}

class DirectoryScreen extends ConsumerStatefulWidget {
  const DirectoryScreen({super.key});

  @override
  ConsumerState<DirectoryScreen> createState() => _DirectoryScreenState();
}

/// Rows of exactly the chosen category (null = all), then search, Arabic and
/// specialty filters. Pure, so a test can check that a chosen category never
/// shows rows of another one.
List<Place> filterPlaces(List<Place> all,
        {PlaceCategory? category, String query = '', bool arabicOnly = false, String? spec}) =>
    all
        .where((p) => category == null || p.category == category)
        .where((p) => p.matches(query))
        .where((p) => !arabicOnly || p.arabic)
        .where((p) => spec == null || specsFor(category) == null || placeHasSpec(p, spec))
        .toList()
      // Official titles first, then the lawyer's own website (owner 2026-12-08).
      ..sort((a, b) => spec == null ? 0 : specTier(b, spec) - specTier(a, spec));

/// With a field chosen: the places whose fields are not known at all, shown
/// below the matches so no lawyer disappears (owner 2026-12-08).
List<Place> unknownSpecPlaces(List<Place> all,
        {PlaceCategory? category, String query = '', bool arabicOnly = false, String? spec}) =>
    spec == null || specsFor(category) == null
        ? const []
        : filterPlaces(all, category: category, query: query, arabicOnly: arabicOnly)
            .where(specUnknown)
            .toList();

/// Translator / provider hits (the "unverified" cards) appear only in "all"
/// and "language", and only for a real search.
bool showTranslatorHits(PlaceCategory? category, String query) =>
    query.trim().length >= 2 && (category == null || category == PlaceCategory.language);

class _DirectoryScreenState extends ConsumerState<DirectoryScreen> {
  String _query = '';
  String? _spec; // doctor / lawyer specialty (2026-12-01)
  bool _arabicOnly = false;
  bool _providers = false; // "مترجمين ومختصين" chip

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final places = ref.watch(placesProvider);
    final category = ref.watch(directoryCategoryProvider);

    return Scaffold(
      backgroundColor: HululDesign.clientCanvas,
      appBar: AppBar(
        backgroundColor: HululDesign.clientCanvas,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: Text(
          t.homeDirectorySection,
          style: const TextStyle(
            color: HululDesign.clientInk,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(16, 4, 16, 0),
            child: HululPanel(
              padding: const EdgeInsetsDirectional.fromSTEB(12, 1, 12, 1),
              child: TextField(
                key: const Key('directory-search'),
                onChanged: (value) => setState(() => _query = value),
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  prefixIcon: const Icon(
                    Icons.search,
                    color: HululDesign.clientMuted,
                  ),
                  hintText: t.directorySearchHint,
                  hintStyle: const TextStyle(
                    color: HululDesign.clientMuted,
                    fontSize: 13,
                  ),
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 52,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsetsDirectional.fromSTEB(16, 4, 16, 4),
              children: [
                _chip(t.catAll, null, category),
                for (final item in PlaceCategory.values)
                  _chip(categoryLabel(t, item), item, category),
              ],
            ),
          ),
          SizedBox(
            height: 45,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsetsDirectional.fromSTEB(16, 2, 16, 2),
              children: [
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: 7),
                  child: Center(
                    child: ChoicePill(
                      key: const Key('dir-arabic'),
                      label: t.arabicSpeaks,
                      selected: _arabicOnly,
                      onTap: () =>
                          setState(() => _arabicOnly = !_arabicOnly),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: 7),
                  child: Center(
                    child: ChoicePill(
                      key: const Key('dir-providers'),
                      icon: Icons.translate,
                      label: t.dirProviders,
                      selected: _providers,
                      onTap: () => setState(() => _providers = !_providers),
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (!_providers && specsFor(category) != null)
            SizedBox(
              height: 43,
              child: ListView(
                key: const Key('spec-row'),
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsetsDirectional.fromSTEB(16, 2, 16, 2),
                children: [
                  for (final key in [null, ...specsFor(category)!.keys])
                    Padding(
                      padding: const EdgeInsetsDirectional.only(end: 7),
                      child: Center(
                        child: ChoicePill(
                          key: ValueKey('spec-${key ?? 'all'}'),
                          label: key == null ? t.catAll : specLabel(t, key),
                          selected: _spec == key,
                          onTap: () => setState(() => _spec = key),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          if (_providers)
            Expanded(child: _ProviderList(query: _query))
          else
            Expanded(
              child: places.when(
                loading: () => const LoadingView(),
                error: (_, _) => ErrorView(
                  onRetry: () => ref.invalidate(placesProvider),
                ),
                data: (all) {
                  final list = filterPlaces(
                    all,
                    category: category,
                    query: _query,
                    arabicOnly: _arabicOnly,
                    spec: _spec,
                  );
                  final unknown = unknownSpecPlaces(
                    all,
                    category: category,
                    query: _query,
                    arabicOnly: _arabicOnly,
                    spec: _spec,
                  );
                  final people = !showTranslatorHits(category, _query)
                      ? const <Widget>[]
                      : _translatorHits(context, ref, _query);

                  if (list.isEmpty && people.isEmpty && unknown.isEmpty) {
                    return EmptyView(
                      message: _arabicOnly
                          ? t.directoryArabicEmpty
                          : t.directoryEmpty,
                    );
                  }
                  if (list.isEmpty) {
                    return ListView(
                      padding: const EdgeInsets.all(16),
                      children: people,
                    );
                  }
                  return ListView.separated(
                    padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 24),
                    itemCount: list.length +
                        1 +
                        (unknown.isEmpty ? 0 : unknown.length + 1),
                    separatorBuilder: (_, _) => const SizedBox(height: 9),
                    itemBuilder: (context, index) {
                      if (index == 0) {
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            ...people,
                            if (category == PlaceCategory.jobs)
                              HululPanel(
                                key: const Key('jobs-note'),
                                color: HululDesign.clientWarningBg,
                                borderColor: HululDesign.clientWarningBg,
                                child: Text(
                                  t.jobsNote,
                                  style: const TextStyle(
                                    color: HululDesign.clientWarning,
                                    fontSize: 11,
                                    height: 1.4,
                                  ),
                                ),
                              ),
                            Padding(
                              padding: const EdgeInsetsDirectional.only(
                                top: 4,
                                bottom: 2,
                              ),
                              child: Text(
                                t.directoryCount(list.length),
                                style: const TextStyle(
                                  color: HululDesign.clientMuted,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        );
                      }
                      if (index <= list.length) {
                        return _PlaceCard(place: list[index - 1]);
                      }
                      if (index == list.length + 1) {
                        return Padding(
                          key: const Key('dir-unknown-head'),
                          padding: const EdgeInsets.only(top: 8, bottom: 2),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                t.dirSpecUnknown(unknown.length),
                                style: const TextStyle(
                                  color: HululDesign.clientInk,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 14,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                t.dirSpecUnknownHint,
                                style: const TextStyle(
                                  color: HululDesign.clientMuted,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        );
                      }
                      return _PlaceCard(
                        place: unknown[index - list.length - 2],
                      );
                    },
                  );
                },
              ),
            ),
        ],
      ),
    );
  }

  Widget _chip(
    String label,
    PlaceCategory? category,
    PlaceCategory? selected,
  ) =>
      Padding(
        padding: const EdgeInsetsDirectional.only(end: 7),
        child: Center(
          child: _DirectoryCategoryChip(
            label: label,
            selected: selected == category,
            onTap: () {
              setState(() => _spec = null);
              ref.read(directoryCategoryProvider.notifier).select(category);
            },
          ),
        ),
      );

}

class _DirectoryCategoryChip extends StatelessWidget {
  const _DirectoryCategoryChip({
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
            : HululDesign.clientSurface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: BorderSide(
            color: selected
                ? HululDesign.clientPrimaryDeep
                : HululDesign.clientLine,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: Text(
              label,
              style: TextStyle(
                color: selected ? Colors.white : HululDesign.clientInk,
                fontSize: 11,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ),
      );
}

class _PlaceCard extends StatelessWidget {
  const _PlaceCard({required this.place});

  final Place place;

  Future<void> _open(BuildContext context, Uri uri) async {
    final t = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok) {
      messenger.showSnackBar(SnackBar(content: Text(t.couldNotOpenLink)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final web = Uri.tryParse(place.website);
    final canArrange =
        showArrangeEntries && bookablePlaces.contains(place.category);

    return HululPanel(
      padding: EdgeInsets.zero,
      color: HululDesign.clientSurface,
      borderColor: HululDesign.clientLine,
      radius: HululDesign.radiusLarge,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            key: ValueKey('place-${place.id}'),
            borderRadius: BorderRadius.circular(HululDesign.radiusLarge),
            onTap: () => context.push(
              '/place',
              extra: PlaceInfo(
                name: place.name,
                kind: categoryLabel(t, place.category),
                address: place.address,
                mapsUri: place.mapsUri,
                website: place.website,
                phone: place.phone,
                arabic: place.arabic,
                actionLabel: canArrange ? t.bookViaHulul : null,
                actionRoute: canArrange ? '/arrange' : null,
                actionExtra: place,
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(15, 15, 15, 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: HululDesign.clientRaised,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    alignment: Alignment.center,
                    child: Icon(
                      categoryIcon(place.category),
                      color: HululDesign.clientPrimary,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Directionality(
                          textDirection: TextDirection.ltr,
                          child: Text(
                            place.name,
                            style: const TextStyle(
                              color: HululDesign.clientInk,
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              height: 1.3,
                            ),
                          ),
                        ),
                        if (place.address.isNotEmpty) ...[
                          const SizedBox(height: 5),
                          Directionality(
                            textDirection: TextDirection.ltr,
                            child: Text(
                              place.address,
                              style: const TextStyle(
                                color: HululDesign.clientMuted,
                                fontSize: 11,
                                height: 1.4,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  Icon(
                    Directionality.of(context) == TextDirection.rtl
                        ? Icons.chevron_left
                        : Icons.chevron_right,
                    size: 20,
                    color: HululDesign.clientMuted,
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(15, 0, 15, 11),
            child: Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                HululStatusTag(
                  label: categoryLabel(t, place.category),
                  foreground: HululDesign.clientPrimary,
                  background: HululDesign.clientRaised,
                ),
                if (place.arabic) const ArabicBadge(),
                if (place.official.isNotEmpty) const OfficialBadge(),
                if (place.hululOk) const HululOkBadge(),
              ],
            ),
          ),
          if (place.officialNames.isNotEmpty)
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(15, 0, 15, 8),
              child: Directionality(
                textDirection: TextDirection.ltr,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.verified_outlined,
                      color: HululDesign.clientPrimary,
                      size: 17,
                    ),
                    const SizedBox(width: 7),
                    Expanded(
                      child: Text(
                        '${place.category == PlaceCategory.lawyer ? 'Fachanwalt: ' : ''}'
                        '${place.officialNames.take(4).map(_displayName).join(', ')}'
                        '${place.officialNames.length > 4 ? ' …' : ''}',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: HululDesign.clientMuted,
                          fontSize: 11,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(12, 2, 10, 5),
            child: Row(
              children: [
                if (canArrange)
                  Expanded(
                    child: TextButton.icon(
                      key: ValueKey('book-${place.id}'),
                      style: TextButton.styleFrom(
                        foregroundColor: HululDesign.clientPrimary,
                        alignment: AlignmentDirectional.centerStart,
                        padding: EdgeInsets.zero,
                      ),
                      onPressed: () =>
                          context.push('/arrange', extra: place),
                      icon: const Icon(Icons.event_available, size: 19),
                      label: Text(
                        t.bookViaHulul,
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                  )
                else
                  const Spacer(),
                IconButton(
                  tooltip: t.openInMaps,
                  onPressed: () => _open(context, place.mapsUri),
                  icon: const Icon(
                    Icons.map_outlined,
                    color: HululDesign.clientPrimary,
                  ),
                ),
                if (web != null && web.hasScheme)
                  IconButton(
                    tooltip: t.website,
                    onPressed: () => _open(context, web),
                    icon: const Icon(
                      Icons.language,
                      color: HululDesign.clientPrimary,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// "Awe, Markus" -> "Markus Awe".
String _displayName(String n) {
  final i = n.indexOf(',');
  return i < 0 ? n : '${n.substring(i + 1).trim()} ${n.substring(0, i).trim()}';
}

/// Navy mark: official Fachanwalt title from the lawyers' register.
class OfficialBadge extends StatelessWidget {
  const OfficialBadge({super.key});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.primary),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.verified_outlined, size: 15, color: AppColors.primary),
          const SizedBox(width: 4),
          Text(AppLocalizations.of(context).dirOfficial,
              style: const TextStyle(
                  fontSize: AppText.s, fontWeight: FontWeight.w700, color: AppColors.primaryStrong)),
        ]),
      );
}

/// Gold mark: checked by the Hulul office (round 18, admin app).
class HululOkBadge extends StatelessWidget {
  const HululOkBadge({super.key});

  @override
  Widget build(BuildContext context) => Container(
        key: const Key('hulul-ok-badge'),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: AppColors.softBlue,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.primary),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.workspace_premium_outlined, size: 15, color: AppColors.primaryStrong),
          const SizedBox(width: 4),
          Text(AppLocalizations.of(context).dirHululOk,
              style: const TextStyle(fontSize: AppText.s, fontWeight: FontWeight.w700, color: AppColors.primaryStrong)),
        ]),
      );
}

/// Green mark: staff speak Arabic (owner 2026-11-23).
class ArabicBadge extends StatelessWidget {
  const ArabicBadge({super.key});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: AppColors.okSoft,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.ok),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.check_circle, size: 15, color: AppColors.ok),
          const SizedBox(width: 4),
          Text(AppLocalizations.of(context).arabicSpeaks,
              style: const TextStyle(
                  fontSize: AppText.s, fontWeight: FontWeight.w700, color: AppColors.ok)),
        ]),
      );
}

/// Translators and specialists the office approved. Contact only: the
/// platform never handles their money (owner 2026-11-22).
class _ProviderList extends ConsumerWidget {
  const _ProviderList({required this.query});
  final String query;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    // Round 14: with no search the open translation offices show too.
    final cards = _translatorHits(context, ref, query);
    if (cards.isEmpty) return EmptyView(message: t.dirProvidersEmpty, icon: Icons.translate);
    return ListView(padding: const EdgeInsets.all(AppSpace.m), children: cards);
  }
}

/// Checked partners and other translation offices that match [query].
List<Widget> _translatorHits(BuildContext context, WidgetRef ref, String query) {
  final t = AppLocalizations.of(context);
  final q = query.trim().toLowerCase();
  bool hit(ProviderApplication p) => [
        p.name,
        p.city,
        p.plz,
        p.about,
        providerKindLabel(t, p.kind),
        for (final l in p.languages) languageLabel(t, l),
      ].any((v) => v.toLowerCase().contains(q));
  return [
    for (final p in ref.watch(approvedProvidersProvider))
      if (hit(p)) _providerCard(context, t, p),
    for (final o in (ref.watch(openTranslatorsProvider).value ?? const <OpenTranslator>[])
        .where((o) => o.matches(query))
        .take(query.trim().isEmpty || isTranslatorWord(query) ? 40 : 10))
      Padding(padding: const EdgeInsets.only(bottom: 10), child: OpenOfficeCard(office: o)),
  ];
}

Widget _providerCard(BuildContext context, AppLocalizations t, ProviderApplication p) =>
    AppCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsetsDirectional.fromSTEB(14, 12, 8, 12),
            decoration: const BoxDecoration(
              color: AppColors.softBlue,
              borderRadius: BorderRadius.vertical(
                top: Radius.circular(AppRadius.card),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: AppColors.card,
                    borderRadius: BorderRadius.circular(AppRadius.button),
                    border: Border.all(color: AppColors.line),
                  ),
                  child: const Icon(Icons.verified_outlined, color: AppColors.primary),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: InkWell(
                    key: ValueKey('dir-profile-${p.code}'),
                    onTap: () => context.push('/t/${p.code}'),
                    child: Text(
                      p.name,
                      style: const TextStyle(
                        fontSize: AppText.m,
                        fontWeight: FontWeight.w800,
                        color: AppColors.ink,
                        decoration: TextDecoration.underline,
                        decorationColor: AppColors.primary,
                      ),
                    ),
                  ),
                ),
                IconButton(
                  tooltip: t.share,
                  onPressed: () => shareText(partnerShareText(t, p)),
                  icon: const Icon(Icons.share_outlined, color: AppColors.primary),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(14, 10, 14, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${providerKindLabel(t, p.kind)} · ${p.city} ${p.plz}',
                  style: const TextStyle(
                    color: AppColors.ink,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (p.sworn || (p.freeUntil != null && DateTime.now().isBefore(p.freeUntil!))) ...[
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 7,
                    runSpacing: 7,
                    children: [
                      if (p.sworn)
                        _ProviderTag(
                          icon: Icons.verified_user_outlined,
                          text: t.intCertifiedTag,
                        ),
                      if (p.freeUntil != null && DateTime.now().isBefore(p.freeUntil!))
                        _ProviderTag(
                          icon: Icons.handshake_outlined,
                          text: t.foundingPartner,
                        ),
                    ],
                  ),
                ],
                if (p.languages.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.translate, size: 18, color: AppColors.muted),
                      const SizedBox(width: 7),
                      Expanded(
                        child: Text(
                          p.languages.map((l) => languageLabel(t, l)).join('، '),
                          style: const TextStyle(color: AppColors.muted, height: 1.4),
                        ),
                      ),
                    ],
                  ),
                ],
                if (p.about.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    p.about,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(height: 1.45, color: AppColors.ink),
                  ),
                ],
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    if (showAskTranslator && p.kind == ProviderKind.translator)
                      FilledButton.icon(
                        key: const Key('dir-ask-translator'),
                        onPressed: () => context.push('/interpret', extra: p.name),
                        icon: const Icon(Icons.translate),
                        label: Text(t.dirAskTranslator),
                      ),
                    if (p.phone.isNotEmpty)
                      OutlinedButton.icon(
                        onPressed: () => launchUrl(Uri(scheme: 'tel', path: p.phone)),
                        icon: const Icon(Icons.call),
                        label: Text(t.call),
                      ),
                    if (whatsappUri(p.phone) != null)
                      OutlinedButton.icon(
                        onPressed: () => launchUrl(
                          whatsappUri(p.phone)!,
                          mode: LaunchMode.externalApplication,
                        ),
                        icon: const Icon(Icons.chat),
                        label: const Text('WhatsApp'),
                      ),
                  ],
                ),
                const SizedBox(height: 7),
                Text(
                  t.dirProvidersNote,
                  style: const TextStyle(fontSize: AppText.xs, color: AppColors.muted),
                ),
              ],
            ),
          ),
        ],
      ),
    );

class _ProviderTag extends StatelessWidget {
  const _ProviderTag({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadius.button),
          border: Border.all(color: AppColors.line),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 15, color: AppColors.primary),
            const SizedBox(width: 5),
            Text(
              text,
              style: const TextStyle(
                fontSize: AppText.xs,
                fontWeight: FontWeight.w700,
                color: AppColors.primaryStrong,
              ),
            ),
          ],
        ),
      );
}

String specLabel(AppLocalizations t, String k) => switch (k) {
      'gp' => t.specGp,
      'kids' => t.specKids,
      'women' => t.specWomen,
      'eyes' => t.specEyes,
      'skin' => t.specSkin,
      'ortho' => t.specOrtho,
      'ent' => t.specEnt,
      'internal' => t.specInternal,
      'neuro' => t.specNeuro,
      'uro' => t.specUro,
      'heart' => t.specHeart,
      'braces' => t.specBraces,
      'surgery' => t.specOralSurgery,
      'implant' => t.specImplant,
      'integration' => t.specIntegration,
      'alpha' => t.specAlpha,
      'deaf' => t.specDeaf,
      'temp' => t.specTemp,
      'employer' => t.specEmployer,
      'security' => t.specSecurity,
      'care' => t.specCare,
      'construction' => t.specConstruction,
      'family' => t.specFamily,
      'migration' => t.specMigration,
      'criminal' => t.specCriminal,
      'work' => t.specWork,
      'rent' => t.specRent,
      'traffic' => t.specTraffic,
      'social' => t.specSocial,
      _ => k,
    };
