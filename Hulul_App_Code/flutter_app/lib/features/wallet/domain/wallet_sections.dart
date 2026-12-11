import '../data/wallet_doc.dart';
import 'wallet_rules.dart';

/// "أوراقي" order (owner 2026-11-23: clear, complete, no mix-up; ideas from
/// document-vault apps: one file per person, papers in sections, a status
/// board Expired / ending soon / valid / no date, and the missing basics).
enum WalletSection { identity, health, family, work, school, other }

WalletSection sectionOf(WalletDocType t) => switch (t) {
      WalletDocType.passport ||
      WalletDocType.idCard ||
      WalletDocType.residence ||
      WalletDocType.drivingLicence ||
      WalletDocType.anmeldung =>
        WalletSection.identity,
      WalletDocType.healthCard || WalletDocType.vaccination => WalletSection.health,
      WalletDocType.birth || WalletDocType.marriage => WalletSection.family,
      WalletDocType.socialInsurance ||
      WalletDocType.workContract ||
      WalletDocType.rentContract ||
      WalletDocType.bescheid =>
        WalletSection.work,
      WalletDocType.school || WalletDocType.languageCert || WalletDocType.degree =>
        WalletSection.school,
      WalletDocType.other || WalletDocType.vollmacht => WalletSection.other,
    };

/// Papers every person in Germany usually needs at hand. A German ID card
/// counts for the residence slot (citizens have no residence permit).
List<WalletDocType> missingBasics(List<WalletDoc> docs) {
  final has = {for (final d in docs) d.type};
  return [
    if (!has.contains(WalletDocType.passport)) WalletDocType.passport,
    if (!has.contains(WalletDocType.residence) && !has.contains(WalletDocType.idCard))
      WalletDocType.residence,
    if (!has.contains(WalletDocType.healthCard)) WalletDocType.healthCard,
  ];
}

/// What is still open in "شو بدك تعبّي؟": every type not saved yet, the
/// ones a person can have many of always. Filled = gone from the list.
List<WalletDocType> stillToFill(List<WalletDoc> docs) {
  final has = {for (final d in docs) d.type};
  return [
    for (final t in walletPickOrder)
      if (walletManyOf.contains(t) || !has.contains(t)) t,
  ];
}

/// Count of papers per expiry state, for the status board.
Map<ExpiryState, int> statusCounts(List<WalletDoc> docs, DateTime now) {
  final out = {for (final s in ExpiryState.values) s: 0};
  for (final d in docs) {
    final s = expiryOf(d.expiry, now);
    out[s] = out[s]! + 1;
  }
  return out;
}

/// Papers of one person grouped by section, sections in fixed order, inside a
/// section the paper that ends first comes first.
List<(WalletSection, List<WalletDoc>)> bySection(List<WalletDoc> docs) {
  final far = DateTime(9999);
  return [
    for (final s in WalletSection.values)
      if (docs.any((d) => sectionOf(d.type) == s))
        (
          s,
          [for (final d in docs) if (sectionOf(d.type) == s) d]
            ..sort((a, b) => (a.expiry ?? far).compareTo(b.expiry ?? far)),
        ),
  ];
}
