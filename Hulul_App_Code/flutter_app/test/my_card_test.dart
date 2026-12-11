import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:hulul/features/wallet/data/my_card_repository.dart';
import 'package:hulul/features/wallet/domain/card_fields.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('every number group has its office name; missing names found', () {
    expect(missingInstitutions({CardField.iban: 'DE89 3704 0044 0532 0130 00'}), [CardField.bankName]);
    expect(missingInstitutions({CardField.iban: 'x', CardField.bankName: 'Sparkasse Leipzig'}), isEmpty);
    expect(missingInstitutions({CardField.kgNr: '123FK', CardField.bgNr: '1'}),
        containsAll([CardField.familienkasse, CardField.jobcenter]));
    // Every field sits in exactly one group.
    final all = [for (final l in cardGroups.values) ...l];
    expect(all.toSet().length, all.length);
    // Member health (insurer, kvnr) has its own fields under "health".
    expect(all.toSet(), CardField.values.toSet().difference({CardField.insurer, CardField.kvnr}));
    expect(cardValueOk(CardField.bic, 'WELADE8LXXX'), isTrue);
    expect(cardValueOk(CardField.bic, 'abc'), isFalse);
    expect(cardLtr(CardField.bankName), isFalse);
    expect(cardLtr(CardField.iban), isTrue);
  });

  test('IBAN: German format and check digits', () {
    expect(ibanValid('DE89 3704 0044 0532 0130 00'), isTrue);
    expect(ibanValid('de89370400440532013000'), isTrue);
    expect(ibanValid('DE88 3704 0044 0532 0130 00'), isFalse, reason: 'wrong check digits');
    expect(ibanValid('AT61 1904 3002 3457 3201'), isFalse, reason: 'German IBAN only');
    expect(ibanGroups('de89370400440532013000'), 'DE89 3704 0044 0532 0130 00');
  });

  test('field formats; empty is allowed', () {
    expect(cardValueOk(CardField.steuerId, '12 345 678 901'), isTrue);
    expect(cardValueOk(CardField.steuerId, '1234567890'), isFalse);
    expect(cardValueOk(CardField.rvNr, '12 150380 A 123'), isTrue);
    expect(cardValueOk(CardField.rvNr, '12150380123'), isFalse);
    expect(cardValueOk(CardField.email, 'a@b.de'), isTrue);
    expect(cardValueOk(CardField.email, 'a@b'), isFalse);
    expect(cardValueOk(CardField.iban, ''), isTrue);
    expect(cardValueOk(CardField.bgNr, '123A45678'), isTrue);
  });

  test('copy text uses the German names and skips empty lines', () {
    expect(cardAsGermanText([('Steuer-ID', '12345678901'), ('IBAN', ''), ('E-Mail', 'a@b.de')]),
        'Steuer-ID: 12345678901\nE-Mail: a@b.de');
  });

  test('stored cleaned; empty fields are not kept', () async {
    SharedPreferences.setMockInitialValues({});
    final repo = LocalMyCardRepository(
        await SharedPreferences.getInstance(), Uint8List.fromList(List.filled(32, 6)));
    await repo.write({
      CardField.steuerId: '12 345 678 901',
      CardField.iban: 'de89370400440532013000',
      CardField.email: '  ',
    });
    final back = await repo.read();
    expect(back[CardField.steuerId], '12345678901');
    expect(back[CardField.iban], 'DE89 3704 0044 0532 0130 00');
    expect(back.containsKey(CardField.email), isFalse);
  });
}
