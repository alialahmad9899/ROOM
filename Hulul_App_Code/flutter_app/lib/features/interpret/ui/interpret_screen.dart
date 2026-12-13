import '../../../core/drafts.dart';
import '../../../core/form_draft.dart';
import '../../../core/server_config.dart';
import '../../../core/share_link.dart';
import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/format.dart';
import '../../../core/design/hulul_design.dart';
import '../../../core/widgets/clock24.dart';
import '../../../l10n/app_localizations.dart';
import '../../consents/consent_gate.dart';
import '../../documents/data/attachment.dart';
import '../../documents/data/attachments_repository.dart';
import '../../documents/ui/attachments_widgets.dart';
import '../../providers/data/provider_application.dart';
import '../../providers/ui/provider_screen.dart' show languageLabel;
import '../../requests/data/requests_repository.dart' show officeTestModeProvider;
import '../data/interpret_request.dart';

String interpretKindLabel(AppLocalizations t, InterpretKind k) => switch (k) {
      InterpretKind.appointment => t.intAppointment,
      InterpretKind.phone => t.intPhone,
      InterpretKind.document => t.intDocument,
    };

IconData interpretKindIcon(InterpretKind k) => switch (k) {
      InterpretKind.appointment => Icons.directions_walk,
      InterpretKind.phone => Icons.phone_in_talk_outlined,
      InterpretKind.document => Icons.description_outlined,
    };

String interpretStatusLabel(AppLocalizations t, InterpretStatus s) => switch (s) {
      InterpretStatus.searching => t.intSearching,
      InterpretStatus.offered => t.intOffered,
      InterpretStatus.confirmed => t.intConfirmed,
      InterpretStatus.delivered => t.intDelivered,
      InterpretStatus.notFound => t.intNotFound,
      InterpretStatus.cancelled => t.statusCancelled,
    };

(Color, Color) _statusColors(InterpretStatus s, {bool office = false}) {
  final warningBg = office ? HululDesign.officeWarningBg : HululDesign.clientWarningBg;
  final warning = office ? HululDesign.officeWarning : HululDesign.clientWarning;
  final raised = office ? HululDesign.officeRaised : HululDesign.clientRaised;
  final primaryDeep = office ? HululDesign.officePrimaryDeep : HululDesign.clientPrimaryDeep;
  final successBg = office ? HululDesign.officeSuccessBg : HululDesign.clientSuccessBg;
  final success = office ? HululDesign.officeSuccess : HululDesign.clientSuccess;
  final surface = office ? HululDesign.officeSurface : HululDesign.clientSurface;
  final muted = office ? HululDesign.officeMuted : HululDesign.clientMuted;
  return switch (s) {
    InterpretStatus.searching => (warningBg, warning),
    InterpretStatus.offered => (raised, primaryDeep),
    InterpretStatus.confirmed || InterpretStatus.delivered => (successBg, success),
    _ => (surface, muted),
  };
}

String _fmtWhen(BuildContext context, DateTime d) =>
    fmtDate(context, (l) => weekdayDate(l).add_Hm(), d);

/// "اطلب مترجم": appointment, phone call or document. [translator] = the
/// client picked this translator in the directory.
class InterpretScreen extends ConsumerStatefulWidget {
  const InterpretScreen({super.key, this.translator = ''});

  final String translator;

  @override
  ConsumerState<InterpretScreen> createState() => _InterpretScreenState();
}

class _InterpretScreenState extends ConsumerState<InterpretScreen> {
  final _scroll = ScrollController();
  late String _translator = widget.translator;
  final _code = TextEditingController();
  String? _codeMsg;
  InterpretKind _kind = InterpretKind.appointment;
  String _lang = 'ar';
  DateTime? _when;
  int _minutes = 60;
  bool _medical = false;
  bool _certified = false;
  bool _share = false;
  final _place = TextEditingController();
  final _plz = TextEditingController();
  final _note = TextEditingController();
  final _pages = TextEditingController();
  List<PickedFile> _files = [];
  bool _tried = false;
  bool _sending = false;

  // Round 19: leaving the form keeps what was typed.
  late final FormDraft _draft = FormDraft(
    store: ref.read(draftStoreProvider),
    name: 'interpret',
    fields: {'place': _place, 'plz': _plz, 'note': _note, 'pages': _pages},
    extra: () => {
      'kind': _kind.name,
      'lang': _lang,
      'minutes': _minutes,
      'medical': _medical,
      'certified': _certified,
      if (_when != null) 'when': _when!.toIso8601String(),
    },
    applyExtra: (x) {
      if (!mounted) return;
      setState(() {
        _kind = InterpretKind.values.asNameMap()[x['kind']] ?? _kind;
        _lang = x['lang'] as String? ?? _lang;
        _minutes = (x['minutes'] as num?)?.toInt() ?? _minutes;
        _medical = x['medical'] == true;
        _certified = x['certified'] == true;
        _when = DateTime.tryParse('${x['when'] ?? ''}') ?? _when;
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
    for (final c in [_place, _plz, _note, _pages, _code]) {
      c.dispose();
    }
    _scroll.dispose();
    super.dispose();
  }

  List<InterpretProblem> get _problems => interpretProblems(
      kind: _kind,
      when: _when,
      place: _place.text,
      plz: _plz.text,
      files: _files.length,
      now: DateTime.now(),
      shareConsent: _share);

  Future<void> _pickWhen() async {
    final now = DateTime.now();
    final d = await showDatePicker(
      context: context,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: now.add(const Duration(days: 120)),
      initialDate: _when ?? now.add(const Duration(days: 1)),
    );
    if (d == null || !mounted) return;
    final tm = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_when ?? DateTime(2026, 1, 1, 9)),
      builder: clock24,
    );
    if (tm == null) return;
    setState(() => _when = DateTime(d.year, d.month, d.day, tm.hour, tm.minute));
  }

  Future<void> _send() async {
    final t = AppLocalizations.of(context);
    setState(() => _tried = true);
    if (_problems.isNotEmpty) {
      if (_scroll.hasClients) {
        _scroll.animateTo(0, duration: const Duration(milliseconds: 350), curve: Curves.easeOut);
      }
      return;
    }
    if (_sending) return;
    if (_files.isNotEmpty && !await ensureSensitiveConsent(context)) return;
    setState(() => _sending = true);
    try {
      await ref.read(interpretProvider.notifier).send(
            kind: _kind,
            language: _lang,
            when: _when,
            minutes: _minutes,
            place: _place.text,
            plz: _plz.text,
            medical: _medical,
            certified: _certified,
            pages: int.tryParse(_pages.text) ?? 0,
            note: _note.text,
            files: _files,
            wantedTranslator: _translator,
            shareConsent: _share,
          );
    } on StorageFullException {
      if (mounted) {
        setState(() => _sending = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t.attStorageFull)));
      }
      return;
    }
    await _draft.done();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t.intSent)));
    context.go('/requests');
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    const label = TextStyle(fontWeight: FontWeight.w800, fontSize: 14, color: HululDesign.clientInk);
    final p = _tried ? _problems : const <InterpretProblem>[];
    const errStyle = TextStyle(color: Color(0xFFB54745), fontSize: 12);
    final doc = _kind == InterpretKind.document;
    final urgent = _when != null &&
        _when!.difference(DateTime.now()) <= const Duration(hours: 48) &&
        _when!.isAfter(DateTime.now());

    return Theme(
      data: Theme.of(context).copyWith(
        scaffoldBackgroundColor: HululDesign.clientCanvas,
        inputDecorationTheme: const InputDecorationTheme(
          filled: true,
          fillColor: HululDesign.clientSurface,
          contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.all(Radius.circular(13)),
            borderSide: BorderSide(color: HululDesign.clientLine),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.all(Radius.circular(13)),
            borderSide: BorderSide(color: HululDesign.clientLine),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.all(Radius.circular(13)),
            borderSide: BorderSide(color: HululDesign.clientPrimary, width: 1.5),
          ),
        ),
      ),
      child: Scaffold(
      backgroundColor: HululDesign.clientCanvas,
      appBar: AppBar(
        title: Text(t.intTitle, style: const TextStyle(fontWeight: FontWeight.w800)),
        backgroundColor: HululDesign.clientCanvas,
        foregroundColor: HululDesign.clientInk,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
      ),
      body: ListView(controller: _scroll,
        padding: const EdgeInsetsDirectional.fromSTEB(18, 12, 18, 30), children: [
        HululPanel(
          color: HululDesign.clientRaised,
          borderColor: HululDesign.clientRaised,
          padding: const EdgeInsets.all(15),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Icon(Icons.translate, color: HululDesign.clientPrimary, size: 22),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                _translator.isEmpty ? t.intIntro : t.intForTranslator(_translator),
                style: const TextStyle(
                  height: 1.5,
                  color: HululDesign.clientInk,
                  fontSize: 12,
                ),
              ),
            ),
          ]),
        ),
        if (_translator.isEmpty) ...[
          const SizedBox(height: 8),
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(
              child: TextField(
                key: const Key('int-code'),
                controller: _code,
                textCapitalization: TextCapitalization.characters,
                textDirection: TextDirection.ltr,
                decoration: InputDecoration(
                    labelText: t.intCode, hintText: 'ALI-4821', errorText: _codeMsg),
              ),
            ),
            const SizedBox(width: 8),
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: OutlinedButton(
                key: const Key('int-code-ok'),
                onPressed: () {
                  final p = partnerByCode(ref.read(approvedProvidersProvider), _code.text);
                  setState(() {
                    if (p == null) {
                      _codeMsg = t.intCodeUnknown;
                    } else {
                      _codeMsg = null;
                      _translator = p.name;
                      if (interpretLanguages.contains(p.languages.firstWhere(
                          (l) => interpretLanguages.contains(l),
                          orElse: () => _lang))) {
                        _lang = p.languages.firstWhere((l) => interpretLanguages.contains(l),
                            orElse: () => _lang);
                      }
                    }
                  });
                },
                child: Text(t.intCodeUse),
              ),
            ),
          ]),
        ],
        const SizedBox(height: 18),
        HululSectionHeading(title: t.intWhat),
        const SizedBox(height: 8),
        for (final k in InterpretKind.values)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Material(
              color: _kind == k ? HululDesign.clientRaised : HululDesign.clientSurface,
              borderRadius: BorderRadius.circular(16),
              child: InkWell(
                key: ValueKey('int-${k.name}'),
                borderRadius: BorderRadius.circular(16),
                onTap: () => setState(() => _kind = k),
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: _kind == k ? HululDesign.clientPrimary : HululDesign.clientLine,
                      width: _kind == k ? 1.5 : 1,
                    ),
                  ),
                  child: Row(children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: HululDesign.clientSurface,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(interpretKindIcon(k), color: HululDesign.clientPrimary, size: 20),
                    ),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Text(
                        interpretKindLabel(t, k),
                        style: const TextStyle(fontWeight: FontWeight.w700, color: HululDesign.clientInk),
                      ),
                    ),
                    if (_kind == k)
                      const Icon(Icons.check_circle, color: HululDesign.clientPrimary, size: 20),
                  ]),
                ),
              ),
            ),
          ),
        const SizedBox(height: 8),
        HululSectionHeading(title: t.intLang),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final l in interpretLanguages)
            _InterpretChoice(
              key: ValueKey('int-lang-$l'),
              label: languageLabel(t, l),
              selected: _lang == l,
              onTap: () => setState(() => _lang = l),
            ),
        ]),
        const SizedBox(height: 18),
        if (!doc) ...[
          HululSectionHeading(title: t.intWhen),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            key: const Key('int-when'),
            onPressed: _pickWhen,
            icon: const Icon(Icons.calendar_month),
            label: Text(_when == null ? t.pickDate : _fmtWhen(context, _when!)),
          ),
          if (p.contains(InterpretProblem.when)) Text(t.intWhenErr, style: errStyle),
          if (p.contains(InterpretProblem.past)) Text(t.intPastErr, style: errStyle),
          if (urgent)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: _InterpretPill(text: t.intUrgent, bg: Color(0xFFF9E8E6), fg: Color(0xFFB54745)),
            ),
          const SizedBox(height: 18),
          HululSectionHeading(title: t.intDuration),
          const SizedBox(height: 8),
          Wrap(spacing: 8, children: [
            for (final m in const [30, 60, 90, 120])
              _InterpretChoice(
                label: t.minutes(m),
                selected: _minutes == m,
                onTap: () => setState(() => _minutes = m),
              ),
          ]),
          const SizedBox(height: 8),
          SwitchListTile(
            key: const Key('int-medical'),
            contentPadding: EdgeInsets.zero,
            value: _medical,
            onChanged: (v) => setState(() => _medical = v),
            title: Text(t.intMedical, style: const TextStyle(fontWeight: FontWeight.w600)),
            subtitle: Text(t.intMedicalSub, style: const TextStyle(fontSize: 12)),
          ),
        ],
        if (_kind == InterpretKind.appointment) ...[
          TextField(
            key: const Key('int-place'),
            controller: _place,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
                labelText: t.intPlace,
                hintText: t.intPlaceHint,
                errorText: p.contains(InterpretProblem.place) ? t.required : null),
          ),
          const SizedBox(height: 8),
          TextField(
            key: const Key('int-plz'),
            controller: _plz,
            maxLength: 5,
            keyboardType: TextInputType.number,
            textDirection: TextDirection.ltr,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
                labelText: t.provPlz,
                counterText: '',
                errorText: p.contains(InterpretProblem.plz) ? t.provPlzErr : null),
          ),
        ],
        if (doc) ...[
          SwitchListTile(
            key: const Key('int-certified'),
            contentPadding: EdgeInsets.zero,
            value: _certified,
            onChanged: (v) => setState(() => _certified = v),
            title: Text(t.intCertified, style: const TextStyle(fontWeight: FontWeight.w600)),
            subtitle: Text(t.intCertifiedSub, style: const TextStyle(fontSize: 12)),
          ),
          TextField(
            key: const Key('int-pages'),
            controller: _pages,
            keyboardType: TextInputType.number,
            maxLength: 3,
            decoration: InputDecoration(labelText: t.intPagesCount, counterText: ''),
          ),
          const SizedBox(height: 8),
          HululSectionHeading(title: t.intPages),
          const SizedBox(height: 8),
          AttachmentsPicker(
            files: _files,
            onChanged: (f) => setState(() => _files = f),
            error: p.contains(InterpretProblem.files),
          ),
          CheckboxListTile(
            key: const Key('int-share'),
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            value: _share,
            onChanged: (v) => setState(() => _share = v ?? false),
            title: Text(
                _translator.isEmpty
                    ? t.intShareConsent(interpretKeepDays)
                    : t.intShareConsentNamed(_translator, interpretKeepDays),
                style: TextStyle(
                    fontSize: 12,
                    color: p.contains(InterpretProblem.consent) ? Color(0xFFB54745) : HululDesign.clientInk)),
          ),
        ],
        const SizedBox(height: 8),
        TextField(
          controller: _note,
          minLines: 2,
          maxLines: 5,
          maxLength: 1000,
          decoration: InputDecoration(labelText: t.intNote, hintText: t.intNoteHint),
        ),
        const SizedBox(height: 8),
        Text(t.intMoneyNote,
            style: const TextStyle(fontSize: 12, color: HululDesign.clientMuted, height: 1.5)),
        const SizedBox(height: 18),
        FilledButton(
          key: const Key('int-send'),
          onPressed: _sending ? null : _send,
          child: Text(t.intSend),
        ),
        const SizedBox(height: 26),
      ]),
      ),
    );
  }
}

/// Short card in "طلباتي", the office board and the translator inbox.
class InterpretCard extends ConsumerWidget {
  const InterpretCard({super.key, required this.request, this.translator});

  final InterpretRequest request;

  /// Set when shown in a translator's inbox (opens his view).
  final ProviderApplication? translator;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final r = request;
    final (bg, fg) = _statusColors(r.status);
    final last = r.thread.isEmpty ? null : r.thread.last;
    return HululPanel(
      padding: EdgeInsets.zero,
      child: InkWell(
        key: ValueKey('int-card-${r.id}'),
        borderRadius: BorderRadius.circular(20),
        onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
            builder: (_) => InterpretDetailScreen(id: r.id, translator: translator))),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Icon(interpretKindIcon(r.kind), color: HululDesign.clientPrimary),
              const SizedBox(width: 8),
              Expanded(
                child: Text('${interpretKindLabel(t, r.kind)} · ${languageLabel(t, r.language)}',
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
              ),
              if (r.open && r.urgentAt(DateTime.now()))
                _InterpretPill(text: t.urgentTag, bg: Color(0xFFF9E8E6), fg: Color(0xFFB54745)),
            ]),
            const SizedBox(height: 6),
            Wrap(spacing: 8, runSpacing: 6, children: [
              _InterpretPill(text: interpretStatusLabel(t, r.status), bg: bg, fg: fg),
              if (r.price.isNotEmpty)
                _InterpretPill(text: priceLabel(r.price), bg: HululDesign.clientSurface, fg: HululDesign.clientInk),
              if (r.medical)
                _InterpretPill(text: t.intMedicalTag, bg: Color(0xFFF9E8E6), fg: Color(0xFFB54745)),
              if (r.certified)
                _InterpretPill(text: t.intCertifiedTag, bg: HululDesign.clientRaised, fg: HululDesign.clientPrimary),
            ]),
            if (r.when != null) ...[
              const SizedBox(height: 6),
              Text('${_fmtWhen(context, r.when!)} · ${t.minutes(r.minutes)}'),
            ],
            if (r.offerName.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text('${t.intYourTranslator} ${r.offerName}',
                  style: const TextStyle(color: HululDesign.clientMuted)),
            ],
            if (last != null && last.text.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(last.text,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: HululDesign.clientMuted, fontSize: 12)),
            ],
          ]),
        ),
      ),
    );
  }
}

/// One request with its thread. Who looks: the client, the translator
/// ([translator] set) or the office (test view). The office never sees the
/// client's papers: they are only for the translator the client agreed to.
class InterpretDetailScreen extends ConsumerStatefulWidget {
  const InterpretDetailScreen({super.key, required this.id, this.translator});

  final String id;
  final ProviderApplication? translator;

  @override
  ConsumerState<InterpretDetailScreen> createState() => _InterpretDetailState();
}

class _InterpretDetailState extends ConsumerState<InterpretDetailScreen> {
  final _text = TextEditingController();
  List<PickedFile> _files = [];

  @override
  void initState() {
    super.initState();
    _text.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  ProviderApplication? get _me => widget.translator;

  InterpretBy get _by => _me != null
      ? InterpretBy.translator
      : (ref.read(officeTestModeProvider) ? InterpretBy.office : InterpretBy.client);

  Future<void> _send(InterpretRequest r) async {
    final t = AppLocalizations.of(context);
    try {
      await ref
          .read(interpretProvider.notifier)
          .addMessage(r.id, by: _by, text: _text.text, files: _files);
      _text.clear();
      setState(() => _files = []);
    } on StorageFullException {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t.attStorageFull)));
      }
    }
  }

  Future<void> _take(InterpretRequest r) async {
    final t = AppLocalizations.of(context);
    final me = _me;
    final approved = ref.read(approvedProvidersProvider);
    final name = TextEditingController(
        text: me?.name ?? (approved.isEmpty ? '' : approved.first.name));
    final phone = TextEditingController(
        text: me?.phone ?? (approved.isEmpty ? '' : approved.first.phone));
    final price = TextEditingController();
    final note = TextEditingController();
    DateTime? due;
    final officeView = ref.read(officeTestModeProvider) && me == null;
    final dialogSurface = officeView ? HululDesign.officeSurface : HululDesign.clientSurface;
    final dialogLine = officeView ? HululDesign.officeLine : HululDesign.clientLine;
    final dialogInk = officeView ? HululDesign.officeInk : HululDesign.clientInk;
    final dialogPrimary = officeView ? HululDesign.officePrimary : HululDesign.clientPrimary;
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, setD) => Dialog(
          backgroundColor: dialogSurface,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(color: dialogLine),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: officeView ? HululDesign.officeRaised : HululDesign.clientRaised,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        alignment: Alignment.center,
                        child: Icon(
                          Icons.assignment_turned_in_outlined,
                          color: dialogPrimary,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          me == null ? t.intOfferTitle : t.intTakeTitle,
                          style: TextStyle(
                            color: dialogInk,
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  if (me == null) ...[
                    TextField(
                      key: const Key('offer-name'),
                      controller: name,
                      decoration: InputDecoration(labelText: t.provName),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      key: const Key('offer-phone'),
                      controller: phone,
                      keyboardType: TextInputType.phone,
                      textDirection: TextDirection.ltr,
                      decoration: InputDecoration(labelText: t.provPhone),
                    ),
                    const SizedBox(height: 10),
                  ],
                  TextField(
                    key: const Key('offer-price'),
                    controller: price,
                    decoration: InputDecoration(
                      labelText: t.intPrice,
                      hintText: t.intPriceHint,
                    ),
                  ),
                  if (r.isDocument) ...[
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: dialogPrimary,
                        side: BorderSide(color: dialogLine),
                        minimumSize: const Size.fromHeight(44),
                      ),
                      onPressed: () async {
                        final now = DateTime.now();
                        final d = await showDatePicker(
                          context: c,
                          firstDate: now,
                          lastDate: now.add(const Duration(days: 90)),
                          initialDate: now.add(const Duration(days: 3)),
                        );
                        if (d != null) setD(() => due = d);
                      },
                      icon: const Icon(Icons.event),
                      label: Text(due == null
                          ? t.intDue
                          : fmtDate(context, weekdayDate, due!)),
                    ),
                  ],
                  const SizedBox(height: 10),
                  TextField(
                    controller: note,
                    decoration: InputDecoration(
                      labelText: t.intOfferNote,
                      hintText: t.intOfferNoteHint,
                    ),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: dialogInk,
                            side: BorderSide(color: dialogLine),
                            minimumSize: const Size.fromHeight(46),
                          ),
                          onPressed: () => Navigator.pop(c, false),
                          child: Text(t.cancel),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: FilledButton(
                          key: const Key('offer-ok'),
                          style: FilledButton.styleFrom(
                            backgroundColor: dialogPrimary,
                            foregroundColor: Colors.white,
                            minimumSize: const Size.fromHeight(46),
                          ),
                          onPressed: () => Navigator.pop(c, true),
                          child: Text(t.intOfferSend),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    if (ok == true && name.text.trim().isNotEmpty) {
      await ref.read(interpretProvider.notifier).offer(r.id,
          name: name.text,
          phone: phone.text,
          note: note.text,
          price: price.text,
          dueDate: due,
          asPartner: me != null);
    }
    // Controllers not disposed: the dialog still draws them while it
    // closes (white-screen cause, round 11); the garbage collector frees them.
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final office = ref.watch(officeTestModeProvider) && _me == null;
    final r = ref.watch(interpretProvider).where((e) => e.id == widget.id).firstOrNull;
    if (r == null) return Scaffold(appBar: AppBar());
    final n = ref.read(interpretProvider.notifier);
    final me = _me;
    final translatorView = me != null;
    final client = !office && !translatorView;
    final mineAsTranslator = translatorView && r.offerName == me.name;
    final seeFiles = client || (translatorView && translatorMaySeeFiles(r, me.name));
    final canWrite = r.status != InterpretStatus.searching || office;
    final canvasColor = office ? HululDesign.officeCanvas : HululDesign.clientCanvas;
    final surfaceColor = office ? HululDesign.officeSurface : HululDesign.clientSurface;
    final raisedColor = office ? HululDesign.officeRaised : HululDesign.clientRaised;
    final inkColor = office ? HululDesign.officeInk : HululDesign.clientInk;
    final mutedColor = office ? HululDesign.officeMuted : HululDesign.clientMuted;
    final primaryColor = office ? HululDesign.officePrimary : HululDesign.clientPrimary;
    final primaryDeepColor = office ? HululDesign.officePrimaryDeep : HululDesign.clientPrimaryDeep;
    final lineColor = office ? HululDesign.officeLine : HululDesign.clientLine;
    final successColor = office ? HululDesign.officeSuccess : HululDesign.clientSuccess;
    final warningColor = office ? HululDesign.officeWarning : HululDesign.clientWarning;
    final errorColor = office ? HululDesign.officeWarning : const Color(0xFFB54745);
    final errorBgColor = office ? HululDesign.officeWarningBg : const Color(0xFFF9E8E6);
    final (bg, fg) = _statusColors(r.status, office: office);
    final wa = whatsappUri(r.offerPhone);
    final h = TextStyle(fontWeight: FontWeight.w800, color: inkColor);

    return Theme(
      data: Theme.of(context).copyWith(
        scaffoldBackgroundColor: canvasColor,
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: surfaceColor,
          contentPadding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
          border: OutlineInputBorder(
            borderRadius: const BorderRadius.all(Radius.circular(13)),
            borderSide: BorderSide(color: lineColor),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: const BorderRadius.all(Radius.circular(13)),
            borderSide: BorderSide(color: lineColor),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: const BorderRadius.all(Radius.circular(13)),
            borderSide: BorderSide(color: primaryColor, width: 1.5),
          ),
        ),
      ),
      child: Scaffold(
      backgroundColor: canvasColor,
      appBar: AppBar(
        title: Text(interpretKindLabel(t, r.kind), style: const TextStyle(fontWeight: FontWeight.w800)),
        backgroundColor: canvasColor,
        foregroundColor: inkColor,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
      ),
      body: Column(children: [
        if (translatorView)
          Container(
            width: double.infinity,
            decoration: BoxDecoration(
              color: raisedColor,
              border: Border(bottom: BorderSide(color: lineColor)),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Text(
              t.partnerViewNote(me.name),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12,
                color: primaryDeepColor,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        Expanded(
          child: ListView(padding: const EdgeInsets.all(18), children: [
            HululPanel(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Wrap(spacing: 8, runSpacing: 6, children: [
                  _InterpretPill(text: interpretStatusLabel(t, r.status), bg: bg, fg: fg),
                  _InterpretPill(text: languageLabel(t, r.language), bg: raisedColor, fg: primaryColor),
                  if (r.medical)
                    _InterpretPill(text: t.intMedicalTag, bg: errorBgColor, fg: errorColor),
                  if (r.certified)
                    _InterpretPill(text: t.intCertifiedTag, bg: raisedColor, fg: primaryColor),
                ]),
                if (r.when != null) ...[
                  const SizedBox(height: 8),
                  Text('${_fmtWhen(context, r.when!)} · ${t.minutes(r.minutes)}', style: h),
                ],
                if (r.place.isNotEmpty) Text('${r.place}, ${r.plz}'),
                if (r.isDocument) Text(t.intPagesShown(r.pages)),
                if (r.note.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(r.note, style: TextStyle(color: mutedColor)),
                ],
                if (r.wantedTranslator.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(t.intWanted(r.wantedTranslator),
                      style: TextStyle(fontSize: 12, color: mutedColor)),
                ],
              ]),
            ),
            if (r.isDocument) ...[
              const SizedBox(height: 12),
              Text(t.intClientPapers, style: h),
              const SizedBox(height: 6),
              if (seeFiles && r.files.isNotEmpty)
                AttachmentsList(files: r.files)
              else
                Text(r.files.isEmpty && r.finishedAt != null ? t.intFilesDeleted : t.intFilesPrivate,
                    style: TextStyle(color: mutedColor, fontSize: 12)),
            ],
            if (r.offerName.isNotEmpty) ...[
              const SizedBox(height: 12),
              HululPanel(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(t.intYourTranslator, style: TextStyle(color: mutedColor)),
                  Row(children: [
                    Icon(Icons.verified, color: successColor, size: 18),
                    const SizedBox(width: 4),
                    Text(r.offerName, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                  ]),
                  if (r.price.isNotEmpty) Text('${t.intPrice}: ${priceLabel(r.price)}', style: h),
                  if (r.dueDate != null)
                    Text('${t.intDue}: ${fmtDate(context, weekdayDate, r.dueDate!)}'),
                  if (r.offerNote.isNotEmpty) Text(r.offerNote),
                  const SizedBox(height: 8),
                  if (client)
                    Wrap(spacing: 8, runSpacing: 8, children: [
                      if (r.offerPhone.isNotEmpty)
                        OutlinedButton.icon(
                          onPressed: () => launchUrl(Uri(scheme: 'tel', path: r.offerPhone)),
                          icon: const Icon(Icons.call),
                          label: Text(t.call),
                        ),
                      if (wa != null)
                        OutlinedButton.icon(
                          onPressed: () => launchUrl(wa, mode: LaunchMode.externalApplication),
                          icon: const Icon(Icons.chat),
                          label: const Text('WhatsApp'),
                        ),
                    ]),
                  const SizedBox(height: 6),
                  Text(t.intPayDirect,
                      style: TextStyle(fontSize: 11, color: mutedColor, height: 1.4)),
                ]),
              ),
            ],
            if (client && r.status == InterpretStatus.offered) ...[
              const SizedBox(height: 10),
              FilledButton.icon(
                key: const Key('int-confirm'),
                onPressed: () => n.confirm(r.id),
                icon: const Icon(Icons.check),
                label: Text(t.intConfirm),
              ),
            ],
            if (translatorView && r.certified && !me.sworn && r.status == InterpretStatus.searching)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Text(t.intCertifiedHint,
                    style: TextStyle(color: warningColor, fontWeight: FontWeight.w600)),
              ),
            if ((office || (translatorView && !mineAsTranslator)) &&
                r.status == InterpretStatus.searching) ...[
              const SizedBox(height: 12),
              FilledButton(
                key: const Key('int-take'),
                onPressed: () => _take(r),
                child: Text(translatorView ? t.intTake : t.intFound),
              ),
              if (office)
                TextButton(onPressed: () => n.notFound(r.id), child: Text(t.intNotFoundBtn)),
            ],
            if (mineAsTranslator && r.isDocument && r.status == InterpretStatus.confirmed)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Text(t.intDeliverHint,
                    style: TextStyle(color: primaryColor, fontWeight: FontWeight.w600)),
              ),
            if (r.thread.isNotEmpty) ...[
              const SizedBox(height: 16),
              Text(t.threadTitle, style: h),
              const SizedBox(height: 8),
              for (final m in r.thread) _Msg(m: m, viewer: _by, office: office),
            ],
            if (r.status == InterpretStatus.delivered && client)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(t.intDeliveredNote(interpretKeepDays),
                    style: TextStyle(fontSize: 12, color: mutedColor)),
              ),
            if (client && r.open)
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: TextButton(
                  onPressed: () => n.cancel(r.id),
                  child: Text(t.cancel, style: TextStyle(color: errorColor)),
                ),
              ),
          ]),
        ),
        if (canWrite && (client || office || mineAsTranslator))
          Container(
            decoration: BoxDecoration(
              color: surfaceColor,
              border: Border(top: BorderSide(color: lineColor)),
            ),
            padding: const EdgeInsets.fromLTRB(8, 8, 8, 10),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              if (_files.isNotEmpty)
                AttachmentsPicker(
                    files: _files, onChanged: (f) => setState(() => _files = f), single: true),
              Row(children: [
                IconButton(
                  key: const Key('int-attach'),
                  onPressed: () async {
                    final picked = await pickAttachments(context, alreadyPicked: _files.length);
                    if (picked.isNotEmpty) setState(() => _files = [..._files, ...picked]);
                  },
                  icon: Icon(Icons.attach_file, color: primaryColor),
                ),
                Expanded(
                  child: TextField(
                    key: const Key('int-text'),
                    controller: _text,
                    decoration: InputDecoration(
                      hintText: t.threadHint,
                      isDense: true,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(24)),
                    ),
                  ),
                ),
                IconButton(
                  key: const Key('int-send-msg'),
                  onPressed: _text.text.trim().isEmpty && _files.isEmpty ? null : () => _send(r),
                  icon: Icon(Icons.send, color: primaryColor),
                ),
              ]),
            ]),
          ),
      ]),
      ),
    );
  }
}

class _Msg extends StatelessWidget {
  const _Msg({required this.m, required this.viewer, required this.office});

  final InterpretMessage m;
  final InterpretBy viewer;
  final bool office;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final mine = m.by == viewer;
    final surface = office ? HululDesign.officeSurface : HululDesign.clientSurface;
    final line = office ? HululDesign.officeLine : HululDesign.clientLine;
    final ink = office ? HululDesign.officeInk : HululDesign.clientInk;
    final muted = office ? HululDesign.officeMuted : HululDesign.clientMuted;
    final primary = office ? HululDesign.officePrimary : HululDesign.clientPrimary;
    final primaryDeep = office ? HululDesign.officePrimaryDeep : HululDesign.clientPrimaryDeep;
    final who = switch (m.by) {
      InterpretBy.client => t.intByClient,
      InterpretBy.translator => t.intByTranslator,
      InterpretBy.office => t.officeName,
    };
    return Align(
      alignment: mine ? AlignmentDirectional.centerEnd : AlignmentDirectional.centerStart,
      child: Container(
        constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * .82),
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: mine ? primary : surface,
          borderRadius: BorderRadius.circular(16),
          border: mine ? null : Border.all(color: line),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(
            who,
            style: TextStyle(
              color: mine ? Colors.white : primaryDeep,
              fontWeight: FontWeight.w700,
              fontSize: 12,
            ),
          ),
          if (m.files.isNotEmpty) AttachmentsList(files: m.files),
          if (m.text.isNotEmpty)
            Text(m.text, style: TextStyle(color: mine ? Colors.white : ink, height: 1.45)),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: Text(
              _fmtWhen(context, m.at),
              style: TextStyle(
                fontSize: 11,
                color: mine ? const Color(0xD9FFFFFF) : muted,
              ),
            ),
          ),
        ]),
      ),
    );
  }
}

/// "صندوق طلباتي كمترجم": the partner's inbox (approved translator on this
/// phone). With the server this is his own login.
class PartnerInboxScreen extends ConsumerWidget {
  const PartnerInboxScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final me = ref.watch(myPartnerProvider);
    final all = [for (final r in ref.watch(interpretProvider)) if (!r.mine || !serverConfigured) r];
    final inbox = me == null
        ? const <InterpretRequest>[]
        : translatorInbox(all, me: me.name, languages: me.languages);
    final open = [for (final r in inbox) if (r.status == InterpretStatus.searching) r];
    final mine = [for (final r in inbox) if (r.status != InterpretStatus.searching) r];
    return Scaffold(
      backgroundColor: HululDesign.clientCanvas,
      appBar: AppBar(
        title: Text(t.partnerInbox, style: const TextStyle(fontWeight: FontWeight.w800)),
        backgroundColor: HululDesign.clientCanvas,
        foregroundColor: HululDesign.clientInk,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
      ),
      body: me == null
          ? Center(child: Text(t.partnerNotApproved, textAlign: TextAlign.center))
          : ListView(
              padding: const EdgeInsetsDirectional.fromSTEB(18, 12, 18, 30),
              children: [
              InviteKit(me: me, fromCode: all.where((r) => r.wantedTranslator == me.name).length),
              const SizedBox(height: 14),
              Text(t.partnerInboxSub, style: const TextStyle(color: HululDesign.clientMuted, height: 1.5)),
              const SizedBox(height: 14),
              HululSectionHeading(title: t.partnerNew),
              const SizedBox(height: 2),
              if (open.isEmpty)
                Text(t.officeNothing, style: const TextStyle(color: HululDesign.clientMuted))
              else
                for (final r in open) ...[
                  InterpretCard(request: r, translator: me),
                  const SizedBox(height: 10),
                ],
              const SizedBox(height: 14),
              const SizedBox(height: 6),
              HululSectionHeading(title: t.partnerMine),
              const SizedBox(height: 2),
              if (mine.isEmpty)
                Text(t.officeNothing, style: const TextStyle(color: HululDesign.clientMuted))
              else
                for (final r in mine) ...[
                  InterpretCard(request: r, translator: me),
                  const SizedBox(height: 10),
                ],
            ]),
    );
  }
}

/// Top of the translator inbox: founding-partner period and the text he
/// sends his clients (code instead of a link: works before the store links
/// exist and in every city).
class InviteKit extends StatelessWidget {
  const InviteKit({super.key, required this.me, required this.fromCode});

  final ProviderApplication me;

  /// Requests that came to him by name/code.
  final int fromCode;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final free = me.freeUntil;
    final text = '${t.inviteText(me.name, me.code)}\n${partnerLink(me.code)}';
    return HululPanel(
      padding: const EdgeInsets.all(16),
      color: HululDesign.clientRaised,
      borderColor: HululDesign.clientLine,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: HululDesign.clientSurface,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.workspace_premium_outlined, color: HululDesign.clientPrimary),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              t.foundingPartner,
              style: const TextStyle(
                color: HululDesign.clientInk,
                fontWeight: FontWeight.w800,
                fontSize: 18,
              ),
            ),
          ),
        ]),
        if (free != null) ...[
          const SizedBox(height: 7),
          Text(
            t.freeUntil(fmtDate(context, numericDate, free)),
            style: const TextStyle(color: HululDesign.clientPrimaryDeep, fontWeight: FontWeight.w700),
          ),
        ],
        const SizedBox(height: 12),
        Text(t.yourCode, style: const TextStyle(color: HululDesign.clientMuted, fontSize: 12)),
        SelectableText(
          me.code,
          key: const Key('partner-code'),
          style: const TextStyle(
            color: HululDesign.clientPrimaryDeep,
            fontSize: 28,
            fontWeight: FontWeight.w800,
            letterSpacing: 2,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          t.inviteWhy,
          style: const TextStyle(color: HululDesign.clientInk, height: 1.5, fontSize: 12),
        ),
        const SizedBox(height: 12),
        Wrap(spacing: 8, runSpacing: 8, children: [
          FilledButton.icon(
            key: const Key('invite-whatsapp'),
            style: FilledButton.styleFrom(
              backgroundColor: HululDesign.clientPrimary,
              foregroundColor: Colors.white,
              minimumSize: const Size.fromHeight(44),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: () => launchUrl(Uri.https('wa.me', '/', {'text': text}),
                mode: LaunchMode.externalApplication),
            icon: const Icon(Icons.chat),
            label: Text(t.inviteSend),
          ),
          OutlinedButton.icon(
            key: const Key('invite-share'),
            style: OutlinedButton.styleFrom(
              foregroundColor: HululDesign.clientPrimaryDeep,
              backgroundColor: HululDesign.clientSurface,
              side: const BorderSide(color: HululDesign.clientLine),
            ),
            onPressed: () => shareText(text),
            icon: const Icon(Icons.share),
            label: Text(t.inviteShare),
          ),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: HululDesign.clientPrimaryDeep,
              backgroundColor: HululDesign.clientSurface,
              side: const BorderSide(color: HululDesign.clientLine),
            ),
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: text));
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t.chatCopied)));
              }
            },
            icon: const Icon(Icons.copy),
            label: Text(t.chatCopy),
          ),
        ]),
        const SizedBox(height: 10),
        Text(
          t.fromCodeCount(fromCode),
          style: const TextStyle(color: HululDesign.clientMuted, fontSize: 12),
        ),
      ]),
    );
  }
}


/// Choice control for the translation request flow.
class _InterpretChoice extends StatelessWidget {
  const _InterpretChoice({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
        color: selected ? HululDesign.clientRaised : HululDesign.clientSurface,
        shape: StadiumBorder(
          side: BorderSide(
            color: selected ? HululDesign.clientPrimary : HululDesign.clientLine,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Text(label, style: TextStyle(
                color: selected ? HululDesign.clientPrimaryDeep : HululDesign.clientInk,
                fontSize: 13,
                fontWeight: FontWeight.w700,
              )),
              if (selected) ...[
                const SizedBox(width: 6),
                const Icon(Icons.check, size: 15, color: HululDesign.clientPrimary),
              ],
            ]),
          ),
        ),
      );
}

/// Compact status label for translation requests.
class _InterpretPill extends StatelessWidget {
  const _InterpretPill({
    required this.text,
    required this.bg,
    required this.fg,
  });

  final String text;
  final Color bg;
  final Color fg;

  @override
  Widget build(BuildContext context) => HululStatusTag(
        label: text,
        background: bg,
        foreground: fg,
      );
}
