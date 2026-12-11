import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:hulul/features/wallet/data/family.dart';
import 'package:hulul/features/wallet/data/wallet_doc.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  final t = DateTime(2026);

  test('age in whole years', () {
    expect(ageOn(DateTime(2018, 5, 10), DateTime(2026, 5, 9)), 7);
    expect(ageOn(DateTime(2018, 5, 10), DateTime(2026, 5, 10)), 8);
    expect(ageOn(DateTime(2026, 1, 1), DateTime(2026, 11, 23)), 0);
  });

  test('papers per person: by member id, old typed names, and mine', () {
    const sara = FamilyMember(id: 'm1', name: 'سارة', relation: Relation.child);
    final docs = [
      WalletDoc(id: 'a', type: WalletDocType.passport, updatedAt: t),
      WalletDoc(id: 'b', type: WalletDocType.passport, updatedAt: t, memberId: 'm1'),
      WalletDoc(id: 'c', type: WalletDocType.birth, updatedAt: t, person: 'سارة'),
      WalletDoc(id: 'd', type: WalletDocType.birth, updatedAt: t, person: 'عمر'),
    ];
    expect(docsOf('', docs, [sara]).map((d) => d.id), ['a']);
    expect(docsOf('m1', docs, [sara]).map((d) => d.id), ['b', 'c']);
    expect(docsOf('عمر', docs, [sara]).map((d) => d.id), ['d']);
  });

  test('family store: add, change, delete', () async {
    SharedPreferences.setMockInitialValues({});
    final repo = LocalFamilyRepository(
        await SharedPreferences.getInstance(), Uint8List.fromList(List.filled(32, 5)));
    await repo.save(FamilyMember(
        id: 'm1', name: 'سارة', relation: Relation.child, birthDate: DateTime(2018, 5, 10)));
    await repo.save(const FamilyMember(id: 'm2', name: 'ليلى', relation: Relation.spouse));
    await repo.save(const FamilyMember(id: 'm1', name: 'سارة أحمد', relation: Relation.child));
    final all = await repo.list();
    expect(all.map((m) => m.name), ['سارة أحمد', 'ليلى']);
    await repo.delete('m2');
    expect((await repo.list()).single.id, 'm1');
    expect(WalletDoc.fromJson(WalletDoc(
            id: 'x', type: WalletDocType.other, updatedAt: t, memberId: 'm1').toJson())
        .memberId, 'm1');
  });
}
