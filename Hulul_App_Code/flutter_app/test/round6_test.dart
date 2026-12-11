import 'package:flutter_test/flutter_test.dart';
import 'package:hulul/features/requests/data/service_request.dart';
import 'package:hulul/features/vollmacht/vollmacht_screen.dart';
import 'package:hulul/features/wallet/data/wallet_doc.dart';
import 'package:hulul/features/wallet/domain/wallet_sections.dart';

void main() {
  final t0 = DateTime(2026, 11, 24);

  test('filled papers leave the "what to fill" list, many-kind papers stay', () {
    final docs = [
      WalletDoc(id: 'a', type: WalletDocType.passport, updatedAt: t0),
      WalletDoc(id: 'b', type: WalletDocType.bescheid, updatedAt: t0),
    ];
    final open = stillToFill(docs);
    expect(open, isNot(contains(WalletDocType.passport)));
    expect(open, contains(WalletDocType.bescheid));
    expect(open, contains(WalletDocType.anmeldung));
    expect(open.first, WalletDocType.residence); // passport gone, residence next
  });

  test('every paper type has a section; own name survives json', () {
    for (final t in WalletDocType.values) {
      expect(sectionOf(t), isA<WalletSection>());
    }
    final d = WalletDoc(id: 'x', type: WalletDocType.other, title: 'عقد الكهربا', updatedAt: t0);
    expect(WalletDoc.fromJson(d.toJson()).title, 'عقد الكهربا');
  });

  test('euro parsing and text', () {
    expect(parseEuro('40'), 4000);
    expect(parseEuro('12,5'), 1250);
    expect(parseEuro('12.50 €'), 1250);
    expect(parseEuro('0,50'), isNull); // under 1 euro
    expect(parseEuro('abc'), isNull);
    expect(euroText(4000), '40 €');
    expect(euroText(1250), '12,50 €');
  });

  test('answer belongs to the newest offer only', () {
    RequestEntry e(String id, EntryBy by, int min, {int? amount, OfferAnswer? a}) => RequestEntry(
        id: id, at: t0.add(Duration(minutes: min)), by: by, amountCents: amount, answer: a);
    final r = ServiceRequest(
      id: 'r',
      kind: RequestKind.values.first,
      title: 'x',
      details: '',
      urgent: false,
      createdAt: t0,
      entries: [
        e('o1', EntryBy.offer, 1, amount: 4000),
        e('o2', EntryBy.offer, 2, amount: 3000),
        e('a1', EntryBy.answer, 3, a: OfferAnswer.office),
      ],
    );
    expect(r.answerTo(r.entries[0]), isNull);
    expect(r.answerTo(r.entries[1])?.answer, OfferAnswer.office);
    final j = RequestEntry.fromJson(r.entries[1].toJson());
    expect(j.amountCents, 3000);
    expect(RequestEntry.fromJson(r.entries[2].toJson()).answer, OfferAnswer.office);
  });

  test('Vollmacht text: name, offices, never court or legal advice promised', () {
    final p = vollmachtParagraphs(
      name: 'Max Muster',
      birth: DateTime(1990, 5, 3),
      address: 'Musterstraße 1',
      plz: '04109',
      city: 'Leipzig',
    ).join('\n');
    expect(p, contains('Max Muster, geboren am 03.05.1990'));
    expect(p, contains('Jobcenter und Agentur für Arbeit'));
    expect(p, contains('> PLZ und Ort: 04109 Leipzig'));
    expect(p, contains('in der gesamten Bundesrepublik Deutschland'));
    expect(p, contains('ausschließlich an mich auszuzahlen'));
    expect(p, contains('keine Rechtsberatung und keine Vertretung vor Gericht'));
    expect(p, contains('jederzeit widerrufen'));
  });
}
