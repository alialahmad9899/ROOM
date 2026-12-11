import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'partner_terms_screen.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/phone_field.dart';

import '../../../core/drafts.dart';
import '../../../core/form_draft.dart';
import '../../../core/server_config.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/choice_pill.dart';
import '../../../l10n/app_localizations.dart';
import '../../documents/data/attachment.dart';
import '../../documents/data/attachments_repository.dart';
import '../../documents/ui/attachments_widgets.dart';
import '../../requests/data/requests_repository.dart' show officeTestModeProvider;
import '../../requests/ui/request_detail_screen.dart' show OfficeModeButton, OfficeModeStrip;
import '../../requests/ui/request_widgets.dart' show formatDate;
import '../data/provider_application.dart';

String providerKindLabel(AppLocalizations t, ProviderKind k) => switch (k) {
      ProviderKind.translator => t.provTranslator,
      ProviderKind.doctor => t.provDoctor,
      ProviderKind.lawyer => t.provLawyer,
      ProviderKind.tax => t.provTax,
      ProviderKind.therapist => t.provTherapist,
      ProviderKind.other => t.provOther,
    };

String levelLabel(AppLocalizations t, GermanLevel l) => switch (l) {
      GermanLevel.b1 => 'B1',
      GermanLevel.b2 => 'B2',
      GermanLevel.c1 => 'C1',
      GermanLevel.c2 => 'C2',
      GermanLevel.school => t.levelSchool,
      GermanLevel.native => t.levelNative,
      GermanLevel.degree => t.levelDegree,
    };

String languageLabel(AppLocalizations t, String code) => switch (code) {
      'ar' => t.langAr,
      'de' => t.langDe,
      'en' => t.langEn,
      'ku' => t.langKu,
      'fa' => t.langFa,
      'tr' => t.langTr,
      'fr' => t.langFr,
      'ru' => t.langRu,
      'uk' => t.langUk,
      _ => code,
    };

/// "سجّل كمترجم أو مختص": form, then the status of the application.
class ProviderScreen extends ConsumerWidget {
  const ProviderScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final app = ref.watch(providerApplicationProvider);
    final office = ref.watch(officeTestModeProvider);
    return Scaffold(
      appBar: AppBar(
        title: Text(t.provTitle),
        actions: [if (!serverConfigured && app != null) const OfficeModeButton()],
      ),
      body: app == null ? const _Form() : _Status(app: app, office: office),
    );
  }
}

class _Form extends ConsumerStatefulWidget {
  const _Form();

  @override
  ConsumerState<_Form> createState() => _FormState();
}

class _FormState extends ConsumerState<_Form> {
  ProviderKind _kind = ProviderKind.translator;
  final _langs = <String>{'ar', 'de'};
  final _name = TextEditingController();
  final _plz = TextEditingController();
  final _city = TextEditingController(text: 'Leipzig');
  bool _sworn = false;
  GermanLevel? _level;
  final _phone = TextEditingController();
  Dial _dial = dials.first;
  final _about = TextEditingController();
  final _address = TextEditingController();
  List<PickedFile> _files = [];
  bool _consent = false;

  /// Partner terms read and accepted (owner 2026-11-24).
  bool _terms = false;
  final _scroll = ScrollController();
  bool _tried = false;
  bool _sending = false;

  // Round 19: leaving the form keeps what was typed.
  late final FormDraft _draft = FormDraft(
    store: ref.read(draftStoreProvider),
    name: 'provider',
    fields: {'name': _name, 'plz': _plz, 'city': _city, 'phone': _phone, 'about': _about, 'address': _address},
    extra: () => {
      'kind': _kind.name,
      'langs': _langs.toList(),
      'sworn': _sworn,
      if (_level != null) 'level': _level!.name,
      'dial': _dial.code,
    },
    applyExtra: (x) {
      if (!mounted) return;
      setState(() {
        _kind = ProviderKind.values.asNameMap()[x['kind']] ?? _kind;
        final l = (x['langs'] as List?)?.whereType<String>();
        if (l != null && l.isNotEmpty) {
          _langs
            ..clear()
            ..addAll(l);
        }
        _sworn = x['sworn'] == true;
        _level = GermanLevel.values.asNameMap()[x['level']] ?? _level;
        _dial = dials.where((d) => d.code == x['dial']).firstOrNull ?? _dial;
      });
    },
  );

  @override
  void initState() {
    super.initState();
    _draft.start(onRestored: () => showDraftRestored(context, _draft));
  }

  @override
  void dispose() {
    _draft.dispose();
    for (final c in [_name, _plz, _city, _phone, _about, _address]) {
      c.dispose();
    }
    _scroll.dispose();
    super.dispose();
  }

  List<ApplicationProblem> get _problems => applicationProblems(
      kind: _kind,
      name: _name.text,
      plz: _plz.text,
      languages: _langs.toList(),
      files: _files.length,
      city: _city.text,
      level: _level);

  Future<void> _send() async {
    final t = AppLocalizations.of(context);
    setState(() => _tried = true);
    final p = _problems;
    if (p.isNotEmpty || !_consent || !_terms) {
      // Fields sit at the top, the proof and the tick boxes at the bottom.
      final top = p.any((x) => x != ApplicationProblem.proof);
      if (_scroll.hasClients) {
        _scroll.animateTo(top ? 0 : _scroll.position.maxScrollExtent,
            duration: const Duration(milliseconds: 350), curve: Curves.easeOut);
      }
      return;
    }
    if (_sending) return;
    setState(() => _sending = true);
    try {
      await ref.read(providerApplicationProvider.notifier).send(
            kind: _kind,
            name: _name.text,
            languages: [for (final l in providerLanguages) if (_langs.contains(l)) l],
            plz: _plz.text,
            city: _city.text,
            address: _address.text,
            sworn: _sworn,
            level: _level,
            phone: joinPhone(_dial, _phone.text),
            about: _about.text,
            files: _files,
          );
      await _draft.done();
    } on StorageFullException {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t.attStorageFull)));
        setState(() => _sending = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final label = Theme.of(context).textTheme.titleSmall?.copyWith(
      fontWeight: FontWeight.w800,
      fontSize: AppText.m,
      color: AppColors.ink,
    );
    final p = _tried ? _problems : const <ApplicationProblem>[];
    String? err(ApplicationProblem x, String text) => p.contains(x) ? text : null;
    Widget sectionTitle(String value) => Padding(
      padding: const EdgeInsets.only(top: 2),
      child: Row(
        children: [
          Container(
            width: 4,
            height: 19,
            decoration: BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          const SizedBox(width: 9),
          Expanded(child: Text(value, style: label)),
        ],
      ),
    );
    return ListView(controller: _scroll, padding: const EdgeInsets.all(AppSpace.m), children: [
      Container(
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: AppColors.softBlue,
          borderRadius: BorderRadius.circular(AppRadius.tile),
          border: Border.all(color: AppColors.line),
        ),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Icon(Icons.verified_user_outlined, color: AppColors.primary, size: 21),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              t.provIntro,
              style: const TextStyle(height: 1.5, color: AppColors.ink, fontSize: AppText.s),
            ),
          ),
        ]),
      ),
      const SizedBox(height: AppSpace.m),
      sectionTitle(t.provKind),
      const SizedBox(height: AppSpace.s),
      Wrap(spacing: 8, runSpacing: 8, children: [
        for (final k in ProviderKind.values)
          ChoicePill(
            key: ValueKey('prov-${k.name}'),
            label: providerKindLabel(t, k),
            selected: _kind == k,
            onTap: () => setState(() => _kind = k),
          ),
      ]),
      const SizedBox(height: AppSpace.m),
      TextField(
        key: const Key('prov-name'),
        controller: _name,
        maxLength: 80,
        onChanged: (_) => setState(() {}),
        decoration: InputDecoration(
            labelText: t.provName, counterText: '', errorText: err(ApplicationProblem.name, t.provNameErr)),
      ),
      const SizedBox(height: AppSpace.s),
      TextField(
        key: const Key('prov-city'),
        controller: _city,
        onChanged: (_) => setState(() {}),
        decoration: InputDecoration(
            labelText: t.provCity,
            errorText: err(ApplicationProblem.city, t.required)),
      ),
      const SizedBox(height: AppSpace.s),
      sectionTitle(t.provLangs),
      const SizedBox(height: AppSpace.s),
      Wrap(spacing: 8, runSpacing: 8, children: [
        for (final l in providerLanguages)
          ChoicePill(
            key: ValueKey('lang-$l'),
            label: languageLabel(t, l),
            selected: _langs.contains(l),
            onTap: () => setState(() => _langs.contains(l) ? _langs.remove(l) : _langs.add(l)),
          ),
      ]),
      if (p.contains(ApplicationProblem.languages))
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Text(t.provLangsErr, style: const TextStyle(color: AppColors.error, fontSize: AppText.s)),
        ),
      const SizedBox(height: AppSpace.m),
      TextField(
        key: const Key('prov-plz'),
        controller: _plz,
        keyboardType: TextInputType.number,
        textDirection: TextDirection.ltr,
        maxLength: 5,
        onChanged: (_) => setState(() {}),
        decoration: InputDecoration(
            labelText: t.provPlz, counterText: '', errorText: err(ApplicationProblem.plz, t.provPlzErr)),
      ),
      const SizedBox(height: AppSpace.s),
      // Same code picker as "معلوماتي" (owner 2026-11-24).
      Directionality(
        textDirection: TextDirection.ltr,
        child: TextField(
          key: const Key('prov-phone'),
          controller: _phone,
          keyboardType: TextInputType.phone,
          decoration: InputDecoration(
            labelText: t.provPhone,
            hintText: '151 2345678',
            prefixIcon: DialButton(dial: _dial, onChanged: (d) => setState(() => _dial = d)),
          ),
        ),
      ),
      const SizedBox(height: AppSpace.s),
      TextField(
        key: const Key('prov-address'),
        controller: _address,
        maxLength: 200,
        decoration: InputDecoration(
            labelText: '${t.provAddress} (${t.optional})',
            hintText: t.provAddressHint,
            counterText: ''),
      ),
      const SizedBox(height: AppSpace.s),
      TextField(
        controller: _about,
        minLines: 3,
        maxLines: 6,
        maxLength: 1000,
        decoration: InputDecoration(labelText: t.provAbout, hintText: t.provAboutHint),
      ),
      if (_kind == ProviderKind.translator) ...[
        sectionTitle('${t.provLevel} (${t.optional})'),
        const SizedBox(height: AppSpace.s),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final l in GermanLevel.values)
            ChoicePill(
              key: ValueKey('level-${l.name}'),
              label: levelLabel(t, l),
              selected: _level == l,
              onTap: () => setState(() => _level = l),
            ),
        ]),
        const SizedBox(height: 4),
        Text(t.provLevelNote, style: const TextStyle(fontSize: AppText.xs, color: AppColors.muted)),
        const SizedBox(height: AppSpace.s),
      ],
      if (_kind == ProviderKind.translator)
        SwitchListTile(
          key: const Key('prov-sworn'),
          contentPadding: EdgeInsets.zero,
          value: _sworn,
          onChanged: (v) => setState(() => _sworn = v),
          title: Text(t.provSworn, style: const TextStyle(fontWeight: FontWeight.w600)),
          subtitle: Text(t.provSwornSub, style: const TextStyle(fontSize: AppText.s)),
        ),
      Container(
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: AppColors.softBlue,
          borderRadius: BorderRadius.circular(AppRadius.tile),
          border: Border.all(color: AppColors.line),
        ),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Icon(Icons.card_giftcard_outlined, color: AppColors.primary, size: 21),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              t.provFreeOffer,
              style: const TextStyle(height: 1.5, color: AppColors.ink, fontSize: AppText.s),
            ),
          ),
        ]),
      ),
      const SizedBox(height: AppSpace.s),
      sectionTitle(t.provProof),
      const SizedBox(height: 4),
      Text(t.provProofHint, style: const TextStyle(fontSize: AppText.s, color: AppColors.muted)),
      const SizedBox(height: AppSpace.s),
      AttachmentsPicker(
        files: _files,
        onChanged: (f) => setState(() => _files = f),
        error: p.contains(ApplicationProblem.proof),
      ),
      const SizedBox(height: AppSpace.s),
      AppCard(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        child: Column(
          children: [
            CheckboxListTile(
              key: const Key('prov-consent'),
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              value: _consent,
              onChanged: (v) => setState(() => _consent = v ?? false),
              title: Text(
                t.provConsent,
                style: TextStyle(
                  fontSize: AppText.s,
                  color: _tried && !_consent ? AppColors.error : AppColors.ink,
                ),
              ),
            ),
            const Divider(height: 1),
            CheckboxListTile(
              key: const Key('prov-terms'),
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              value: _terms,
              onChanged: (v) => setState(() => _terms = v ?? false),
              title: Text(
                t.provTerms,
                style: TextStyle(
                  fontSize: AppText.s,
                  color: _tried && !_terms ? AppColors.error : AppColors.ink,
                ),
              ),
            ),
          ],
        ),
      ),
      Align(
        alignment: AlignmentDirectional.centerStart,
        child: TextButton.icon(
          key: const Key('prov-terms-read'),
          onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const PartnerTermsScreen())),
          icon: const Icon(Icons.description_outlined),
          label: Text(t.provTermsRead),
        ),
      ),
      const SizedBox(height: AppSpace.s),
      FilledButton(
        key: const Key('prov-send'),
        onPressed: _sending ? null : _send,
        child: Text(t.provSend),
      ),
      const SizedBox(height: AppSpace.l),
    ]);
  }
}

class _Status extends ConsumerStatefulWidget {
  const _Status({required this.app, required this.office});

  final ProviderApplication app;
  final bool office;

  @override
  ConsumerState<_Status> createState() => _StatusState();
}

class _StatusState extends ConsumerState<_Status> {
  final _note = TextEditingController();

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _decide(ApplicationStatus s) async {
    await ref.read(providerApplicationProvider.notifier).decide(s, note: _note.text);
    _note.clear();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final a = widget.app;
    final (icon, color, title, text) = switch (a.status) {
      ApplicationStatus.pending =>
        (Icons.hourglass_top, AppColors.warning, t.provPending, t.provPendingText),
      ApplicationStatus.approved =>
        (Icons.verified, AppColors.ok, t.provApproved, t.provApprovedText),
      ApplicationStatus.rejected =>
        (Icons.cancel_outlined, AppColors.error, t.provRejected, t.provRejectedText),
    };
    return ListView(padding: const EdgeInsets.all(AppSpace.m), children: [
      if (widget.office) ...[const OfficeModeStrip(), const SizedBox(height: 12)],
      AppCard(
        child: Column(children: [
          Icon(icon, color: color, size: 44),
          const SizedBox(height: 8),
          Text(title,
              key: const Key('prov-status'),
              style: TextStyle(fontSize: AppText.l, fontWeight: FontWeight.w700, color: color)),
          const SizedBox(height: 6),
          Text(text, textAlign: TextAlign.center, style: const TextStyle(height: 1.5)),
        ]),
      ),
      const SizedBox(height: 12),
      AppCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(a.name, style: const TextStyle(fontSize: AppText.l, fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          Text('${providerKindLabel(t, a.kind)}${a.sworn ? ' · ${t.intCertifiedTag}' : ''} · ${a.city} ${a.plz}'),
          const SizedBox(height: 4),
          Text(a.languages.map((l) => languageLabel(t, l)).join('، '),
              style: const TextStyle(color: AppColors.muted)),
          if (a.address.isNotEmpty) Text('📍 ${a.address}'),
          if (a.about.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(a.about, style: const TextStyle(height: 1.5)),
          ],
          const SizedBox(height: 8),
          Text(t.sentOn(formatDate(context, a.createdAt, time: true)),
              style: const TextStyle(fontSize: AppText.xs, color: AppColors.muted)),
        ]),
      ),
      const SizedBox(height: 12),
      Text(t.provProof, style: const TextStyle(fontWeight: FontWeight.w700)),
      const SizedBox(height: 8),
      AttachmentsList(files: a.files),
      if (widget.office) ...[
        const SizedBox(height: 16),
        Text(t.caseNotes, style: const TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 6),
        for (final n in a.notes)
          Container(
            margin: const EdgeInsets.only(bottom: 6),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.softBlue,
              borderRadius: BorderRadius.circular(AppRadius.button),
              border: Border.all(color: AppColors.line),
            ),
            child: Text(n),
          ),
        TextField(
          key: const Key('prov-note'),
          controller: _note,
          decoration: InputDecoration(labelText: t.asNote),
        ),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(
            child: FilledButton.icon(
              key: const Key('prov-approve'),
              style: FilledButton.styleFrom(backgroundColor: AppColors.ok),
              onPressed: () => _decide(ApplicationStatus.approved),
              icon: const Icon(Icons.check),
              label: Text(t.provApprove),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: OutlinedButton.icon(
              key: const Key('prov-reject'),
              style: OutlinedButton.styleFrom(foregroundColor: AppColors.error),
              onPressed: () => _decide(ApplicationStatus.rejected),
              icon: const Icon(Icons.close),
              label: Text(t.provReject),
            ),
          ),
        ]),
      ],
      if (!widget.office && a.status != ApplicationStatus.approved) ...[
        const SizedBox(height: 20),
        TextButton(
          key: const Key('prov-withdraw'),
          onPressed: () => ref.read(providerApplicationProvider.notifier).withdraw(),
          child: Text(t.provWithdraw, style: const TextStyle(color: AppColors.error)),
        ),
      ],
    ]);
  }
}
