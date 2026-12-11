/// Papers people usually need to renew a residence permit at the
/// Ausländerbehörde. General list for preparing (organisation, not legal
/// advice): the office checks each case. German names as on the letters.
library;

enum RenewItem { passport, permit, photo, registration, rent, income, insurance, children }

const renewGerman = {
  RenewItem.passport: 'Gültiger Reisepass (oder Passersatz)',
  RenewItem.permit: 'Aktueller Aufenthaltstitel (eAT-Karte)',
  RenewItem.photo: 'Biometrisches Passfoto (nicht älter als 6 Monate)',
  RenewItem.registration: 'Meldebescheinigung',
  RenewItem.rent: 'Mietvertrag',
  RenewItem.income: 'Einkommensnachweis (3 Gehaltsabrechnungen oder Jobcenter-Bescheid)',
  RenewItem.insurance: 'Nachweis der Krankenversicherung',
  RenewItem.children: 'Für Kinder: Schul- oder Kita-Bescheinigung',
};

/// Text for the request to the office: what the client has and what is
/// still missing, with the German names.
String renewSummary({
  required Set<RenewItem> have,
  required String Function(RenewItem) arabic,
  required String haveTitle,
  required String missingTitle,
}) {
  // Only the client's language (owner 2026-12-06).
  String line(RenewItem i) => '• ${arabic(i)}';
  final missing = RenewItem.values.where((i) => !have.contains(i)).toList();
  return [
    if (have.isNotEmpty) ...[haveTitle, for (final i in RenewItem.values.where(have.contains)) line(i)],
    if (have.isNotEmpty && missing.isNotEmpty) '',
    if (missing.isNotEmpty) ...[missingTitle, for (final i in missing) line(i)],
  ].join('\n');
}
