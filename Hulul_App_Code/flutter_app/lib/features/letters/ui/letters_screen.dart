import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pdf/pdf.dart' show PdfColor;
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/format.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/choice_pill.dart';
import '../../../core/widgets/clock24.dart';
import '../../../l10n/app_localizations.dart';
import '../../profile/data/profile_repository.dart';
import '../domain/letter_templates.dart';

String letterTitle(AppLocalizations t, LetterId id) => switch (id) {
      LetterId.schoolSick => t.ltSchoolSick,
      LetterId.schoolExcuse => t.ltSchoolExcuse,
      LetterId.workSick => t.ltWorkSick,
      LetterId.cancelAppointment => t.ltCancel,
      LetterId.moveAppointment => t.ltMove,
      LetterId.requestAppointment => t.ltRequest,
      LetterId.sendDocuments => t.ltDocs,
      LetterId.statusInquiry => t.ltStatus,
      LetterId.repair => t.ltRepair,
      LetterId.cancelContract => t.ltKuendigung,
      LetterId.withdrawContract => t.ltWiderruf,
      LetterId.addressChange => t.ltAddress,
      LetterId.extendDeadline => t.ltDeadline,
      LetterId.requestCertificate => t.ltCertificate,
    };

/// What the German text says, in Arabic (so nobody sends what he can't read).
String letterMeaning(AppLocalizations t, LetterId id) => switch (id) {
      LetterId.schoolSick => t.lmSchoolSick,
      LetterId.schoolExcuse => t.lmSchoolExcuse,
      LetterId.workSick => t.lmWorkSick,
      LetterId.cancelAppointment => t.lmCancel,
      LetterId.moveAppointment => t.lmMove,
      LetterId.requestAppointment => t.lmRequest,
      LetterId.sendDocuments => t.lmDocs,
      LetterId.statusInquiry => t.lmStatus,
      LetterId.repair => t.lmRepair,
      LetterId.cancelContract => t.lmKuendigung,
      LetterId.withdrawContract => t.lmWiderruf,
      LetterId.addressChange => t.lmAddress,
      LetterId.extendDeadline => t.lmDeadline,
      LetterId.requestCertificate => t.lmCertificate,
    };

String groupTitle(AppLocalizations t, LetterGroup g) => switch (g) {
      LetterGroup.contracts => t.lgContracts,
      LetterGroup.school => t.lgSchool,
      LetterGroup.work => t.lgWork,
      LetterGroup.appointments => t.lgAppointments,
      LetterGroup.offices => t.lgOffices,
      LetterGroup.home => t.lgHome,
    };

IconData groupIcon(LetterGroup g) => switch (g) {
      LetterGroup.contracts => Icons.description_outlined,
      LetterGroup.school => Icons.school_outlined,
      LetterGroup.work => Icons.work_outline,
      LetterGroup.appointments => Icons.event_outlined,
      LetterGroup.offices => Icons.account_balance_outlined,
      LetterGroup.home => Icons.home_repair_service_outlined,
    };

String fieldLabel(AppLocalizations t, String key) => switch (key) {
      'place' => t.lfPlace,
      'anrede' => t.lfAnrede,
      'lastName' => t.lfLastName,
      'child' => t.lfChild,
      'className' => t.lfClass,
      'from' => t.lfFrom,
      'to' => t.lfTo,
      'reason' => t.lfReason,
      'eau' => t.lfEau,
      'date' => t.lfDate,
      'time' => t.lfTime,
      'number' => t.lfNumber,
      'newOne' => t.lfNewOne,
      'free' => t.lfFree,
      'topic' => t.lfTopic,
      'docs' => t.lfDocs,
      'what' => t.lfWhat,
      'address' => t.lfAddress,
      'problem' => t.lfProblem,
      'contract' => t.lfContract,
      'contractWhat' => t.lfContractWhat,
      'myAddress' => t.lfMyAddress,
      'when' => t.lfWhen,
      'endDate' => t.lfEndDate,
      'keepNumber' => t.lfKeepNumber,
      'meter' => t.lfMeter,
      'iban' => t.lfIban,
      'sepa' => t.lfSepa,
      'newAddress' => t.lfNewAddress,
      'oldAddress' => t.lfOldAddress,
      'deadline' => t.lfDeadline,
      'until' => t.lfUntil,
      'why' => t.lfWhy,
      'certWhat' => t.lfCertWhat,
      'purpose' => t.lfPurpose,
      _ => key,
    };

String optionLabel(AppLocalizations t, String o) => switch (o) {
      'school' => t.loSchool,
      'kita' => t.loKita,
      'none' => t.loNone,
      'frau' => t.loFrau,
      'herr' => t.loHerr,
      'sick' => t.loSick,
      'doctor' => t.loDoctor,
      'family' => t.loFamily,
      'phone' => t.loPhone,
      'internet' => t.loInternet,
      'energy' => t.loEnergy,
      'gym' => t.loGym,
      'insurance' => t.loInsurance,
      'subscription' => t.loSubscription,
      'flat' => t.loFlat,
      'job' => t.loJob,
      'bank' => t.loBank,
      'club' => t.loClub,
      'otherContract' => t.loOtherContract,
      'whenNext' => t.loWhenNext,
      'whenDate' => t.loWhenDate,
      _ => o,
    };

/// "رسائل جاهزة بالألماني": the list.
class LettersScreen extends StatelessWidget {
  const LettersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(t.lettersTitle)),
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
              const Icon(Icons.edit_note_outlined, color: AppColors.primary, size: 21),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  t.lettersIntro,
                  style: const TextStyle(
                    color: AppColors.ink,
                    height: 1.5,
                    fontSize: AppText.s,
                  ),
                ),
              ),
            ],
          ),
        ),
        for (final g in LetterGroup.values) ...[
          const SizedBox(height: 16),
          Row(
            children: [
              Container(
                width: 4,
                height: 20,
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(width: 9),
              Icon(groupIcon(g), color: AppColors.primary, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  groupTitle(t, g),
                  style: const TextStyle(
                    fontSize: AppText.m,
                    fontWeight: FontWeight.w800,
                    color: AppColors.ink,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          for (final tpl in letterTemplates)
            if (tpl.group == g)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: AppCard(
                  padding: EdgeInsets.zero,
                  child: ListTile(
                    key: ValueKey('letter-${tpl.id.name}'),
                    title: Text(letterTitle(t, tpl.id),
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    trailing: Icon(
                      Directionality.of(context) == TextDirection.rtl ? Icons.chevron_left : Icons.chevron_right,
                    ),
                    onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                        builder: (_) => LetterFormScreen(template: tpl))),
                  ),
                ),
              ),
        ],
        const SizedBox(height: 12),
        Text(t.lettersNote, style: const TextStyle(fontSize: AppText.xs, color: AppColors.muted, height: 1.5)),
      ]),
    );
  }
}

class LetterFormScreen extends ConsumerStatefulWidget {
  const LetterFormScreen({super.key, required this.template});

  final LetterTemplate template;

  @override
  ConsumerState<LetterFormScreen> createState() => _LetterFormScreenState();
}

class _LetterFormScreenState extends ConsumerState<LetterFormScreen> {
  /// A4 page with today's date top right, subject in bold, the letter, and
  /// room to sign (paper notices need a hand signature).
  Future<void> _sharePdf(String subject, String body) async {
    final doc = pw.Document();
    final today = deDate(DateTime.now().toIso8601String().substring(0, 10));
    doc.addPage(pw.Page(
      margin: const pw.EdgeInsets.fromLTRB(64, 72, 64, 64),
      build: (_) => pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
        pw.Align(alignment: pw.Alignment.centerRight, child: pw.Text(today)),
        pw.SizedBox(height: 28),
        pw.Text(subject, style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 12.5)),
        pw.SizedBox(height: 18),
        pw.Text(body, style: const pw.TextStyle(fontSize: 11.5, lineSpacing: 3)),
        pw.SizedBox(height: 40),
        pw.Container(width: 180, height: 0.7, color: const PdfColor(0.4, 0.4, 0.4)),
        pw.SizedBox(height: 4),
        pw.Text('Unterschrift', style: const pw.TextStyle(fontSize: 9)),
      ]),
    ));
    final safe = subject.replaceAll(RegExp(r'[^A-Za-z0-9äöüÄÖÜß ]'), '').trim().replaceAll(' ', '_');
    await Printing.sharePdf(bytes: await doc.save(), filename: '${safe.isEmpty ? 'Brief' : safe}.pdf');
  }

  final _v = <String, String>{};
  final _ctrl = <String, TextEditingController>{};
  final _name = TextEditingController();
  bool _nameFilled = false;

  @override
  void initState() {
    super.initState();
    for (final f in widget.template.fields) {
      if (f.type == FieldType.choice) _v[f.key] = f.options.first;
      if (f.type == FieldType.text || f.type == FieldType.longText) {
        _ctrl[f.key] = TextEditingController()
          ..addListener(() => setState(() => _v[f.key] = _ctrl[f.key]!.text));
      }
    }
    _name.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    for (final c in _ctrl.values) {
      c.dispose();
    }
    _name.dispose();
    super.dispose();
  }

  Future<void> _pickDate(String key) async {
    final now = DateTime.now();
    final d = await showDatePicker(
      context: context,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 2),
      initialDate: DateTime.tryParse(_v[key] ?? '') ?? now,
    );
    if (d != null) setState(() => _v[key] = d.toIso8601String().substring(0, 10));
  }

  Future<void> _pickTime(String key) async {
    final tm = await showTimePicker(
        context: context, initialTime: const TimeOfDay(hour: 9, minute: 0), builder: clock24);
    if (tm != null) {
      setState(() => _v[key] =
          '${tm.hour.toString().padLeft(2, '0')}:${tm.minute.toString().padLeft(2, '0')}');
    }
  }

  Widget _field(AppLocalizations t, LetterField f) {
    final label = '${fieldLabel(t, f.key)}${f.required ? '' : ' (${t.optional})'}';
    switch (f.type) {
      case FieldType.text:
      case FieldType.longText:
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: TextField(
            key: ValueKey('lf-${f.key}'),
            controller: _ctrl[f.key],
            minLines: f.type == FieldType.longText ? 3 : 1,
            maxLines: f.type == FieldType.longText ? 6 : 1,
            decoration: InputDecoration(
              labelText: label,
              hintText: switch (f.key) {
                'docs' => t.lfDocsHint,
                'certWhat' => t.lfCertHint,
                'myAddress' || 'newAddress' => t.lfAddressHint,
                _ => null,
              },
            ),
          ),
        );
      case FieldType.date:
      case FieldType.time:
        final v = _v[f.key] ?? '';
        final shown = v.isEmpty
            ? (f.type == FieldType.date ? t.pickDate : t.lfPickTime)
            : (f.type == FieldType.date
                ? fmtDate(context, weekdayDate, DateTime.parse(v))
                : westernDigits(v));
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label, style: const TextStyle(fontSize: AppText.s, color: AppColors.muted)),
            const SizedBox(height: 4),
            OutlinedButton.icon(
              key: ValueKey('lf-${f.key}'),
              onPressed: () => f.type == FieldType.date ? _pickDate(f.key) : _pickTime(f.key),
              icon: Icon(f.type == FieldType.date ? Icons.calendar_month : Icons.schedule),
              label: Text(shown),
            ),
          ]),
        );
      case FieldType.choice:
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label, style: const TextStyle(fontSize: AppText.s, color: AppColors.muted)),
            const SizedBox(height: 6),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final o in f.options)
                ChoicePill(
                  label: optionLabel(t, o),
                  selected: _v[f.key] == o,
                  onTap: () => setState(() => _v[f.key] = o),
                ),
            ]),
          ]),
        );
      case FieldType.toggle:
        return SwitchListTile(
          key: ValueKey('lf-${f.key}'),
          contentPadding: EdgeInsets.zero,
          value: _v[f.key] == 'true',
          onChanged: (b) => setState(() => _v[f.key] = '$b'),
          title: Text(fieldLabel(t, f.key), style: const TextStyle(fontSize: AppText.m)),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final tpl = widget.template;
    final profile = ref.watch(profileProvider).value;
    if (!_nameFilled && profile != null) {
      _nameFilled = true;
      _name.text = profile.name;
    }
    final missing = missingFields(tpl, _v);
    final ready = missing.isEmpty && _name.text.trim().isNotEmpty;
    final letter = buildLetter(tpl.id, _v, name: _name.text.trim(), phone: profile?.phone ?? '');
    final hasSalute = tpl.fields.any((f) => f.key == 'anrede');
    Widget sectionTitle(String value) => Padding(
          padding: const EdgeInsets.only(top: 2, bottom: 1),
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
              Expanded(
                child: Text(
                  value,
                  style: const TextStyle(
                    fontSize: AppText.m,
                    fontWeight: FontWeight.w800,
                    color: AppColors.ink,
                  ),
                ),
              ),
            ],
          ),
        );

    return Scaffold(
      appBar: AppBar(title: Text(letterTitle(t, tpl.id))),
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
              const Icon(Icons.info_outline, color: AppColors.primary, size: 20),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  letterMeaning(t, tpl.id),
                  style: const TextStyle(height: 1.5, color: AppColors.ink, fontSize: AppText.s),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        TextField(
          key: const Key('lf-name'),
          controller: _name,
          decoration: InputDecoration(labelText: t.lfYourName),
        ),
        const SizedBox(height: 10),
        for (final f in tpl.fields)
          if (!(f.key == 'lastName' && (_v['anrede'] ?? 'none') == 'none') && f.visible(_v))
            _field(t, f),
        if (hasSalute)
          Text(t.lfAnredeHint, style: const TextStyle(fontSize: AppText.xs, color: AppColors.muted)),
        if (tpl.id == LetterId.cancelContract && paperOnlyContracts.contains(_v['contract'])) ...[
          const SizedBox(height: 10),
          Container(
            key: const Key('letter-paper-only'),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.errorSoft,
              borderRadius: BorderRadius.circular(AppRadius.button),
            ),
            child: Text(_v['contract'] == 'job' ? t.lwPaperJob : t.lwPaperFlat,
                style: const TextStyle(color: AppColors.error, fontWeight: FontWeight.w600, height: 1.5)),
          ),
        ],
        const SizedBox(height: 16),
        sectionTitle(t.lettersPreview),
        const SizedBox(height: 8),
        Container(
          key: const Key('letter-preview'),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(AppRadius.card),
            border: Border.all(color: ready ? AppColors.primary : AppColors.line),
          ),
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: SelectableText('${t.lettersSubject}: ${letter.subject}\n\n${letter.body}',
                style: const TextStyle(height: 1.5, fontSize: AppText.m)),
          ),
        ),
        if (!ready)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(t.lettersFillFirst, style: const TextStyle(color: AppColors.error)),
          ),
        const SizedBox(height: 12),
        Wrap(spacing: 8, runSpacing: 8, children: [
          FilledButton.icon(
            key: const Key('letter-pdf'),
            onPressed: !ready ? null : () => _sharePdf(letter.subject, letter.body),
            icon: const Icon(Icons.print_outlined),
            label: Text(t.lettersPdf),
          ),
          OutlinedButton.icon(
            key: const Key('letter-copy'),
            onPressed: !ready
                ? null
                : () async {
                    await Clipboard.setData(ClipboardData(text: letter.body));
                    if (context.mounted) {
                      ScaffoldMessenger.of(context)
                          .showSnackBar(SnackBar(content: Text(t.chatCopied)));
                    }
                  },
            icon: const Icon(Icons.copy),
            label: Text(t.chatCopy),
          ),
          OutlinedButton.icon(
            onPressed: !ready
                ? null
                : () => launchUrl(Uri(
                      scheme: 'mailto',
                      query: 'subject=${Uri.encodeComponent(letter.subject)}'
                          '&body=${Uri.encodeComponent(letter.body)}',
                    )),
            icon: const Icon(Icons.email_outlined),
            label: Text(t.lettersEmail),
          ),
          OutlinedButton.icon(
            onPressed: !ready
                ? null
                : () => launchUrl(Uri.https('wa.me', '/', {'text': letter.body}),
                    mode: LaunchMode.externalApplication),
            icon: const Icon(Icons.chat),
            label: const Text('WhatsApp'),
          ),
        ]),
        const SizedBox(height: 12),
        Text(t.lettersNote, style: const TextStyle(fontSize: AppText.xs, color: AppColors.muted, height: 1.5)),
        const SizedBox(height: AppSpace.l),
      ]),
    );
  }
}
