import 'package:flutter_test/flutter_test.dart';
import 'package:hulul/features/letters/domain/letter_templates.dart';

void main() {
  test('school sick note: one day, named teacher, Kita wording', () {
    final l = buildLetter(
        LetterId.schoolSick,
        {
          'place': 'kita',
          'anrede': 'frau',
          'lastName': 'Müller',
          'child': 'Lina',
          'from': '2026-11-24',
        },
        name: 'Malek Alabdulah',
        phone: '0176 1234567');
    expect(l.subject, 'Krankmeldung Lina');
    expect(l.body, startsWith('Sehr geehrte Frau Müller,'));
    expect(l.body, contains('am 24.11.2026 krankheitsbedingt die Kita nicht besuchen kann'));
    expect(l.body, endsWith('Mit freundlichen Grüßen\nMalek Alabdulah\nTel.: 0176 1234567'));
  });

  test('span, class, no name salutation, reasons', () {
    final l = buildLetter(
        LetterId.schoolExcuse,
        {
          'anrede': 'herr',
          'lastName': '',
          'child': 'Omar',
          'className': '3b',
          'from': '2026-11-20',
          'to': '2026-11-21',
          'reason': 'doctor',
        },
        name: 'A B');
    expect(l.body, startsWith('Sehr geehrte Damen und Herren,'));
    expect(l.body, contains('Omar, Klasse 3b vom 20.11.2026 bis 21.11.2026'));
    expect(l.body, contains('Wahrnehmung eines Arzttermins'));
    expect(l.body, isNot(contains('Tel.')));
  });

  test('every template builds with its required fields and has no empty gaps', () {
    for (final t in letterTemplates) {
      final v = <String, String>{};
      for (final f in t.fields) {
        v[f.key] = switch (f.type) {
          FieldType.date => '2026-12-01',
          FieldType.time => '09:30',
          FieldType.choice => f.options.first,
          FieldType.toggle => 'true',
          _ => 'X',
        };
      }
      expect(missingFields(t, v), isEmpty, reason: t.id.name);
      final l = buildLetter(t.id, v, name: 'A B');
      expect(l.body, isNot(contains('  ')), reason: t.id.name);
      expect(l.body, isNot(contains(' .')), reason: t.id.name);
      expect(l.body, contains('Mit freundlichen Grüßen'), reason: t.id.name);
      expect(l.subject.trim(), isNotEmpty);
    }
  });

  test('required fields are reported; optional are not', () {
    final t = templateOf(LetterId.statusInquiry);
    expect(missingFields(t, {'anrede': 'none'}), ['what', 'date']);
  });

  test('documents become a list', () {
    final l = buildLetter(
        LetterId.sendDocuments, {'anrede': 'none', 'number': '123', 'docs': 'Kontoauszüge\n\nMietvertrag'},
        name: 'A B');
    expect(l.body, contains('Aktenzeichen / Kundennummer: 123'));
    expect(l.body, contains('- Kontoauszüge\n- Mietvertrag'));
  });

  test('Kündigung: phone with number move + SEPA, accusative, address in signature', () {
    final v = {
      'contract': 'phone',
      'anrede': 'none',
      'myAddress': 'Musterstraße 1, 04109 Leipzig',
      'number': 'K-123',
      'when': 'whenNext',
      'keepNumber': 'true',
      'sepa': 'true',
    };
    expect(missingFields(templateOf(LetterId.cancelContract), v), isEmpty);
    final l = buildLetter(LetterId.cancelContract, v, name: 'A B');
    expect(l.subject, 'Kündigung meines Mobilfunkvertrags – K-123');
    expect(l.body, contains('hiermit kündige ich meinen Mobilfunkvertrag fristgerecht zum nächstmöglichen Zeitpunkt.'));
    expect(l.body, contains('Rufnummer zu einem neuen Anbieter'));
    expect(l.body, contains('SEPA-Lastschriftmandat'));
    expect(l.body, endsWith('Mit freundlichen Grüßen\nA B\nMusterstraße 1, 04109 Leipzig'));
  });

  test('Kündigung: neuter objects, date wish, hidden fields not required', () {
    String body(String kind) => buildLetter(LetterId.cancelContract,
        {'contract': kind, 'anrede': 'none', 'myAddress': 'X 1', 'when': 'whenDate', 'endDate': '2027-01-31'},
        name: 'A').body;
    expect(body('subscription'), contains('kündige ich mein Abonnement zum 31.01.2027, hilfsweise'));
    expect(body('bank'), contains('kündige ich mein Girokonto'));
    expect(body('gym'), contains('kündige ich meine Mitgliedschaft im Fitnessstudio'));
    expect(body('flat'), contains('das Mietverhältnis über die Wohnung X 1'));
    expect(body('flat'), contains('Wohnungsübergabe'));
    expect(body('job'), contains('Arbeitszeugnis'));
    final tpl = templateOf(LetterId.cancelContract);
    // endDate only needed for a set date, contractWhat only for "other".
    expect(missingFields(tpl, {'anrede': 'none', 'contract': 'gym', 'myAddress': 'X', 'when': 'whenNext'}), isEmpty);
    expect(missingFields(tpl, {'anrede': 'none', 'contract': 'otherContract', 'myAddress': 'X', 'when': 'whenDate'}),
        ['contractWhat', 'endDate']);
    expect(paperOnlyContracts, {'flat', 'job'});
  });

  test('Widerruf, address change, deadline, certificate', () {
    expect(buildLetter(LetterId.withdrawContract,
            {'contractWhat': 'Vodafone', 'date': '2026-11-20', 'myAddress': 'X 1'}, name: 'A').body,
        contains('widerrufe ich den von mir am 20.11.2026 abgeschlossenen Vertrag über Vodafone.'));
    expect(buildLetter(LetterId.addressChange, {'newAddress': 'Y 2', 'from': '2026-12-01'}, name: 'A').body,
        contains('ab dem 01.12.2026 unter folgender neuen Anschrift wohne:\nY 2'));
    final d = buildLetter(LetterId.extendDeadline,
        {'docs': 'Kontoauszüge', 'deadline': '2026-12-01', 'until': '2026-12-15', 'why': 'ich auf einen Termin warte'},
        name: 'A');
    expect(d.body, contains('nicht möglich, da ich auf einen Termin warte. '));
    expect(d.body, contains('Verlängerung der Frist bis zum 15.12.2026.'));
    expect(buildLetter(LetterId.requestCertificate,
            {'certWhat': 'Mietbescheinigung', 'purpose': 'das Jobcenter'}, name: 'A').body,
        contains('eine Mietbescheinigung auszustellen, die ich für das Jobcenter benötige.'));
  });
}
