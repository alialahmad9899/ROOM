import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/widgets/pick_field.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/design/hulul_design.dart';
import '../../directory/data/place.dart' show lawyerSpecs;
import 'lawyer_case_actions.dart' show lawConsentMark;
import '../../directory/ui/directory_screen.dart' show specLabel;
import '../../../core/widgets/choice_pill.dart';
import '../../../l10n/app_localizations.dart';
import '../../documents/data/attachment.dart';
import '../../documents/data/attachments_repository.dart';
import '../../documents/ui/attachments_widgets.dart';
import '../../documents/ui/scan_screen.dart';
import '../data/requests_repository.dart';
import '../data/service_request.dart';
import '../domain/request_rules.dart' show openSameTopic;
import 'request_widgets.dart';
import '../../chat/ui/voice_note_field.dart';
import '../../../core/widgets/missing_fields.dart';
import '../../../core/drafts.dart';

class NewRequestScreen extends ConsumerStatefulWidget {
  const NewRequestScreen({super.key, this.prefill, this.start, this.kind});

  /// Round 14: 'lawyer' = the case-with-a-lawyer form (own home button);
  /// anything else = "عندي بوست أو معاملة" (no kind chooser any more).
  final String? kind;

  /// Filled in from another screen, e.g. "help me renew" in أوراقي.
  final RequestPrefill? prefill;

  /// Home hero (owner 2026-11-25, model B): 'scan' opens the camera scanner,
  /// 'file' the file picker, right after the form opens.
  final String? start;

  @override
  ConsumerState<NewRequestScreen> createState() => _NewRequestScreenState();
}

class _NewRequestScreenState extends ConsumerState<NewRequestScreen> with WidgetsBindingObserver {
  final _form = GlobalKey<FormState>();
  final _storyKey = GlobalKey();
  final _agencyKey = GlobalKey();
  final _lawConsentKey = GlobalKey();
  // A prefilled title (e.g. "renew my residence") opens the story text.
  late final _details = TextEditingController(
      text: [widget.prefill?.title ?? '', widget.prefill?.details ?? '']
          .where((e) => e.trim().isNotEmpty)
          .join(String.fromCharCode(10)));
  late final RequestKind _kind = widget.kind == 'lawyer'
      ? RequestKind.lawyerCase
      : (widget.prefill?.kind ?? RequestKind.letter);
  // Owner 2026-12-01: every request is sorted by its type, so the type
  // must be chosen ("غير ذلك" stays possible).
  Agency? _agency;
  bool _agencyMissing = false;
  // Case with a lawyer (owner 2026-12-01).
  String? _lawSpec;
  String _bhs = 'unknown';
  bool _lawConsent = false;
  bool _lawMissing = false;
  String _lawHave = 'search'; // 'have' = own lawyer already, 'search' = Hulul finds one
  String _caseOpen = 'no'; // 'yes' = a case is already running
  final _lawyerName = TextEditingController();
  final _lawyerContact = TextEditingController();
  final _caseRef = TextEditingController();
  late DateTime? _deadline = widget.prefill?.deadline;
  late bool _hasDeadline = widget.prefill?.deadline != null;
  bool _urgent = false;
  bool _sending = false;
  List<PickedFile> _files = [];
  // Round 11: the story by text OR by voice (one of them is needed).
  RecordedVoice? _voice;
  bool _storyMissing = false;

  // ---- Round 18 (owner): drafts ------------------------------------------
  // Leaving the app (or this page) keeps everything; stored encrypted on
  // the phone (core/drafts.dart). A form opened with ready values from
  // another screen starts fresh and does not overwrite the draft.
  Timer? _draftTimer;
  late final DraftStore _store = ref.read(draftStoreProvider);
  bool _draftDone = false;
  bool _restoring = false;
  late final bool _useDraft = widget.prefill == null;
  String get _draftName => _kind == RequestKind.lawyerCase ? 'request_lawyer' : 'request_letter';

  @override
  void setState(VoidCallback fn) {
    super.setState(fn);
    _saveDraftSoon();
  }

  void _saveDraftSoon() {
    if (!_useDraft || _draftDone || _restoring) return;
    _draftTimer?.cancel();
    _draftTimer = Timer(const Duration(milliseconds: 700), _saveDraft);
  }

  bool get _draftEmpty =>
      _details.text.trim().isEmpty &&
      _voice == null &&
      _files.isEmpty &&
      _agency == null &&
      _lawSpec == null &&
      !_lawConsent &&
      _lawyerName.text.trim().isEmpty &&
      _lawyerContact.text.trim().isEmpty &&
      _caseRef.text.trim().isEmpty &&
      !_hasDeadline &&
      !_urgent;

  Map<String, dynamic> _draftJson() => {
        'details': _details.text,
        'agency': _agency?.name,
        'lawSpec': _lawSpec,
        'bhs': _bhs,
        'lawConsent': _lawConsent,
        'lawHave': _lawHave,
        'caseOpen': _caseOpen,
        'lawyerName': _lawyerName.text,
        'lawyerContact': _lawyerContact.text,
        'caseRef': _caseRef.text,
        'hasDeadline': _hasDeadline,
        'deadline': _deadline?.toIso8601String(),
        'urgent': _urgent,
        'files': [for (final f in _files) {'n': f.name, 'b': base64Encode(f.bytes)}],
        if (_voice != null) 'voice': {'n': _voice!.file.name, 'b': base64Encode(_voice!.file.bytes), 's': _voice!.seconds},
      };

  Future<void> _saveDraft() async {
    _draftTimer?.cancel();
    if (!_useDraft || _draftDone) return;
    final store = _store;
    if (_draftEmpty) {
      await store.clear(_draftName);
    } else {
      await store.write(_draftName, _draftJson());
    }
  }

  Future<void> _restoreDraft() async {
    final store = _store;
    final d = await store.read(_draftName);
    if (d == null || !mounted) return;
    _restoring = true;
    try {
      setState(() {
        _details.text = d['details'] as String? ?? '';
        _agency = Agency.values.asNameMap()[d['agency']];
        _lawSpec = d['lawSpec'] as String?;
        _bhs = d['bhs'] as String? ?? 'unknown';
        _lawConsent = d['lawConsent'] as bool? ?? false;
        _lawHave = d['lawHave'] as String? ?? 'search';
        _caseOpen = d['caseOpen'] as String? ?? 'no';
        _lawyerName.text = d['lawyerName'] as String? ?? '';
        _lawyerContact.text = d['lawyerContact'] as String? ?? '';
        _caseRef.text = d['caseRef'] as String? ?? '';
        _hasDeadline = d['hasDeadline'] as bool? ?? false;
        _deadline = d['deadline'] == null ? null : DateTime.tryParse(d['deadline'] as String);
        _urgent = d['urgent'] as bool? ?? false;
        _files = [
          ..._files,
          for (final f in (d['files'] as List? ?? const []))
            PickedFile(f['n'] as String, base64Decode(f['b'] as String)),
        ];
        final v = d['voice'];
        if (v is Map) {
          _voice = RecordedVoice(PickedFile(v['n'] as String, base64Decode(v['b'] as String)), v['s'] as int? ?? 0);
        }
      });
    } catch (_) {
      // A damaged draft must never block the form.
    } finally {
      _restoring = false;
    }
    if (!_draftEmpty && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(AppLocalizations.of(context).draftRestored),
        action: SnackBarAction(
          label: AppLocalizations.of(context).draftDiscard,
          onPressed: _discardDraft,
        ),
      ));
    }
  }

  Future<void> _discardDraft() async {
    await _store.clear(_draftName);
    if (!mounted) return;
    _restoring = true;
    setState(() {
      _details.clear();
      _agency = null;
      _lawSpec = null;
      _bhs = 'unknown';
      _lawConsent = false;
      _lawHave = 'search';
      _caseOpen = 'no';
      _lawyerName.clear();
      _lawyerContact.clear();
      _caseRef.clear();
      _hasDeadline = false;
      _deadline = null;
      _urgent = false;
      _files = [];
      _voice = null;
    });
    _restoring = false;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) _saveDraft();
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _store; // read the store while mounted (dispose must not use ref)
    for (final c in [_details, _lawyerName, _lawyerContact, _caseRef]) {
      c.addListener(_saveDraftSoon);
    }
    if (_useDraft) _restoreDraft();
    final start = widget.start;
    if (start == 'scan' || start == 'file') {
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        if (!mounted) return;
        final picked = start == 'scan'
            ? [?await openScanner(context)]
            : await pickAttachments(context, alreadyPicked: 0);
        if (mounted && picked.isNotEmpty) setState(() => _files = [..._files, ...picked]);
      });
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    // Going back with something typed keeps it too.
    if (_useDraft && !_draftDone) {
      _draftEmpty ? _store.clear(_draftName) : _store.write(_draftName, _draftJson());
    }
    _draftTimer?.cancel();
    _details.dispose();
    _lawyerName.dispose();
    _lawyerContact.dispose();
    _caseRef.dispose();
    super.dispose();
  }

  Future<void> _pickDeadline() async {
    final now = DateTime.now();
    final d = await showDatePicker(
      context: context,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: DateTime(now.year + 1, now.month, now.day),
      initialDate: _deadline ?? now.add(const Duration(days: 14)),
    );
    if (d != null) setState(() => _deadline = d);
  }

  DateTime _inDays(int d) {
    final n = DateTime.now();
    return DateTime(n.year, n.month, n.day + d);
  }

  Widget _deadlineSection(AppLocalizations t) {
    final now = DateTime.now();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(children: [
          Expanded(
            child: _KindOption(
              key: const ValueKey('deadline-yes'),
              icon: Icons.event_busy_outlined,
              label: t.deadlineYes,
              selected: _hasDeadline,
              onTap: () => setState(() => _hasDeadline = true),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _KindOption(
              key: const ValueKey('deadline-no'),
              icon: Icons.event_available_outlined,
              label: t.deadlineNo,
              selected: !_hasDeadline,
              onTap: () => setState(() {
                _hasDeadline = false;
                _deadline = null;
              }),
            ),
          ),
        ]),
        if (_hasDeadline) ...[
          const SizedBox(height: 10),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final (label, days) in [(t.in1w, 7), (t.in2w, 14), (t.in1m, 30)])
              ChoicePill(
                label: label,
                selected: _deadline == _inDays(days),
                onTap: () => setState(() => _deadline = _inDays(days)),
              ),
            ChoicePill(
              icon: Icons.calendar_month,
              label: t.pickDate,
              selected: false,
              onTap: _pickDeadline,
            ),
          ]),
          const SizedBox(height: 10),
          if (_deadline != null)
            AppCard(
              child: Row(children: [
                const Icon(Icons.event_outlined, color: AppColors.primary),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(t.deadlineLabel(formatDate(context, _deadline!)),
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                ),
                DeadlineChip(deadline: _deadline, now: now),
              ]),
            )
          else
            Text(t.deadlineHint, style: const TextStyle(fontSize: AppText.s, color: AppColors.muted)),
        ],
      ],
    );
  }

  Future<void> _send() async {
    final formOk = _form.currentState!.validate();
    final law = _kind == RequestKind.lawyerCase;
    final storyOk = _details.text.trim().isNotEmpty || _voice != null;
    setState(() {
      _storyMissing = !storyOk;
      _agencyMissing = !law && _agency == null;
      _lawMissing = law &&
          (!_lawConsent || (_lawHave == 'have' && (_lawyerName.text.trim().isEmpty || _lawyerContact.text.trim().isEmpty)));
    });
    if (_sending || !formOk || !storyOk || (!law && _agency == null) || _lawMissing) {
      // Round 18 (owner): straight to the FIRST missing thing, already red.
      if (!_sending) {
        scrollToFirstMissing(form: _form, marks: [
          if (!law && _agency == null) _agencyKey,
          if (!storyOk) _storyKey,
          if (law && !_lawConsent) _lawConsentKey,
        ]);
      }
      return;
    }
    final t = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    // Round 18 (owner, point 5): an open request of the same topic without a
    // price yet -> ask whether this goes into it; else a separate request
    // (it sits in the same topic folder).
    if (!law && _agency != null) {
      final open = openSameTopic(ref.read(requestsProvider).value ?? const [], _agency!);
      if (open != null) {
        final join = await showDialog<bool>(
          context: context,
          builder: (c) => AlertDialog(
            title: Text(t.reqJoinAsk),
            content: Text(t.reqJoinSub(agencyLabel(t, _agency!))),
            actions: [
              TextButton(
                  key: const Key('req-join-no'),
                  onPressed: () => Navigator.pop(c, false),
                  child: Text(t.reqJoinNo)),
              FilledButton(
                  key: const Key('req-join-yes'),
                  onPressed: () => Navigator.pop(c, true),
                  child: Text(t.reqJoinYes)),
            ],
          ),
        );
        if (join == null || !mounted) return;
        if (join) {
          setState(() => _sending = true);
          try {
            await ref.read(requestsProvider.notifier).addLine(open.id,
                by: EntryBy.client,
                text: [
                  _details.text.trim(),
                  if (_deadline != null) t.deadlineLabel(formatDate(context, _deadline!)),
                  if (_urgent) t.urgentTag,
                ].where((x) => x.isNotEmpty).join(String.fromCharCode(10)),
                files: [..._files, if (_voice != null) _voice!.file]);
          } on StorageFullException {
            setState(() => _sending = false);
            messenger.showSnackBar(SnackBar(content: Text(t.attStorageFull)));
            return;
          }
          _draftDone = true;
          _draftTimer?.cancel();
          if (_useDraft) await _store.clear(_draftName);
          if (!mounted) return;
          messenger.showSnackBar(SnackBar(content: Text(t.reqJoined)));
          GoRouter.of(context).pushReplacement('/request/${open.id}');
          return;
        }
      }
    }
    if (!mounted) return;
    setState(() => _sending = true);
    final ServiceRequest sent;
    try {
      sent = await ref.read(requestsProvider.notifier).send(
            kind: _kind,
            // Owner 2026-12-02: no title to type; the office sees type + office.
            title: autoTitle(t, _kind, _agency ?? Agency.other),
            details: law ? _lawDetails(AppLocalizations.of(context)) : _details.text,
            urgent: _urgent,
            deadline: _deadline,
            files: [..._files, if (_voice != null) _voice!.file],
            agency: _agency ?? Agency.other,
          );
    } on StorageFullException {
      setState(() => _sending = false);
      messenger.showSnackBar(SnackBar(content: Text(t.attStorageFull)));
      return;
    }
    // Sent: the draft is gone.
    _draftDone = true;
    _draftTimer?.cancel();
    if (_useDraft) await _store.clear(_draftName);
    if (!mounted) return;
    // Owner 2026-12-07: the Vollmacht is asked only after the client accepted
    // and paid the price (inside the request), not right after sending.
    final router = GoRouter.of(context);
    messenger.showSnackBar(SnackBar(content: Text(t.reqSent)));
    // Round 11: straight into the new request's own page.
    router.pushReplacement('/request/${sent.id}');
  }

  /// The case facts on top of the client's own words, readable for the office.
  String _lawDetails(AppLocalizations t) => [
        '${t.lawSpecTitle}: ${(_lawSpec == null || _lawSpec == 'other') ? t.lawSpecOffice : specLabel(t, _lawSpec!)}',
        if (_lawHave == 'have')
          '${t.lawHaveTitle}: ${t.lawHaveYes} – ${_lawyerName.text.trim()} ${_lawyerContact.text.trim()}'
        else
          '${t.lawHaveTitle}: ${t.lawHaveSearch}',
        '${t.lawCaseTitle}: ${_caseOpen == 'yes' ? '${t.lawCaseYes} ${_caseRef.text.trim()}' : t.lawCaseNo}',
        '${t.lawBhsTitle}: ${switch (_bhs) { 'yes' => t.lawBhsYes, 'no' => t.lawBhsNo, _ => t.lawBhsUnknown }}',
        '$lawConsentMark ${t.lawConsent} (${DateTime.now().toIso8601String().substring(0, 16)})',
        '',
        _details.text,
      ].join(String.fromCharCode(10));

  Widget _lawSection(AppLocalizations t, TextStyle? label) {
    Widget heading(String value) => Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Row(
            children: [
              Container(
                width: 4,
                height: 18,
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
    Widget pills(List<(String, String)> items, String? value, ValueChanged<String> on) => Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final (k, l) in items)
              ChoiceChip(
                key: ValueKey('law-$k'),
                label: Text(l),
                selected: value == k,
                onSelected: (_) => setState(() {
                  on(k);
                  _lawMissing = false;
                }),
              ),
          ],
        );
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.softBlue,
          borderRadius: BorderRadius.circular(AppRadius.tile),
          border: Border.all(color: AppColors.line),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.gavel_outlined, color: AppColors.primary, size: 20),
            const SizedBox(width: 9),
            Expanded(
              child: Text(
                t.lawNote,
                style: const TextStyle(height: 1.45, color: AppColors.ink, fontSize: AppText.s),
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: AppSpace.m),
      // Owner 2026-12-01: clear from the start: own lawyer or Hulul searches,
      // a case already running or not.
      heading(t.lawHaveTitle),
      const SizedBox(height: AppSpace.s),
      pills([('search', t.lawHaveSearch), ('have', t.lawHaveYes)], _lawHave, (k) => _lawHave = k),
      if (_lawHave == 'have') ...[
        const SizedBox(height: AppSpace.s),
        TextFormField(
          key: const Key('law-lawyer-name'),
          controller: _lawyerName,
          maxLength: 80,
          validator: (v) => (v ?? '').trim().isEmpty ? t.required : null,
          decoration: InputDecoration(labelText: t.lawLawyerName),
        ),
        TextFormField(
          key: const Key('law-lawyer-contact'),
          controller: _lawyerContact,
          maxLength: 80,
          validator: (v) => (v ?? '').trim().isEmpty ? t.required : null,
          decoration: InputDecoration(labelText: t.lawLawyerContact),
        ),
      ],
      const SizedBox(height: AppSpace.m),
      heading(t.lawCaseTitle),
      const SizedBox(height: AppSpace.s),
      pills([('no', t.lawCaseNo), ('yes', t.lawCaseYes)], _caseOpen, (k) => _caseOpen = k),
      if (_caseOpen == 'yes')
        TextField(
          key: const Key('law-case-ref'),
          controller: _caseRef,
          maxLength: 60,
          decoration: InputDecoration(labelText: t.lawCaseRef),
        ),
      const SizedBox(height: AppSpace.m),
      heading(t.lawSpecTitle),
      const SizedBox(height: AppSpace.s),
      pills([for (final k in lawyerSpecs.keys) (k, specLabel(t, k)), ('other', t.lawSpecOffice)], _lawSpec,
          (k) => _lawSpec = k),
      const SizedBox(height: AppSpace.m),
      heading(t.lawBhsTitle),
      const SizedBox(height: AppSpace.s),
      pills([('yes', t.lawBhsYes), ('no', t.lawBhsNo), ('unknown', t.lawBhsUnknown)], _bhs, (k) => _bhs = k),
      CheckboxListTile(
        key: const Key('law-consent'),
        contentPadding: EdgeInsets.zero,
        // Round 18: a missing tick shows red like a missing field.
        isError: _lawMissing && !_lawConsent,
        tileColor: _lawMissing && !_lawConsent
            ? AppColors.errorSoft
            : (_lawConsent ? AppColors.softBlue : null),
        value: _lawConsent,
        onChanged: (v) => setState(() {
          _lawConsent = v ?? false;
          _lawMissing = false;
        }),
        title: KeyedSubtree(key: _lawConsentKey, child: Text(t.lawConsent)),
      ),
      if (_lawMissing)
        Text(t.lawMissing,
            key: const Key('law-missing'), style: const TextStyle(color: AppColors.error, fontSize: AppText.s)),
      const SizedBox(height: AppSpace.m),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final title =
        _kind == RequestKind.lawyerCase ? kindLabel(t, _kind) : t.homeMainLetter;

    return Scaffold(
      backgroundColor: HululDesign.clientCanvas,
      appBar: AppBar(
        backgroundColor: HululDesign.clientCanvas,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: Text(
          title,
          style: const TextStyle(
            color: HululDesign.clientInk,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsetsDirectional.fromSTEB(18, 10, 18, 28),
          children: [
            const LocalNote(),
            HululPanel(
              color: HululDesign.clientPrimaryDeep,
              borderColor: HululDesign.clientPrimaryDeep,
              padding: const EdgeInsets.all(17),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    _kind == RequestKind.lawyerCase
                        ? Icons.gavel_outlined
                        : Icons.assignment_outlined,
                    color: const Color(0xFFD7E6DC),
                    size: 24,
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          t.reqStoryHow,
                          style: const TextStyle(
                            color: Color(0xFFE1EBE4),
                            fontSize: 12,
                            height: 1.45,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),

            if (_kind == RequestKind.lawyerCase)
              _lawSection(t, const TextStyle(
                color: HululDesign.clientInk,
                fontWeight: FontWeight.w800,
                fontSize: 14,
              )),

            if (_kind != RequestKind.lawyerCase) ...[
              HululSectionHeading(
                title: t.reqAgency,
                color: HululDesign.clientInk,
              ),
              HululPanel(
                key: _agencyKey,
                padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 4),
                borderColor: _agencyMissing
                    ? HululDesign.clientWarning
                    : HululDesign.clientLine,
                child: PickField<Agency>(
                  key: const Key('agency-pick'),
                  title: t.reqAgency,
                  value: _agency,
                  items: [
                    for (final agency in Agency.values)
                      PickItem(
                        agency,
                        agencyPickLabel(t, agency),
                        icon: agencyIcon(agency),
                      ),
                  ],
                  onChanged: (agency) => setState(() {
                    _agency = agency;
                    _agencyMissing = false;
                  }),
                ),
              ),
              if (_agencyMissing)
                Padding(
                  padding: const EdgeInsets.only(top: 5),
                  child: Text(
                    t.reqAgencyNeeded,
                    key: const Key('agency-missing'),
                    style: const TextStyle(
                      color: HululDesign.clientWarning,
                      fontSize: 11,
                    ),
                  ),
                ),
              const SizedBox(height: 20),
            ],

            HululSectionHeading(
              title: t.reqDetails,
              color: HululDesign.clientInk,
            ),
            Text(
              t.reqStoryHow,
              style: const TextStyle(
                fontSize: 12,
                color: HululDesign.clientMuted,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 9),
            HululPanel(
              key: _storyKey,
              padding: const EdgeInsets.all(10),
              borderColor: _storyMissing
                  ? HululDesign.clientWarning
                  : HululDesign.clientLine,
              child: TextFormField(
                key: const Key('req-details'),
                controller: _details,
                minLines: 4,
                maxLines: 8,
                maxLength: _kind == RequestKind.lawyerCase ? 1600 : 2000,
                onChanged: (_) {
                  if (_storyMissing) setState(() => _storyMissing = false);
                },
                decoration: InputDecoration(
                  hintText: t.reqDetailsHint,
                  hintStyle: const TextStyle(
                    color: HululDesign.clientMuted,
                    fontSize: 13,
                  ),
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  counterStyle: const TextStyle(
                    color: HululDesign.clientMuted,
                    fontSize: 10,
                  ),
                  suffixIcon: _voice == null
                      ? Padding(
                          padding: const EdgeInsetsDirectional.only(end: 4),
                          child: VoiceRecordButton(
                            key: const Key('req-voice'),
                            compact: true,
                            onDone: (voice) => setState(() {
                              _voice = voice;
                              _storyMissing = false;
                            }),
                          ),
                        )
                      : null,
                ),
              ),
            ),
            if (_voice != null) ...[
              const SizedBox(height: 7),
              RecordedVoiceChip(
                voice: _voice!,
                onRemove: () => setState(() => _voice = null),
              ),
            ],
            if (_storyMissing)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  t.reqStoryNeeded,
                  key: const Key('story-missing'),
                  style: const TextStyle(
                    color: HululDesign.clientWarning,
                    fontSize: 11,
                  ),
                ),
              ),

            const SizedBox(height: 21),
            HululSectionHeading(
              title: t.attTitle,
              color: HululDesign.clientInk,
            ),
            HululPanel(
              child: AttachmentsPicker(
                files: _files,
                onChanged: (files) => setState(() => _files = files),
              ),
            ),

            const SizedBox(height: 21),
            HululSectionHeading(
              title: t.reqDeadline,
              color: HululDesign.clientInk,
            ),
            _deadlineSection(t),

            const SizedBox(height: 12),
            HululPanel(
              color: _urgent
                  ? HululDesign.clientWarningBg
                  : HululDesign.clientSurface,
              borderColor: _urgent
                  ? HululDesign.clientWarningBg
                  : HululDesign.clientLine,
              padding: const EdgeInsetsDirectional.fromSTEB(12, 3, 12, 3),
              child: SwitchListTile(
                value: _urgent,
                activeThumbColor: HululDesign.clientWarning,
                onChanged: (value) => setState(() => _urgent = value),
                title: Text(
                  t.reqUrgent,
                  style: const TextStyle(
                    color: HululDesign.clientInk,
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                  ),
                ),
                subtitle: Text(
                  t.reqUrgentSub,
                  style: const TextStyle(
                    color: HululDesign.clientMuted,
                    fontSize: 11,
                    height: 1.35,
                  ),
                ),
              ),
            ),

            const SizedBox(height: 22),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                key: const Key('req-send'),
                style: FilledButton.styleFrom(
                  backgroundColor: HululDesign.clientPrimary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(13),
                  ),
                ),
                onPressed: _sending ? null : _send,
                child: Text(
                  t.send,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _KindOption extends StatelessWidget {
  const _KindOption({
    super.key,
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
        color: selected ? AppColors.softBlue : AppColors.card,
        borderRadius: BorderRadius.circular(AppRadius.button),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.button),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadius.button),
              border: Border.all(
                color: selected ? AppColors.primary : AppColors.line,
                width: selected ? 1.4 : 1,
              ),
            ),
            child: Row(children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: AppColors.card,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: AppColors.primary, size: 18),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(label,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink,
                    )),
              ),
              if (selected)
                const Icon(Icons.check_circle, color: AppColors.primary, size: 20),
            ]),
          ),
        ),
      );
}

/// Values another screen hands to the new-request form.
class RequestPrefill {
  const RequestPrefill({required this.title, this.details = '', this.kind = RequestKind.application, this.deadline});

  final String title;
  final String details;
  final RequestKind kind;
  final DateTime? deadline;
}
