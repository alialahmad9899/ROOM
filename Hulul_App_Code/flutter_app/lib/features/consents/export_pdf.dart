import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:intl/intl.dart' show DateFormat;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../core/format.dart';
import '../../l10n/app_localizations.dart';
import '../profile/data/profile.dart';
import '../wallet/data/family.dart';
import '../wallet/data/wallet_doc.dart';
import '../wallet/domain/card_fields.dart';
import '../wallet/ui/member_screen.dart' show relationLabel;
import '../wallet/ui/my_card_screen.dart' show cardLabel;
import '../wallet/ui/wallet_labels.dart';

/// One PDF with everything from "أوراقي" (owner spec: offer a copy before
/// the consent is withdrawn and the data deleted). Photos are put in as
/// pages; PDFs are listed by name.
Future<Uint8List> buildPapersPdf({
  required AppLocalizations t,
  required Uint8List fontRegular,
  required Uint8List fontBold,
  required Profile profile,
  required Map<CardField, String> card,
  required List<FamilyMember> family,
  required List<WalletDoc> docs,
  required Future<Uint8List?> Function(String fileId) readFile,
  DateTime? now,
}) async {
  final date = DateFormat('dd.MM.yyyy');
  String d(DateTime x) => westernDigits(date.format(x));
  final doc = pw.Document(
    theme: pw.ThemeData.withFont(
        base: pw.Font.ttf(fontRegular.buffer.asByteData()),
        bold: pw.Font.ttf(fontBold.buffer.asByteData())),
  );
  const navy = PdfColor.fromInt(0xFF0F2A4A);
  final h = pw.TextStyle(fontSize: 15, fontWeight: pw.FontWeight.bold, color: navy);
  pw.Widget row(String k, String v) => pw.Padding(
        padding: const pw.EdgeInsets.symmetric(vertical: 2),
        child: pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
          pw.SizedBox(width: 170, child: pw.Text(k, style: pw.TextStyle(fontWeight: pw.FontWeight.bold))),
          pw.Expanded(child: pw.Text(v)),
        ]),
      );

  String personName(String id) =>
      id.isEmpty ? t.walletMe : (family.where((m) => m.id == id).firstOrNull?.name ?? id);
  final owners = <String>['', ...family.map((m) => m.id)];
  // Old papers with a typed name that is no member.
  for (final x in docs) {
    if (x.memberId.isEmpty && x.person.isNotEmpty && !family.any((m) => m.name == x.person)) {
      if (!owners.contains(x.person)) owners.add(x.person);
    }
  }

  final images = <(String, Uint8List)>[];
  final notIncluded = <String>[];

  final body = <pw.Widget>[
    pw.Text(t.exportTitle, style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold)),
    pw.Text(t.exportMade(d(now ?? DateTime.now())), style: const pw.TextStyle(fontSize: 9)),
    pw.SizedBox(height: 14),
    pw.Text(t.cardTitle, style: h),
    if (profile.name.isNotEmpty) row(t.cardName, profile.name),
    if (profile.birthDate != null) row(t.cardBirth, d(profile.birthDate!)),
    if (profile.phone.isNotEmpty) row(t.cardPhone, profile.phone),
    if (profile.insurer.isNotEmpty) row(t.cardInsurer, profile.insurer),
    if (profile.insuranceNo.isNotEmpty) row(t.cardKvnr, profile.insuranceNo),
    for (final f in CardField.values)
      if ((card[f] ?? '').isNotEmpty) row('${cardLabel(t, f)} (${cardGerman[f]})', card[f]!),
    pw.SizedBox(height: 12),
  ];

  for (final o in owners) {
    final mine = docsOf(o, docs, family);
    final member = family.where((m) => m.id == o).firstOrNull;
    if (mine.isEmpty && member == null) continue;
    body.add(pw.Text(personName(o), style: h));
    if (member != null) {
      body.add(row(t.famRelation, relationLabel(t, member.relation)));
      if (member.birthDate != null) body.add(row(t.famBirth, d(member.birthDate!)));
      if (member.note.isNotEmpty) body.add(row(t.wdNote, member.note));
    }
    for (final x in mine) {
      body.add(pw.SizedBox(height: 6));
      body.add(pw.Text(docTypeLabel(t, x.type), style: pw.TextStyle(fontWeight: pw.FontWeight.bold)));
      if (x.number.isNotEmpty) body.add(row(t.wdNumber, x.number));
      if (x.expiry != null) body.add(row(t.wdExpiry, d(x.expiry!)));
      if (x.note.isNotEmpty) body.add(row(t.wdNote, x.note));
      for (final f in x.files) {
        final caption = '${personName(o)} – ${docTypeLabel(t, x.type)} – ${f.name}';
        if (f.isPdf) {
          notIncluded.add(caption);
          continue;
        }
        final bytes = await readFile(f.id);
        final jpg = bytes == null ? null : _asJpeg(bytes);
        jpg == null ? notIncluded.add(caption) : images.add((caption, jpg));
      }
    }
    body.add(pw.SizedBox(height: 12));
  }

  if (notIncluded.isNotEmpty) {
    body
      ..add(pw.Text(t.exportNotIncluded, style: h))
      ..addAll(notIncluded.map((n) => pw.Bullet(text: n)));
  }

  doc.addPage(pw.MultiPage(
    pageFormat: PdfPageFormat.a4,
    textDirection: pw.TextDirection.rtl,
    margin: const pw.EdgeInsets.all(32),
    build: (_) => body,
  ));
  for (final (caption, jpg) in images) {
    doc.addPage(pw.Page(
      pageFormat: PdfPageFormat.a4,
      textDirection: pw.TextDirection.rtl,
      margin: const pw.EdgeInsets.all(24),
      build: (_) => pw.Column(children: [
        pw.Text(caption, style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
        pw.SizedBox(height: 8),
        pw.Expanded(child: pw.Image(pw.MemoryImage(jpg), fit: pw.BoxFit.contain)),
      ]),
    ));
  }
  return doc.save();
}

/// Any photo the image library can read -> JPEG (max 1600 px).
Uint8List? _asJpeg(Uint8List bytes) {
  try {
    var im = img.decodeImage(bytes);
    if (im == null) return null;
    if (im.width > 1600 || im.height > 1600) {
      im = im.width >= im.height ? img.copyResize(im, width: 1600) : img.copyResize(im, height: 1600);
    }
    return img.encodeJpg(im, quality: 80);
  } catch (_) {
    return null;
  }
}
