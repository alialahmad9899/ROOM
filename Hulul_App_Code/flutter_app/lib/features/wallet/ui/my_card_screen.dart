import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart' show DateFormat;
import '../../../core/widgets/missing_fields.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../../core/drafts.dart';
import '../../../core/form_draft.dart';
import '../../../core/theme/app_theme.dart';
import '../../../l10n/app_localizations.dart';
import '../../profile/data/profile.dart';
import '../../profile/data/profile_repository.dart';
import '../../profile/domain/profile_rules.dart';
import '../data/family.dart';
import '../data/my_card_repository.dart';
import '../domain/card_fields.dart';

String cardLabel(AppLocalizations t, CardField f) => switch (f) {
      CardField.address => t.cardAddress,
      CardField.email => t.cardEmail,
      CardField.familyStatus => t.cardFamily,
      CardField.steuerId => t.cardSteuer,
      CardField.finanzamt => t.cardFinanzamt,
      CardField.rvNr => t.cardRv,
      CardField.bankName => t.cardBankName,
      CardField.iban => t.cardIban,
      CardField.bic => t.cardBic,
      CardField.jobcenter => t.cardJobcenter,
      CardField.bgNr => t.cardBg,
      CardField.familienkasse => t.cardFamilienkasse,
      CardField.kgNr => t.cardKg,
      CardField.wohngeldstelle => t.cardWohngeldstelle,
      CardField.wgNr => t.cardWg,
      CardField.abh => t.cardAbhName,
      CardField.abhNr => t.cardAbh,
      CardField.insurer => t.cardInsurer,
      CardField.kvnr => t.cardKvnr,
      CardField.plz => t.cardPlz,
      CardField.city => t.cardCity,
      CardField.nationality => t.cardNationality,
      CardField.birthPlace => t.cardBirthPlace,
      CardField.employer => t.cardEmployer,
      CardField.netIncome => t.cardNetIncome,
      CardField.workSince => t.cardWorkSince,
      CardField.landlord => t.cardLandlord,
      CardField.rentWarm => t.cardRent,
      CardField.flatSize => t.cardFlatSize,
    };

/// Example shown in the empty field, so people know what goes in.
String? cardHint(CardField f) => switch (f) {
      CardField.bankName => 'Sparkasse Leipzig',
      CardField.jobcenter => 'Jobcenter Leipzig',
      CardField.familienkasse => 'Familienkasse Sachsen',
      CardField.wohngeldstelle => 'Stadt Leipzig, Wohngeldstelle',
      CardField.abh => 'Ausländerbehörde Leipzig',
      CardField.finanzamt => 'Finanzamt Leipzig I',
      CardField.iban => 'DE.. .... .... .... .... ..',
      CardField.address => 'Eisenbahnstraße 1',
      CardField.plz => '04315',
      CardField.city => 'Leipzig',
      CardField.employer => 'Muster GmbH',
      CardField.workSince => '01.08.2026',
      CardField.landlord => 'LWB',
      CardField.rentWarm => '500',
      CardField.flatSize => '60',
      _ => null,
    };

String cardGroupLabel(AppLocalizations t, CardGroup g) => switch (g) {
      CardGroup.personal => t.cgPersonal,
      CardGroup.health => t.cgHealth,
      CardGroup.bank => t.cgBank,
      CardGroup.work => t.cgWork,
      CardGroup.housing => t.cgHousing,
      CardGroup.tax => t.cgTax,
      CardGroup.pension => t.cgPension,
      CardGroup.jobcenter => t.cgJobcenter,
      CardGroup.kindergeld => t.cgKindergeld,
      CardGroup.wohngeld => t.cgWohngeld,
      CardGroup.residence => t.cgResidence,
    };

IconData cardGroupIcon(CardGroup g) => switch (g) {
      CardGroup.personal => Icons.person_outline,
      CardGroup.health => Icons.health_and_safety_outlined,
      CardGroup.bank => Icons.account_balance_outlined,
      CardGroup.work => Icons.business_center_outlined,
      CardGroup.housing => Icons.house_outlined,
      CardGroup.tax => Icons.receipt_long_outlined,
      CardGroup.pension => Icons.elderly_outlined,
      CardGroup.jobcenter => Icons.work_outline,
      CardGroup.kindergeld => Icons.child_care,
      CardGroup.wohngeld => Icons.home_outlined,
      CardGroup.residence => Icons.badge_outlined,
    };

/// One line of the card: Arabic name, German name, value.
typedef _Line = ({String ar, String de, String value, bool ltr});

/// Lines of one group. Personal + health come partly from "معلوماتي".
List<_Line> _groupLines(AppLocalizations t, CardGroup g, Profile p, Map<CardField, String> card) => [
      if (g == CardGroup.personal) ...[
        (ar: t.cardName, de: 'Vollständiger Name', value: p.name, ltr: true),
        (
          ar: t.cardBirth,
          de: 'Geburtsdatum',
          value: p.birthDate == null ? '' : DateFormat('dd.MM.yyyy').format(p.birthDate!),
          ltr: true
        ),
        (ar: t.cardPhone, de: 'Telefon', value: p.phone, ltr: true),
      ],
      if (g == CardGroup.health) ...[
        (ar: t.cardInsurer, de: 'Krankenkasse', value: p.insurer, ltr: true),
        (ar: t.cardKvnr, de: 'Krankenversichertennummer', value: p.insuranceNo, ltr: true),
      ],
      for (final f in cardGroups[g]!)
        (ar: cardLabel(t, f), de: cardGerman[f]!, value: card[f] ?? '', ltr: cardLtr(f)),
    ];

/// Institution names missing next to a filled number, health included.
List<String> _missing(AppLocalizations t, CardGroup g, Profile p, Map<CardField, String> card) => [
      if (g == CardGroup.health && p.insuranceNo.trim().isNotEmpty && p.insurer.trim().isEmpty)
        t.cardInsurer,
      for (final f in missingInstitutions(card))
        if (cardGroups[g]!.contains(f)) cardLabel(t, f),
    ];

Future<void> _sharePdf(List<(CardGroup, List<_Line>)> groups) async {
  final font = pw.Font.ttf(await rootBundle.load('assets/fonts/IBMPlexSansArabic-Regular.ttf'));
  final bold = pw.Font.ttf(await rootBundle.load('assets/fonts/IBMPlexSansArabic-Bold.ttf'));
  final doc = pw.Document(theme: pw.ThemeData.withFont(base: font, bold: bold));
  pw.Widget cell(String s, {bool b = false}) => pw.Padding(
      padding: const pw.EdgeInsets.all(7),
      child: pw.Text(s, style: b ? pw.TextStyle(fontWeight: pw.FontWeight.bold) : null));
  doc.addPage(pw.MultiPage(
    pageFormat: PdfPageFormat.a4,
    margin: const pw.EdgeInsets.all(40),
    build: (_) => [
      pw.Text('Persönliche Angaben', style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold)),
      pw.SizedBox(height: 4),
      pw.Text('Erstellt mit der App Hulul Deutschland, ${DateFormat('dd.MM.yyyy').format(DateTime.now())}',
          style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700)),
      for (final (g, lines) in groups) ...[
        pw.SizedBox(height: 14),
        pw.Text(cardGroupGerman[g]!, style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold)),
        pw.SizedBox(height: 4),
        pw.Table(
          border: pw.TableBorder.all(color: PdfColors.grey400, width: .5),
          columnWidths: {0: const pw.FlexColumnWidth(2), 1: const pw.FlexColumnWidth(3)},
          children: [
            for (final l in lines) pw.TableRow(children: [cell(l.de, b: true), cell(l.value)]),
          ],
        ),
      ],
    ],
  ));
  await Printing.sharePdf(bytes: await doc.save(), filename: 'persoenliche-angaben.pdf');
}

String _groupText(CardGroup g, List<_Line> lines) =>
    '${cardGroupGerman[g]}\n${cardAsGermanText([for (final l in lines) (l.de, l.value)])}';

/// A family member seen as a profile: name + birth day from the member,
/// health from the member's own card (mine comes from "معلوماتي").
Profile memberProfile(FamilyMember m, Map<CardField, String> card) => Profile(
      name: m.name,
      birthDate: m.birthDate,
      insurer: card[CardField.insurer] ?? '',
      insuranceNo: card[CardField.kvnr] ?? '',
    );

/// All filled numbers of one person as German "name: value" blocks (for
/// "ابعت للمكتب"); '' when nothing is filled.
String cardShareText(AppLocalizations t, Profile p, Map<CardField, String> card) => [
      for (final g in CardGroup.values)
        if (_groupLines(t, g, p, card).where((l) => l.value.trim().isNotEmpty).toList()
            case final lines when lines.isNotEmpty)
          _groupText(g, lines),
    ].join('\n\n');

/// "أرقامي المهمة": numbers in groups, each next to its office or company
/// (owner 2026-11-24), Arabic and German names; tap = copy.
class MyCardScreen extends ConsumerStatefulWidget {
  const MyCardScreen({super.key, this.embedded = false, this.memberId = ''});

  /// Inside the wallet tab "أرقامي المهمة": no own top bar.
  final bool embedded;

  /// Whose numbers: '' = me, else a family member (owner 2026-11-24).
  final String memberId;

  @override
  ConsumerState<MyCardScreen> createState() => _MyCardScreenState();
}

class _MyCardScreenState extends ConsumerState<MyCardScreen> {
  bool _edit = false;
  final _form = GlobalKey<FormState>();
  final _ctl = {for (final f in CardField.values) f: TextEditingController()};
  final _insurer = TextEditingController();
  final _insNo = TextEditingController();

  /// Round 19: while editing, what was typed survives leaving the app.
  FormDraft? _draft;

  @override
  void dispose() {
    _draft?.dispose();
    for (final c in [..._ctl.values, _insurer, _insNo]) {
      c.dispose();
    }
    super.dispose();
  }

  void _startEdit(Map<CardField, String> card, Profile p) {
    for (final f in CardField.values) {
      _ctl[f]!.text = card[f] ?? '';
    }
    _insurer.text = p.insurer;
    _insNo.text = p.insuranceNo;
    _draft?.dispose();
    _draft = FormDraft(
      store: ref.read(draftStoreProvider),
      name: 'card_${widget.memberId}',
      fields: {for (final f in CardField.values) f.name: _ctl[f]!, 'insurer': _insurer, 'insNo': _insNo},
    )..start(onRestored: () => showDraftRestored(context, _draft!));
    setState(() => _edit = true);
  }

  Future<void> _save(Profile p) async {
    final t = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    if (!_form.currentState!.validate()) {
      // Round 18: straight to the first red field.
      scrollToFirstInvalid(_form);
      return;
    }
    final member = widget.memberId.isNotEmpty;
    await ref.read(cardOfProvider(widget.memberId).notifier).save({
      for (final f in CardField.values) f: _ctl[f]!.text,
      // A member's health sits in the member's own card.
      if (member) CardField.insurer: _insurer.text,
      if (member) CardField.kvnr: _insNo.text,
    });
    await _draft?.done();
    // My health lives in "معلوماتي" (bookings use it too).
    if (!member && (_insurer.text.trim() != p.insurer || _insNo.text.trim() != p.insuranceNo)) {
      try {
        await ref.read(profileProvider.notifier).save(Profile(
              name: p.name,
              birthDate: p.birthDate,
              phone: p.phone,
              insurer: _insurer.text,
              insuranceNo: _insNo.text,
            ));
      } catch (_) {}
    }
    messenger.showSnackBar(SnackBar(content: Text(t.walletSaved)));
    if (mounted) setState(() => _edit = false);
  }

  void _copy(String text) {
    final t = AppLocalizations.of(context);
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t.copied)));
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final card = ref.watch(cardOfProvider(widget.memberId)).value ?? const <CardField, String>{};
    final member = widget.memberId.isEmpty
        ? null
        : (ref.watch(familyProvider).value ?? const <FamilyMember>[])
            .where((m) => m.id == widget.memberId)
            .firstOrNull;
    final profile = member == null
        ? (ref.watch(profileProvider).value ?? const Profile())
        : memberProfile(member, card);
    final body = _edit ? _editor(t, profile) : _viewer(t, profile, card);
    if (widget.embedded) return body;
    return Scaffold(appBar: AppBar(title: Text(t.cardTitle)), body: body);
  }

  Widget _viewer(AppLocalizations t, Profile p, Map<CardField, String> card) {
    final groups = [
      for (final g in CardGroup.values)
        (g, _groupLines(t, g, p, card).where((l) => l.value.trim().isNotEmpty).toList()),
    ];
    final filled = [for (final x in groups) if (x.$2.isNotEmpty) x];
    final empty = [for (final x in groups) if (x.$2.isEmpty) x.$1];
    return ListView(padding: const EdgeInsets.fromLTRB(16, 16, 16, 32), children: [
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
            const Icon(Icons.info_outline_rounded, color: AppColors.primary, size: 20),
            const SizedBox(width: 9),
            Expanded(
              child: Text(
                t.cardNote,
                style: const TextStyle(color: AppColors.ink, height: 1.5, fontSize: AppText.s),
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 14),
      FilledButton.icon(
        key: const Key('card-edit'),
        style: FilledButton.styleFrom(),
        onPressed: () => _startEdit(card, p),
        icon: const Icon(Icons.edit_outlined),
        label: Text(t.cardFill),
      ),
      const SizedBox(height: 12),
      for (final (g, lines) in filled)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: _GroupCard(
            group: g,
            lines: lines,
            missing: _missing(t, g, p, card),
            onCopy: _copy,
            onFix: () => _startEdit(card, p),
          ),
        ),
      if (empty.isNotEmpty) ...[
        const SizedBox(height: 4),
        Text(t.cardAddMore, style: const TextStyle(fontSize: AppText.s, color: AppColors.muted)),
        const SizedBox(height: 6),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final g in empty)
            ActionChip(
              key: ValueKey('card-add-${g.name}'),
              avatar: Icon(cardGroupIcon(g), size: 18, color: AppColors.primary),
              label: Text(cardGroupLabel(t, g)),
              onPressed: () => _startEdit(card, p),
            ),
        ]),
      ],
      const SizedBox(height: 12),
      if (widget.memberId.isEmpty)
        TextButton.icon(
          onPressed: () => context.push('/profile'),
          icon: const Icon(Icons.badge_outlined),
          label: Text(t.cardFromProfile),
        ),
      if (filled.isNotEmpty) ...[
        const SizedBox(height: 8),
        FilledButton.icon(
          key: const Key('card-copy-all'),
          onPressed: () => _copy([for (final (g, lines) in filled) _groupText(g, lines)].join('\n\n')),
          icon: const Icon(Icons.copy_all),
          label: Text(t.cardCopyAll),
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          key: const Key('card-pdf'),
          onPressed: () => _sharePdf(filled),
          icon: const Icon(Icons.picture_as_pdf_outlined),
          label: Text(t.cardPdf),
        ),
      ],
    ]);
  }

  Widget _editor(AppLocalizations t, Profile p) {
    final label = Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800);
    Widget field(CardField f) {
      // The number this name belongs to (bank name -> IBAN ...).
      CardField? number;
      for (final e in cardInstitutionOf.entries) {
        if (e.value == f) number = e.key;
      }
      return Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: TextFormField(
          key: ValueKey('card-${f.name}'),
          controller: _ctl[f],
          textDirection: cardLtr(f) ? TextDirection.ltr : null,
          keyboardType: f == CardField.email
              ? TextInputType.emailAddress
              : (f == CardField.steuerId ? TextInputType.number : TextInputType.text),
          decoration: InputDecoration(
            labelText: cardLabel(t, f),
            helperText: cardGerman[f],
            hintText: cardHint(f),
            hintTextDirection: TextDirection.ltr,
          ),
          validator: (v) {
            if (!cardValueOk(f, v ?? '')) return t.cardBadFormat;
            // A number needs its office/company next to it (owner 2026-11-24).
            if (number != null && _ctl[number]!.text.trim().isNotEmpty && (v ?? '').trim().isEmpty) {
              return t.cardNeedsName(cardLabel(t, f));
            }
            return null;
          },
        ),
      );
    }

    return Form(
      key: _form,
      child: ListView(padding: const EdgeInsets.all(AppSpace.m), children: [
        for (final g in CardGroup.values) ...[
          Padding(
            padding: const EdgeInsets.only(top: 6, bottom: 10),
            child: Row(children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: AppColors.softBlue,
                  borderRadius: BorderRadius.circular(AppRadius.button),
                  border: Border.all(color: AppColors.line),
                ),
                child: Icon(cardGroupIcon(g), color: AppColors.primary, size: 20),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(cardGroupLabel(t, g), style: label),
                    Text(
                      cardGroupGerman[g]!,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: AppText.xs, color: AppColors.muted),
                    ),
                  ],
                ),
              ),
            ]),
          ),
          if (g == CardGroup.personal && widget.memberId.isEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Text(t.cardFromProfile,
                  style: const TextStyle(fontSize: AppText.s, color: AppColors.muted)),
            ),
          if (g == CardGroup.health) ...[
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: TextFormField(
                key: const Key('card-insurer'),
                controller: _insurer,
                decoration: InputDecoration(
                    labelText: t.cardInsurer, helperText: 'Krankenkasse', hintText: 'AOK PLUS'),
                validator: (v) => _insNo.text.trim().isNotEmpty && (v ?? '').trim().isEmpty
                    ? t.cardNeedsName(t.cardInsurer)
                    : null,
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: TextFormField(
                key: const Key('card-kvnr'),
                controller: _insNo,
                textDirection: TextDirection.ltr,
                decoration: InputDecoration(
                    labelText: t.cardKvnr,
                    helperText: 'Krankenversichertennummer',
                    hintText: 'A123456789'),
                validator: (v) => kvnrOk(v ?? '') ? null : t.cardBadFormat,
              ),
            ),
          ],
          for (final f in cardGroups[g]!) field(f),
          const Divider(height: 18),
        ],
        const SizedBox(height: 8),
        FilledButton(key: const Key('card-save'), onPressed: () => _save(p), child: Text(t.save)),
        TextButton(onPressed: () => setState(() => _edit = false), child: Text(t.cancel)),
      ]),
    );
  }
}

/// One group: heading, each number with its name, copy one or the group.
class _GroupCard extends StatelessWidget {
  const _GroupCard({
    required this.group,
    required this.lines,
    required this.missing,
    required this.onCopy,
    required this.onFix,
  });

  final CardGroup group;
  final List<_Line> lines;
  final List<String> missing;
  final ValueChanged<String> onCopy;
  final VoidCallback onFix;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return AppCard(
      key: ValueKey('card-group-${group.name}'),
      padding: const EdgeInsetsDirectional.fromSTEB(14, 10, 6, 10),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.softBlue,
              borderRadius: BorderRadius.circular(AppRadius.button),
              border: Border.all(color: AppColors.line),
            ),
            child: Icon(cardGroupIcon(group), color: AppColors.primary, size: 20),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              cardGroupLabel(t, group),
              style: const TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: AppText.m,
                color: AppColors.ink,
              ),
            ),
          ),
          IconButton(
            tooltip: t.cardCopyGroup,
            icon: const Icon(Icons.copy_all, size: 20, color: AppColors.muted),
            onPressed: () => onCopy(_groupText(group, lines)),
          ),
        ]),
        for (final l in lines)
          InkWell(
            onTap: () => onCopy(l.value),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Flexible(
                        child: Text(l.ar,
                            style: const TextStyle(fontSize: AppText.s, fontWeight: FontWeight.w700)),
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(l.de,
                            textDirection: TextDirection.ltr,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: AppText.xs, color: AppColors.muted)),
                      ),
                    ]),
                    Text(l.value,
                        textDirection: l.ltr ? TextDirection.ltr : null,
                        style: const TextStyle(
                            fontSize: AppText.l,
                            fontWeight: FontWeight.w600,
                            fontFeatures: [FontFeature.tabularFigures()])),
                  ]),
                ),
                const Padding(
                  padding: EdgeInsets.all(8),
                  child: Icon(Icons.copy, size: 18, color: AppColors.muted),
                ),
              ]),
            ),
          ),
        if (missing.isNotEmpty)
          InkWell(
            key: ValueKey('card-missing-${group.name}'),
            onTap: onFix,
            child: Container(
              margin: const EdgeInsetsDirectional.only(top: 4, end: 8),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.warningSoft,
                borderRadius: BorderRadius.circular(AppRadius.button),
                border: Border.all(color: AppColors.warning.withValues(alpha: .18)),
              ),
              child: Row(children: [
                const Icon(Icons.info_outline, size: 18, color: AppColors.warning),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(t.cardMissingName(missing.join('، ')),
                      style: const TextStyle(fontSize: AppText.s, color: AppColors.warning, height: 1.4)),
                ),
              ]),
            ),
          ),
      ]),
    );
  }
}
