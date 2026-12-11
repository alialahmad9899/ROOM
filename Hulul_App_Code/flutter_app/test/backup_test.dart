import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:hulul/features/wallet/data/backup.dart';
import 'package:hulul/features/wallet/data/family.dart';
import 'package:hulul/features/wallet/data/wallet_doc.dart';
import 'package:hulul/features/wallet/domain/card_fields.dart';

void main() {
  test('backup: same data back with the right password, refused with a wrong one', () async {
    final data = BackupData(
      docs: [
        WalletDoc(
            id: 'p1',
            type: WalletDocType.passport,
            number: 'N123',
            memberId: 'm1',
            updatedAt: DateTime(2026, 11, 24)),
      ],
      family: const [FamilyMember(id: 'm1', name: 'Sara', relation: Relation.child)],
      cards: const {
        '': {CardField.iban: 'DE89 3704 0044 0532 0130 00'},
        'm1': {CardField.kvnr: 'A123456789'},
      },
      files: {'f1': Uint8List.fromList([1, 2, 3])},
    );
    final file = await makeBackup(data, 'gutes-passwort');
    expect(String.fromCharCodes(file.sublist(0, 8)), backupMagic);

    final back = await openBackup(file, 'gutes-passwort');
    expect(back.docs.single.number, 'N123');
    expect(back.docs.single.memberId, 'm1');
    expect(back.family.single.name, 'Sara');
    expect(back.cards['m1']![CardField.kvnr], 'A123456789');
    expect(back.files['f1'], [1, 2, 3]);

    expect(() => openBackup(file, 'falsch'), throwsA(isA<WrongBackupPassword>()));
    expect(() => openBackup(Uint8List.fromList(List.filled(80, 7)), 'x'),
        throwsA(isA<NotABackup>()));
  });
}
