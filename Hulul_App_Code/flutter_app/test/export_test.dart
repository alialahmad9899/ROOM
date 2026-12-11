import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hulul/features/consents/export_pdf.dart';
import 'package:hulul/features/documents/data/attachment.dart';
import 'package:hulul/features/profile/data/profile.dart';
import 'package:hulul/features/wallet/data/family.dart';
import 'package:hulul/features/wallet/data/wallet_doc.dart';
import 'package:hulul/features/wallet/domain/card_fields.dart';
import 'package:hulul/l10n/app_localizations.dart';
import 'package:image/image.dart' as img;
import 'package:material_ui/material_ui.dart';

void main() {
  test('copy of my papers: Arabic PDF with the photo as its own page', () async {
    final t = lookupAppLocalizations(const Locale('ar'));
    final photo = img.encodePng(img.Image(width: 40, height: 30));
    final t0 = DateTime(2026, 11, 23);
    final pdf = await buildPapersPdf(
      t: t,
      fontRegular: File('assets/fonts/IBMPlexSansArabic-Regular.ttf').readAsBytesSync(),
      fontBold: File('assets/fonts/IBMPlexSansArabic-Bold.ttf').readAsBytesSync(),
      profile: Profile(name: 'مالك', birthDate: DateTime(1990, 1, 2), phone: '+49 170 1234567'),
      card: {CardField.steuerId: '12345678901'},
      family: const [FamilyMember(id: 'm1', name: 'سارة', relation: Relation.child)],
      docs: [
        WalletDoc(
          id: 'd1',
          type: WalletDocType.passport,
          updatedAt: t0,
          memberId: 'm1',
          number: 'N123',
          expiry: DateTime(2030, 5, 1),
          files: [
            Attachment(id: 'p', name: 'pass.png', sizeBytes: photo.length, createdAt: t0),
            Attachment(id: 'q', name: 'scan.pdf', sizeBytes: 10, createdAt: t0),
          ],
        ),
      ],
      readFile: (id) async => id == 'p' ? photo : null,
      now: t0,
    );
    expect(ascii.decode(pdf.sublist(0, 4)), '%PDF');
    // 1 text page + 1 photo page.
    expect(RegExp(r'/Type\s*/Page[^s]').allMatches(latin1.decode(pdf)).length, 2);
  });
}
