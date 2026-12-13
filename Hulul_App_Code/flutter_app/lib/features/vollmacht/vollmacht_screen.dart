import 'dart:typed_data';
import 'dart:ui' as ui;

import '../../core/widgets/missing_fields.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:material_ui/material_ui.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../core/drafts.dart';
import '../../core/form_draft.dart';
import '../../core/design/hulul_design.dart';
import '../../core/server_config.dart';
import '../../l10n/app_localizations.dart';
import '../auth/auth_repository.dart';
import '../chat/ui/send_to_office.dart';
import '../documents/data/attachment.dart';
import '../profile/data/profile.dart';
import '../profile/data/profile_repository.dart';
import '../wallet/data/my_card_repository.dart';
import '../wallet/data/wallet_doc.dart';
import '../wallet/data/wallet_repository.dart';
import 'vollmacht_state.dart';
import '../wallet/domain/card_fields.dart';

/// Examples named in the Vollmacht. Owner 2026-11-24: ONE general power for
/// all administrative matters in all of Germany (clients from other cities,
/// e.g. Ausländerbehörde Berlin or Erfurt), not one paper per office.
const vollmachtExamples = [
  'Jobcenter und Agentur für Arbeit',
  'Familienkasse (Kindergeld, Kinderzuschlag)',
  'Ausländerbehörde und Einbürgerungsbehörde',
  'Bürgeramt und Standesamt',
  'Sozialamt, Wohngeldstelle, Elterngeldstelle und Jugendamt (z. B. Unterhaltsvorschuss, Kita-Gutschein)',
  'Krankenkasse, Pflegekasse und Deutsche Rentenversicherung',
  'Finanzamt',
  'Schulen und Kitas',
  'Vermieter, Versicherungen, Energie- und Telefonanbieter',
];

/// The Vollmacht text (German, as offices need it), built on the owner's own
/// paper (prototype/vollmacht.js, 22.11.2026) + all of Germany (2026-11-24).
/// Lines: "# " = title, "## " = section heading, "• " = bullet, "> " = a
/// line of a person block. DRAFT: lawyer check before launch.
List<String> vollmachtParagraphs({
  required String name,
  required DateTime? birth,
  required String address,
  String plz = '',
  String city = '',
  DateTime? date,
}) {
  String f(String v) => v.trim().isEmpty ? '________________' : v.trim();
  final b = birth == null ? '' : DateFormat('dd.MM.yyyy').format(birth);
  final d = DateFormat('dd.MM.yyyy').format(date ?? DateTime.now());
  final where = [plz.trim(), city.trim()].where((s) => s.isNotEmpty).join(' ');
  return [
    '# Vollmacht',
    'zur Kontaktaufnahme und Informationsbeschaffung gegenüber Behörden, Ämtern und Institutionen in Deutschland',
    '## Vollmachtgeber/in',
    '> Name: ${f(name)}',
    '> Geburtsdatum: ${f(b)}',
    '> Straße und Hausnummer: ${f(address)}',
    '> PLZ und Ort: ${f(where)}',
    '## Bevollmächtigter',
    '> Hulul – Inhaber Malek Alabdulah (Sozialarbeiter)',
    '> Eisenbahnstraße 106, 04315 Leipzig',
    '> sowie die von ihm schriftlich benannten Mitarbeitenden von Hulul',
    '## 1. Umfang',
    'Ich, ${f(name)}, geboren am ${f(b)}, bevollmächtige Hulul, in meinem Namen mit '
        'Behörden, Ämtern, Sozialleistungsträgern, Krankenkassen sowie sonstigen öffentlichen und '
        'privaten Stellen in der gesamten Bundesrepublik Deutschland Kontakt aufzunehmen, '
        'um Informationen einzuholen und meine Angelegenheiten organisatorisch zu begleiten, '
        'insbesondere:',
    '• Fragen stellen sowie Auskunft und Daten über mich einholen (z. B. zum Verfahrensstand, '
        'Auskunft über die zu meiner Person gespeicherten Daten, Akteneinsicht),',
    '• Unterlagen für mich senden und empfangen sowie Nachweise nachreichen,',
    '• Termine vereinbaren, verschieben und absagen sowie mich zu Terminen begleiten,',
    '• schriftlich, telefonisch und persönlich mit den zuständigen Stellen kommunizieren.',
    'Das gilt insbesondere gegenüber: ${vollmachtExamples.join('; ')}. Die Vollmacht gilt für '
        'laufende und künftige Angelegenheiten, ohne dass für jede Stelle eine neue Vollmacht '
        'nötig ist. Erklärungen, die meine Unterschrift erfordern, unterschreibe ich selbst, es '
        'sei denn, ich stimme im Einzelfall ausdrücklich zu.',
    '## 2. Nicht umfasst',
    'Hulul vertritt mich nicht rechtlich und spricht nur in meinem Namen, um Informationen zu '
        'erhalten. Die Vollmacht umfasst keine Rechtsberatung und keine Vertretung vor Gericht. '
        'Hulul legt in meinem Namen keinen Widerspruch ein und erhebt keine Klage; Klagen und '
        'Gerichtsverfahren sind nicht Teil dieser Vollmacht. Hierfür vermittelt Hulul auf Wunsch '
        'einen Anwalt.',
    '## 3. Bescheide, Fristen und Geld',
    'Bescheide und fristauslösende Schreiben sind weiterhin an mich selbst zu richten; '
        'Hulul darf Kopien erhalten. Entscheidungen ergehen an mich. Ich informiere Hulul '
        'unverzüglich über Schreiben mit Fristen. Geldleistungen sind weiterhin '
        'ausschließlich an mich auszuzahlen.',
    '## 4. Datenschutz und Schweigepflicht',
    'Ich entbinde die jeweils zuständigen Stellen insoweit von ihrer Schweige- bzw. '
        'Geheimhaltungspflicht (einschließlich Sozialgeheimnis, § 35 SGB I) und willige ein, '
        'dass sie Hulul die für die genannten Aufgaben erforderlichen personenbezogenen Daten, '
        'auch besondere Kategorien (z. B. Gesundheitsdaten), übermitteln und dass Hulul diese '
        'Daten dafür verarbeitet. Die Einwilligung kann ich jederzeit widerrufen.',
    '## 5. Kein Erfolg geschuldet',
    'Hulul schuldet keinen bestimmten Erfolg. Entscheidungen von Behörden und Dritten liegen '
        'außerhalb des Einflussbereichs von Hulul.',
    '## 6. Gültigkeit',
    'Die Vollmacht gilt ab $d bis auf Widerruf. Ich kann sie jederzeit widerrufen: schriftlich, '
        'per E-Mail oder in der App. Hulul darf Behörden eine Kopie meines Ausweises oder Passes '
        'vorlegen, wenn dies verlangt wird.',
  ];
}

Future<Uint8List> buildVollmachtPdf({
  required List<String> paragraphs,
  required String place,
  required DateTime date,
  required Uint8List signaturePng,
}) async {
  final font = pw.Font.ttf(await rootBundle.load('assets/fonts/IBMPlexSansArabic-Regular.ttf'));
  final bold = pw.Font.ttf(await rootBundle.load('assets/fonts/IBMPlexSansArabic-Bold.ttf'));
  final doc = pw.Document(theme: pw.ThemeData.withFont(base: font, bold: bold));
  const navy = PdfColor.fromInt(0xFF0F2A4A);
  const gold = PdfColor.fromInt(0xFFC9A227);
  pw.Widget line(int i, String p) {
    if (p.startsWith('# ')) {
      return pw.Center(
          child: pw.Text(p.substring(2),
              style: pw.TextStyle(fontSize: 22, fontWeight: pw.FontWeight.bold, color: navy)));
    }
    if (i == 1) {
      return pw.Padding(
        padding: const pw.EdgeInsets.only(top: 2, bottom: 6),
        child: pw.Center(
            child: pw.Text(p,
                style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700))),
      );
    }
    if (p.startsWith('## ')) {
      return pw.Container(
        margin: const pw.EdgeInsets.only(top: 10, bottom: 4),
        padding: const pw.EdgeInsets.only(bottom: 2),
        decoration: const pw.BoxDecoration(
            border: pw.Border(bottom: pw.BorderSide(color: gold, width: 1))),
        child: pw.Text(p.substring(3),
            style: pw.TextStyle(fontSize: 11.5, fontWeight: pw.FontWeight.bold, color: navy)),
      );
    }
    if (p.startsWith('> ')) {
      return pw.Padding(
          padding: const pw.EdgeInsets.only(left: 8, bottom: 1),
          child: pw.Text(p.substring(2), style: const pw.TextStyle(fontSize: 10.5)));
    }
    final bullet = p.startsWith('•');
    return pw.Padding(
      padding: pw.EdgeInsets.only(bottom: 3, left: bullet ? 12 : 0),
      child: pw.Text(p,
          textAlign: bullet ? pw.TextAlign.left : pw.TextAlign.justify,
          style: const pw.TextStyle(fontSize: 10.2, lineSpacing: 2)),
    );
  }

  doc.addPage(pw.MultiPage(
    pageFormat: PdfPageFormat.a4,
    margin: const pw.EdgeInsets.fromLTRB(52, 44, 52, 40),
    footer: (_) => pw.Text('Erstellt mit der App Hulul Deutschland.',
        style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey600)),
    build: (_) => [
      for (var i = 0; i < paragraphs.length; i++) line(i, paragraphs[i]),
      pw.SizedBox(height: 22),
      pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.end, children: [
        pw.Expanded(child: pw.Text('$place, den ${DateFormat('dd.MM.yyyy').format(date)}')),
        pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
          pw.Image(pw.MemoryImage(signaturePng), height: 60),
          pw.Container(width: 200, height: .7, color: PdfColors.grey700),
          pw.Text('Unterschrift Vollmachtgeber/in',
              style: const pw.TextStyle(fontSize: 8.5, color: PdfColors.grey700)),
        ]),
      ]),
    ],
  ));
  return doc.save();
}

/// "وكالة للمكتب" (owner 2026-11-24): the client fills the Vollmacht, signs
/// with the finger, it goes as PDF to the Hulul office in the chat and (when
/// "أوراقي" is open) into his papers.
class VollmachtScreen extends ConsumerStatefulWidget {
  const VollmachtScreen({super.key, this.requestId});

  /// The request that asked for it (round 14): the signed paper goes there.
  final String? requestId;

  @override
  ConsumerState<VollmachtScreen> createState() => _VollmachtScreenState();
}

class _VollmachtScreenState extends ConsumerState<VollmachtScreen> {
  final _name = TextEditingController();
  final _address = TextEditingController();
  final _plz = TextEditingController();
  final _city = TextEditingController();
  bool _showErrors = false;
  final _place = TextEditingController(text: 'Leipzig');
  final _sign = GlobalKey<_SignaturePadState>();
  DateTime? _birth;
  bool _filled = false;
  bool _sending = false;

  /// While the finger is on the signature box the page must not scroll.
  bool _signing = false;

  // Round 19: leaving the form keeps what was typed (encrypted on the phone).
  late final FormDraft _draft = FormDraft(
    store: ref.read(draftStoreProvider),
    name: 'vollmacht',
    fields: {'name': _name, 'address': _address, 'plz': _plz, 'city': _city, 'place': _place},
    extra: () => {if (_birth != null) 'birth': _birth!.toIso8601String()},
    applyExtra: (x) {
      final b = DateTime.tryParse('${x['birth'] ?? ''}');
      if (b != null && mounted) setState(() => _birth = b);
    },
  );

  @override
  void dispose() {
    _draft.dispose();
    for (final c in [_name, _address, _plz, _city, _place]) {
      c.dispose();
    }
    super.dispose();
  }

  void _prefill(Profile p, Map<CardField, String> card) {
    if (_filled) return;
    _filled = true;
    _name.text = p.name;
    _birth = p.birthDate;
    _address.text = card[CardField.address] ?? '';
    _plz.text = card[CardField.plz] ?? '';
    _city.text = card[CardField.city] ?? '';
    // After the profile values: a draft typed before wins.
    _draft.start(onRestored: () => showDraftRestored(context, _draft));
  }

  Future<void> _send() async {
    final t = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final nav = Navigator.of(context);
    // Owner round 9: name, birth date and the full address are a must.
    if (_missing.isNotEmpty) {
      setState(() => _showErrors = true);
      showMissing(_topKey);
      messenger.showSnackBar(SnackBar(content: Text(t.vmFillFirst)));
      return;
    }
    if (serverConfigured && !ref.read(serverSignedInProvider)) {
      messenger.showSnackBar(SnackBar(content: Text(t.shareNeedsAccount)));
      return;
    }
    final png = await _sign.currentState?.toPng();
    if (png == null) {
      messenger.showSnackBar(SnackBar(content: Text(t.vmSignFirst)));
      return;
    }
    setState(() => _sending = true);
    try {
      final pdf = await buildVollmachtPdf(
        paragraphs: vollmachtParagraphs(
          name: _name.text.trim(),
          birth: _birth,
          address: _address.text,
          plz: _plz.text,
          city: _city.text,
        ),
        place: _place.text.trim(),
        date: DateTime.now(),
        signaturePng: png,
      );
      final file = PickedFile('Vollmacht_${DateFormat('yyyy-MM-dd').format(DateTime.now())}.pdf', pdf);
      if (!mounted) return;
      final sent = await sendToOffice(context, ref,
          text: t.vmChatText, files: [file], requestId: widget.requestId, newTitle: 'Vollmacht', asNewRequest: widget.requestId == null);
      if (!sent) {
        if (mounted) setState(() => _sending = false);
        return;
      }
      // A copy in "أوراقي" when it is open (it stays locked otherwise).
      if (ref.read(walletOpenProvider)) {
        await ref.read(walletProvider.notifier).save(
              type: WalletDocType.vollmacht,
              memberId: '',
              number: '',
              expiry: null,
              note: '',
              keptFiles: const [],
              newFiles: [file],
            );
      }
      await ref.read(vmSignedProvider.notifier).markSigned();
      await _draft.done();
      messenger.showSnackBar(SnackBar(content: Text(t.vmSent)));
      nav.pop();
    } catch (_) {
      if (mounted) setState(() => _sending = false);
      messenger.showSnackBar(SnackBar(content: Text(t.shareFailed)));
    }
  }

  final _topKey = GlobalKey();

  List<String> get _missing => [
        if (_name.text.trim().split(RegExp(r'\s+')).length < 2) 'name',
        if (_birth == null) 'birth',
        if (_address.text.trim().isEmpty) 'address',
        if (!RegExp(r'^\d{5}$').hasMatch(_plz.text.trim())) 'plz',
        if (_city.text.trim().isEmpty) 'city',
      ];

  Future<void> _pickBirth() async {
    final now = DateTime.now();
    final d = await showDatePicker(
      context: context,
      initialDate: _birth ?? DateTime(now.year - 30),
      firstDate: DateTime(now.year - 110),
      lastDate: now,
      // Typed dates fail in Arabic (intl d‏/M‏/y needs hidden RLM marks; walk
      // 2026-11-26): pick year -> month -> day instead.
      initialEntryMode: DatePickerEntryMode.calendarOnly,
      initialDatePickerMode: DatePickerMode.year,
    );
    if (d != null) setState(() => _birth = d);
    _draft.changed();
  }

  Future<void> _preview() async {
    final png = await _sign.currentState?.toPng();
    final pdf = await buildVollmachtPdf(
      paragraphs: vollmachtParagraphs(
        name: _name.text.trim(),
        birth: _birth,
        address: _address.text,
        plz: _plz.text,
        city: _city.text,
      ),
      place: _place.text.trim(),
      date: DateTime.now(),
      signaturePng: png ?? _blankPng,
    );
    await Printing.sharePdf(bytes: pdf, filename: 'Vollmacht.pdf');
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final p = ref.watch(profileProvider).value;
    final card = ref.watch(myCardProvider).value;
    if (p != null && card != null) _prefill(p, card);
    Widget head(String value) => Padding(
          padding: const EdgeInsets.only(top: 20, bottom: 10),
          child: HululSectionHeading(title: value),
        );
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
          errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.all(Radius.circular(13)),
            borderSide: BorderSide(color: Color(0xFFB54745)),
          ),
          focusedErrorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.all(Radius.circular(13)),
            borderSide: BorderSide(color: Color(0xFFB54745), width: 1.5),
          ),
        ),
      ),
      child: Scaffold(
      backgroundColor: HululDesign.clientCanvas,
      appBar: AppBar(
        title: Text(t.vmTitle, style: const TextStyle(fontWeight: FontWeight.w800)),
        backgroundColor: HululDesign.clientCanvas,
        foregroundColor: HululDesign.clientInk,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
      ),
      body: ListView(
          physics: _signing ? const NeverScrollableScrollPhysics() : null,
          padding: const EdgeInsetsDirectional.fromSTEB(18, 12, 18, 30),
          children: [
        HululPanel(
          color: HululDesign.clientRaised,
          borderColor: HululDesign.clientRaised,
          padding: const EdgeInsets.all(15),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: HululDesign.clientSurface,
                  borderRadius: BorderRadius.circular(12),
                ),
                alignment: Alignment.center,
                child: const Icon(Icons.assignment_ind_outlined,
                    color: HululDesign.clientPrimary, size: 22),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Text(
                  t.vmIntro,
                  style: const TextStyle(
                    color: HululDesign.clientInk,
                    height: 1.55,
                    fontSize: 13,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 4),
        Container(key: _topKey),
        head(t.vmName),
        TextField(
          key: const Key('vm-name'),
          controller: _name,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
              errorText: _showErrors && _missing.contains('name') ? t.vmNameErr : null),
        ),
        head(t.vmBirth),
        HululPanel(
          padding: const EdgeInsets.all(8),
          color: HululDesign.clientSurface,
          borderColor: _showErrors && _birth == null
              ? const Color(0xFFB54745)
              : HululDesign.clientLine,
          child: SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              key: const Key('vm-birth'),
              style: OutlinedButton.styleFrom(
                alignment: AlignmentDirectional.centerStart,
                side: BorderSide.none,
                backgroundColor: HululDesign.clientSurface,
              ),
              onPressed: _pickBirth,
              icon: const Icon(Icons.cake_outlined),
              label: Text(_birth == null ? t.pickDate : DateFormat('dd.MM.yyyy').format(_birth!)),
            ),
          ),
        ),
        if (_showErrors && _birth == null)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(t.required, style: const TextStyle(color: const Color(0xFFB54745), fontSize: 12)),
          ),
        head(t.vmAddress),
        TextField(
          key: const Key('vm-address'),
          controller: _address,
          onChanged: (_) => setState(() {}),
          textDirection: TextDirection.ltr,
          decoration: InputDecoration(
              labelText: t.cardAddress,
              hintText: 'Eisenbahnstraße 1',
              errorText: _showErrors && _missing.contains('address') ? t.required : null),
        ),
        const SizedBox(height: 10),
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
            flex: 2,
            child: TextField(
              key: const Key('vm-plz'),
              controller: _plz,
              onChanged: (_) => setState(() {}),
              keyboardType: TextInputType.number,
              maxLength: 5,
              textDirection: TextDirection.ltr,
              decoration: InputDecoration(
                  labelText: t.cardPlz,
                  hintText: '04315',
                  counterText: '',
                  errorText: _showErrors && _missing.contains('plz') ? t.arrPlzBad : null),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            flex: 3,
            child: TextField(
              key: const Key('vm-city'),
              controller: _city,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                  labelText: t.cardCity,
                  hintText: 'Leipzig',
                  errorText: _showErrors && _missing.contains('city') ? t.required : null),
            ),
          ),
        ]),
        head(t.vmScope),
        HululPanel(
          key: const Key('vm-scope-all'),
          padding: const EdgeInsets.all(15),
          color: HululDesign.clientRaised,
          borderColor: HululDesign.clientRaised,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.public_outlined, color: HululDesign.clientPrimary, size: 21),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    t.vmScopeAll,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      height: 1.4,
                      color: HululDesign.clientPrimaryDeep,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              t.vmScopeAllText,
              style: const TextStyle(
                height: 1.6,
                fontSize: 12,
                color: HululDesign.clientInk,
              ),
            ),
          ]),
        ),
        head(t.vmPlace),
        TextField(key: const Key('vm-place'), controller: _place),
        head(t.vmSign),
        _SignaturePad(key: _sign, onSigning: (v) => setState(() => _signing = v)),
        Align(
          alignment: AlignmentDirectional.centerEnd,
          child: TextButton.icon(
            onPressed: () => _sign.currentState?.clear(),
            icon: const Icon(Icons.refresh),
            label: Text(t.vmSignAgain),
          ),
        ),
        const SizedBox(height: 4),
        Text(t.vmNote, style: const TextStyle(fontSize: 12, color: HululDesign.clientMuted, height: 1.5)),
        const SizedBox(height: 26),
        FilledButton.icon(
          key: const Key('vm-send'),
          onPressed: _sending ? null : _send,
          icon: const Icon(Icons.send),
          label: Text(t.vmSend),
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(
            foregroundColor: HululDesign.clientPrimary,
            side: const BorderSide(color: HululDesign.clientLine),
            minimumSize: const Size.fromHeight(48),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
          ),
          onPressed: _preview,
          icon: const Icon(Icons.picture_as_pdf_outlined),
          label: Text(t.vmPreview),
        ),
      ]),
      ),
    );
  }
}

/// 1x1 white PNG for the preview without a signature.
final _blankPng = Uint8List.fromList(const [
  137, 80, 78, 71, 13, 10, 26, 10, 0, 0, 0, 13, 73, 72, 68, 82, 0, 0, 0, 1, 0, 0, 0, 1, 8, 6, 0, 0,
  0, 31, 21, 196, 137, 0, 0, 0, 13, 73, 68, 65, 84, 120, 156, 99, 248, 255, 255, 63, 0, 5, 254, 2,
  254, 167, 53, 129, 132, 0, 0, 0, 0, 73, 69, 78, 68, 174, 66, 96, 130,
]);

/// Finger signature: strokes on a white box; [toPng] = null when empty.
class _SignaturePad extends StatefulWidget {
  const _SignaturePad({super.key, required this.onSigning});

  final ValueChanged<bool> onSigning;

  @override
  State<_SignaturePad> createState() => _SignaturePadState();
}

class _SignaturePadState extends State<_SignaturePad> {
  final List<List<Offset>> _strokes = [];
  Size _size = Size.zero;

  void clear() => setState(_strokes.clear);

  Future<Uint8List?> toPng() async {
    if (_strokes.every((s) => s.length < 2) || _size.isEmpty) return null;
    final rec = ui.PictureRecorder();
    final canvas = Canvas(rec);
    const scale = 3.0;
    canvas.scale(scale);
    _paint(canvas, _strokes);
    final img = await rec
        .endRecording()
        .toImage((_size.width * scale).round(), (_size.height * scale).round());
    final data = await img.toByteData(format: ui.ImageByteFormat.png);
    return data?.buffer.asUint8List();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, c) {
        _size = Size(c.maxWidth, 170);
        return Container(
          key: const Key('vm-pad'),
          height: 170,
          decoration: BoxDecoration(
            color: HululDesign.clientSurface,
            borderRadius: BorderRadius.circular(15),
            border: Border.all(color: HululDesign.clientLine, width: 1.5),
          ),
          child: Listener(
            onPointerDown: (d) {
              widget.onSigning(true);
              setState(() => _strokes.add([d.localPosition]));
            },
            onPointerMove: (d) => setState(() => _strokes.last.add(d.localPosition)),
            onPointerUp: (_) => widget.onSigning(false),
            onPointerCancel: (_) => widget.onSigning(false),
            child: CustomPaint(painter: _Painter(_strokes), size: Size.infinite),
          ),
        );
      });
}

void _paint(Canvas canvas, List<List<Offset>> strokes) {
  final p = Paint()
    ..color = HululDesign.clientPrimary
    ..strokeWidth = 2.6
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..style = PaintingStyle.stroke;
  for (final s in strokes) {
    if (s.length < 2) continue;
    final path = Path()..moveTo(s.first.dx, s.first.dy);
    for (final o in s.skip(1)) {
      path.lineTo(o.dx, o.dy);
    }
    canvas.drawPath(path, p);
  }
}

class _Painter extends CustomPainter {
  _Painter(this.strokes);
  final List<List<Offset>> strokes;

  @override
  void paint(Canvas canvas, Size size) => _paint(canvas, strokes);

  @override
  bool shouldRepaint(covariant _Painter old) => true;
}
