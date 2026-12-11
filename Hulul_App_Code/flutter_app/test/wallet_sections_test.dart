import 'package:flutter_test/flutter_test.dart';
import 'package:hulul/features/wallet/data/wallet_doc.dart';
import 'package:hulul/features/wallet/domain/wallet_rules.dart';
import 'package:hulul/features/wallet/domain/wallet_sections.dart';

WalletDoc _d(String id, WalletDocType type, [DateTime? expiry]) =>
    WalletDoc(id: id, type: type, updatedAt: DateTime(2026, 11, 23), expiry: expiry);

void main() {
  final now = DateTime(2026, 11, 23);

  test('missing basics: passport, residence (ID card counts), health card', () {
    expect(missingBasics([]),
        [WalletDocType.passport, WalletDocType.residence, WalletDocType.healthCard]);
    expect(missingBasics([_d('1', WalletDocType.idCard), _d('2', WalletDocType.healthCard)]),
        [WalletDocType.passport]);
    expect(
        missingBasics([
          _d('1', WalletDocType.passport),
          _d('2', WalletDocType.residence),
          _d('3', WalletDocType.healthCard),
        ]),
        isEmpty);
  });

  test('status board counts every state', () {
    final c = statusCounts([
      _d('1', WalletDocType.passport, DateTime(2026, 11, 1)),
      _d('2', WalletDocType.residence, DateTime(2027, 1, 10)),
      _d('3', WalletDocType.healthCard, DateTime(2030, 1, 1)),
      _d('4', WalletDocType.birth),
    ], now);
    expect(c, {
      ExpiryState.expired: 1,
      ExpiryState.soon: 1,
      ExpiryState.ok: 1,
      ExpiryState.none: 1,
    });
  });

  test('sections in fixed order, first-ending paper first', () {
    final s = bySection([
      _d('b', WalletDocType.birth),
      _d('p', WalletDocType.passport, DateTime(2030)),
      _d('r', WalletDocType.residence, DateTime(2027)),
      _d('h', WalletDocType.healthCard),
    ]);
    expect(s.map((e) => e.$1),
        [WalletSection.identity, WalletSection.health, WalletSection.family]);
    expect(s.first.$2.map((d) => d.id), ['r', 'p']);
  });
}
