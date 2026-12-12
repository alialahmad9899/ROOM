import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'partner_terms_screen.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/phone_field.dart';

import '../../../core/drafts.dart';
import '../../../core/form_draft.dart';
import '../../../core/server_config.dart';
import '../../../core/design/hulul_design.dart';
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
    final problems = _tried ? _problems : const <ApplicationProblem>[];
    String? error(ApplicationProblem problem, String text) =>
        problems.contains(problem) ? text : null;

    InputDecoration fieldDecoration(
      String label, {
      String? hint,
      String? errorText,
      String? counterText,
      Widget? prefixIcon,
    }) =>
        InputDecoration(
          labelText: label,
          hintText: hint,
          errorText: errorText,
          counterText: counterText,
          prefixIcon: prefixIcon,
          filled: true,
          fillColor: HululDesign.clientSurface,
          labelStyle: const TextStyle(color: HululDesign.clientMuted),
          hintStyle: const TextStyle(color: HululDesign.clientMuted),
          contentPadding: const EdgeInsetsDirectional.fromSTEB(14, 16, 14, 16),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: HululDesign.clientLine),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: HululDesign.clientPrimary, width: 1.5),
          ),
          errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: Color(0xFFB64F50)),
          ),
          focusedErrorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: Color(0xFFB64F50), width: 1.5),
          ),
        );

    Widget singleChoice({
      required Key key,
      required String label,
      required bool selected,
      required ValueChanged<bool> onSelected,
    }) =>
        ChoiceChip(
          key: key,
          label: Text(label),
          selected: selected,
          onSelected: onSelected,
          showCheckmark: selected,
          checkmarkColor: HululDesign.clientPrimary,
          selectedColor: HululDesign.clientRaised,
          backgroundColor: HululDesign.clientSurface,
          side: BorderSide(
            color: selected ? HululDesign.clientPrimary : HululDesign.clientLine,
          ),
          labelStyle: TextStyle(
            color: selected ? HululDesign.clientPrimaryDeep : HululDesign.clientInk,
            fontSize: 13,
            fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
          ),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        );

    return ListView(
      controller: _scroll,
      padding: const EdgeInsetsDirectional.fromSTEB(20, 10, 20, 34),
      children: [
        Text(
          t.provTitle,
          style: const TextStyle(
            color: HululDesign.clientInk,
            fontSize: 25,
            height: 1.2,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          t.provIntro,
          style: const TextStyle(
            color: HululDesign.clientMuted,
            fontSize: 14,
            height: 1.6,
          ),
        ),
        const SizedBox(height: 21),
        HululSectionHeading(
          title: t.provKind,
          color: HululDesign.clientInk,
          mutedColor: HululDesign.clientMuted,
        ),
        HululPanel(
          padding: const EdgeInsets.all(14),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final kind in ProviderKind.values)
                singleChoice(
                  key: ValueKey('prov-${kind.name}'),
                  label: providerKindLabel(t, kind),
                  selected: _kind == kind,
                  onSelected: (_) => setState(() => _kind = kind),
                ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        HululSectionHeading(
          title: t.provName,
          color: HululDesign.clientInk,
          mutedColor: HululDesign.clientMuted,
        ),
        HululPanel(
          child: Column(
            children: [
              TextField(
                key: const Key('prov-name'),
                controller: _name,
                maxLength: 80,
                onChanged: (_) => setState(() {}),
                decoration: fieldDecoration(
                  t.provName,
                  counterText: '',
                  errorText: error(ApplicationProblem.name, t.provNameErr),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                key: const Key('prov-city'),
                controller: _city,
                onChanged: (_) => setState(() {}),
                decoration: fieldDecoration(
                  t.provCity,
                  errorText: error(ApplicationProblem.city, t.required),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                key: const Key('prov-plz'),
                controller: _plz,
                keyboardType: TextInputType.number,
                textDirection: TextDirection.ltr,
                maxLength: 5,
                onChanged: (_) => setState(() {}),
                decoration: fieldDecoration(
                  t.provPlz,
                  counterText: '',
                  errorText: error(ApplicationProblem.plz, t.provPlzErr),
                ),
              ),
              const SizedBox(height: 12),
              Directionality(
                textDirection: TextDirection.ltr,
                child: TextField(
                  key: const Key('prov-phone'),
                  controller: _phone,
                  keyboardType: TextInputType.phone,
                  decoration: fieldDecoration(
                    t.provPhone,
                    hint: '151 2345678',
                    prefixIcon: DialButton(
                      dial: _dial,
                      onChanged: (dial) => setState(() => _dial = dial),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                key: const Key('prov-address'),
                controller: _address,
                maxLength: 200,
                decoration: fieldDecoration(
                  '${t.provAddress} (${t.optional})',
                  hint: t.provAddressHint,
                  counterText: '',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _about,
                minLines: 3,
                maxLines: 6,
                maxLength: 1000,
                decoration: fieldDecoration(
                  t.provAbout,
                  hint: t.provAboutHint,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        HululSectionHeading(
          title: t.provLangs,
          description: t.provLangsErr,
          color: HululDesign.clientInk,
          mutedColor: HululDesign.clientMuted,
        ),
        HululPanel(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final language in providerLanguages)
                    FilterChip(
                      key: ValueKey('lang-$language'),
                      label: Text(languageLabel(t, language)),
                      selected: _langs.contains(language),
                      onSelected: (selected) => setState(() {
                        if (selected) {
                          _langs.add(language);
                        } else {
                          _langs.remove(language);
                        }
                      }),
                      selectedColor: HululDesign.clientRaised,
                      backgroundColor: HululDesign.clientSurface,
                      checkmarkColor: HululDesign.clientPrimary,
                      side: BorderSide(
                        color: _langs.contains(language)
                            ? HululDesign.clientPrimary
                            : HululDesign.clientLine,
                      ),
                      labelStyle: TextStyle(
                        color: _langs.contains(language)
                            ? HululDesign.clientPrimaryDeep
                            : HululDesign.clientInk,
                        fontSize: 13,
                        fontWeight: _langs.contains(language)
                            ? FontWeight.w800
                            : FontWeight.w600,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                ],
              ),
              if (problems.contains(ApplicationProblem.languages)) ...[
                const SizedBox(height: 9),
                const Icon(Icons.info_outline_rounded,
                    color: Color(0xFFB64F50), size: 16),
                Text(
                  t.provLangsErr,
                  style: const TextStyle(color: Color(0xFFB64F50), fontSize: 12),
                ),
              ],
            ],
          ),
        ),
        if (_kind == ProviderKind.translator) ...[
          const SizedBox(height: 20),
          HululSectionHeading(
            title: '${t.provLevel} (${t.optional})',
            color: HululDesign.clientInk,
            mutedColor: HululDesign.clientMuted,
          ),
          HululPanel(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final level in GermanLevel.values)
                      singleChoice(
                        key: ValueKey('level-${level.name}'),
                        label: levelLabel(t, level),
                        selected: _level == level,
                        onSelected: (_) => setState(() {
                          _level = _level == level ? null : level;
                        }),
                      ),
                  ],
                ),
                const SizedBox(height: 9),
                Text(
                  t.provLevelNote,
                  style: const TextStyle(
                    color: HululDesign.clientMuted,
                    fontSize: 12,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 10),
                SwitchListTile(
                  key: const Key('prov-sworn'),
                  contentPadding: EdgeInsets.zero,
                  value: _sworn,
                  activeTrackColor: HululDesign.clientPrimary,
                  onChanged: (value) => setState(() => _sworn = value),
                  title: Text(
                    t.provSworn,
                    style: const TextStyle(
                      color: HululDesign.clientInk,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  subtitle: Text(
                    t.provSwornSub,
                    style: const TextStyle(
                      color: HululDesign.clientMuted,
                      fontSize: 12,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 20),
        HululPanel(
          color: HululDesign.clientSuccessBg,
          borderColor: HululDesign.clientSuccessBg,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.card_giftcard_outlined,
                  color: HululDesign.clientSuccess, size: 22),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  t.provFreeOffer,
                  style: const TextStyle(
                    color: HululDesign.clientInk,
                    fontSize: 13,
                    height: 1.55,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        HululSectionHeading(
          title: t.provProof,
          description: t.provProofHint,
          color: HululDesign.clientInk,
          mutedColor: HululDesign.clientMuted,
        ),
        HululPanel(
          child: AttachmentsPicker(
            files: _files,
            onChanged: (files) => setState(() => _files = files),
            error: problems.contains(ApplicationProblem.proof),
          ),
        ),
        const SizedBox(height: 16),
        HululPanel(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          child: Column(
            children: [
              CheckboxListTile(
                key: const Key('prov-consent'),
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                activeColor: HululDesign.clientPrimary,
                value: _consent,
                onChanged: (value) => setState(() => _consent = value ?? false),
                title: Text(
                  t.provConsent,
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.4,
                    color: _tried && !_consent
                        ? const Color(0xFFB64F50)
                        : HululDesign.clientInk,
                  ),
                ),
              ),
              Divider(height: 1, color: HululDesign.clientLine),
              CheckboxListTile(
                key: const Key('prov-terms'),
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                activeColor: HululDesign.clientPrimary,
                value: _terms,
                onChanged: (value) => setState(() => _terms = value ?? false),
                title: Text(
                  t.provTerms,
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.4,
                    color: _tried && !_terms
                        ? const Color(0xFFB64F50)
                        : HululDesign.clientInk,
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
            style: TextButton.styleFrom(foregroundColor: HululDesign.clientPrimary),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const PartnerTermsScreen()),
            ),
            icon: const Icon(Icons.description_outlined),
            label: Text(t.provTermsRead),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            key: const Key('prov-send'),
            style: FilledButton.styleFrom(
              backgroundColor: HululDesign.clientPrimary,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 15),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
            ),
            onPressed: _sending ? null : _send,
            child: Text(t.provSend),
          ),
        ),
        const SizedBox(height: 20),
      ],
    );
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
    final application = widget.app;
    final office = widget.office;
    final canvas = office ? HululDesign.officeCanvas : HululDesign.clientCanvas;
    final surface = office ? HululDesign.officeSurface : HululDesign.clientSurface;
    final raised = office ? HululDesign.officeRaised : HululDesign.clientRaised;
    final ink = office ? HululDesign.officeInk : HululDesign.clientInk;
    final muted = office ? HululDesign.officeMuted : HululDesign.clientMuted;
    final line = office ? HululDesign.officeLine : HululDesign.clientLine;
    final accent = office ? HululDesign.officePrimary : HululDesign.clientPrimary;
    final (icon, statusColor, statusBackground, title, description) =
        switch (application.status) {
      ApplicationStatus.pending => (
          Icons.hourglass_top_rounded,
          office ? HululDesign.officeWarning : HululDesign.clientWarning,
          office ? HululDesign.officeWarningBg : HululDesign.clientWarningBg,
          t.provPending,
          t.provPendingText,
        ),
      ApplicationStatus.approved => (
          Icons.verified_rounded,
          office ? HululDesign.officeSuccess : HululDesign.clientSuccess,
          office ? HululDesign.officeSuccessBg : HululDesign.clientSuccessBg,
          t.provApproved,
          t.provApprovedText,
        ),
      ApplicationStatus.rejected => (
          Icons.cancel_outlined,
          const Color(0xFFB64F50),
          const Color(0xFFF8E6E5),
          t.provRejected,
          t.provRejectedText,
        ),
    };

    return ListView(
      padding: const EdgeInsetsDirectional.fromSTEB(20, 10, 20, 32),
      children: [
        if (office) ...[
          const OfficeModeStrip(),
          const SizedBox(height: 12),
        ],
        HululPanel(
          color: surface,
          borderColor: line,
          radius: HululDesign.radiusLarge,
          child: Column(
            children: [
              Container(
                width: 58,
                height: 58,
                decoration: BoxDecoration(
                  color: statusBackground,
                  borderRadius: BorderRadius.circular(18),
                ),
                alignment: Alignment.center,
                child: Icon(icon, color: statusColor, size: 30),
              ),
              const SizedBox(height: 13),
              HululStatusTag(
                label: title,
                foreground: statusColor,
                background: statusBackground,
              ),
              const SizedBox(height: 9),
              Text(
                description,
                textAlign: TextAlign.center,
                style: TextStyle(color: muted, height: 1.55, fontSize: 13),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        HululSectionHeading(
          title: application.name,
          description: providerKindLabel(t, application.kind) +
              (application.sworn ? ' · ' + t.intCertifiedTag : '') +
              ' · ' +
              application.city +
              ' ' +
              application.plz,
          color: ink,
          mutedColor: muted,
        ),
        HululPanel(
          color: surface,
          borderColor: line,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.translate_rounded, color: accent, size: 20),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      application.languages.map((language) => languageLabel(t, language)).join('، '),
                      style: TextStyle(color: ink, height: 1.55, fontSize: 13),
                    ),
                  ),
                ],
              ),
              if (application.address.isNotEmpty) ...[
                const SizedBox(height: 12),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.place_outlined, color: accent, size: 19),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        application.address,
                        style: TextStyle(color: ink, height: 1.45, fontSize: 13),
                      ),
                    ),
                  ],
                ),
              ],
              if (application.about.isNotEmpty) ...[
                const SizedBox(height: 14),
                Text(
                  application.about,
                  style: TextStyle(color: ink, height: 1.6, fontSize: 13),
                ),
              ],
              const SizedBox(height: 14),
              Text(
                t.sentOn(formatDate(context, application.createdAt, time: true)),
                style: TextStyle(color: muted, fontSize: 11),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        HululSectionHeading(
          title: t.provProof,
          color: ink,
          mutedColor: muted,
        ),
        HululPanel(
          color: surface,
          borderColor: line,
          child: AttachmentsList(files: application.files),
        ),
        if (office) ...[
          const SizedBox(height: 20),
          HululSectionHeading(
            title: t.caseNotes,
            color: ink,
            mutedColor: muted,
          ),
          for (final note in application.notes) ...[
            HululPanel(
              color: raised,
              borderColor: line,
              padding: const EdgeInsets.all(12),
              child: Text(note, style: TextStyle(color: ink, height: 1.45)),
            ),
            const SizedBox(height: 8),
          ],
          TextField(
            key: const Key('prov-note'),
            controller: _note,
            decoration: InputDecoration(
              labelText: t.asNote,
              filled: true,
              fillColor: surface,
              labelStyle: TextStyle(color: muted),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(13),
                borderSide: BorderSide(color: line),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(13),
                borderSide: BorderSide(color: accent, width: 1.5),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  key: const Key('prov-approve'),
                  style: FilledButton.styleFrom(
                    backgroundColor: HululDesign.officeSuccess,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
                  ),
                  onPressed: () => _decide(ApplicationStatus.approved),
                  icon: const Icon(Icons.check_rounded),
                  label: Text(t.provApprove),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  key: const Key('prov-reject'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFFB64F50),
                    side: const BorderSide(color: Color(0xFFE4B9B7)),
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
                  ),
                  onPressed: () => _decide(ApplicationStatus.rejected),
                  icon: const Icon(Icons.close_rounded),
                  label: Text(t.provReject),
                ),
              ),
            ],
          ),
        ],
        if (!office && application.status != ApplicationStatus.approved) ...[
          const SizedBox(height: 18),
          TextButton.icon(
            key: const Key('prov-withdraw'),
            style: TextButton.styleFrom(foregroundColor: const Color(0xFFB64F50)),
            onPressed: () => ref.read(providerApplicationProvider.notifier).withdraw(),
            icon: const Icon(Icons.delete_outline_rounded),
            label: Text(t.provWithdraw),
          ),
        ],
      ],
    );
  }}
