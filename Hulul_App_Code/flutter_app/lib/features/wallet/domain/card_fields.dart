/// "بطاقتي": the numbers German forms keep asking for, each with its
/// official German name so the client can copy it into any form
/// (owner spec, prototype WF list). Pure Dart.
enum CardField {
  address,
  email,
  familyStatus,
  steuerId,
  finanzamt,
  rvNr,
  bankName,
  iban,
  bic,
  jobcenter,
  bgNr,
  familienkasse,
  kgNr,
  wohngeldstelle,
  wgNr,
  abh,
  abhNr,
  // Health of a family member (mine lives in "معلوماتي").
  insurer,
  kvnr,
  // Owner round 9 (from his old app): more of what forms ask for.
  plz,
  city,
  nationality,
  birthPlace,
  employer,
  netIncome,
  workSince,
  landlord,
  rentWarm,
  flatSize,
}

/// "أرقامي المهمة" in groups (owner 2026-11-24): every number sits next to
/// the name of the office or company it belongs to, because an IBAN alone
/// does not say which bank, and an insurance number alone not which
/// insurer. Health comes from "معلوماتي" (insurer + KVNR), see the screen.
enum CardGroup { personal, health, bank, work, housing, tax, pension, jobcenter, kindergeld, wohngeld, residence }

/// Fields of each group, the institution name first.
const cardGroups = <CardGroup, List<CardField>>{
  CardGroup.personal: [
    CardField.address,
    CardField.plz,
    CardField.city,
    CardField.nationality,
    CardField.birthPlace,
    CardField.familyStatus,
    CardField.email,
  ],
  CardGroup.health: [],
  CardGroup.bank: [CardField.bankName, CardField.iban, CardField.bic],
  CardGroup.work: [CardField.employer, CardField.netIncome, CardField.workSince],
  CardGroup.housing: [CardField.landlord, CardField.rentWarm, CardField.flatSize],
  CardGroup.tax: [CardField.steuerId, CardField.finanzamt],
  CardGroup.pension: [CardField.rvNr],
  CardGroup.jobcenter: [CardField.jobcenter, CardField.bgNr],
  CardGroup.kindergeld: [CardField.familienkasse, CardField.kgNr],
  CardGroup.wohngeld: [CardField.wohngeldstelle, CardField.wgNr],
  CardGroup.residence: [CardField.abh, CardField.abhNr],
};

/// German heading of each group (also the PDF section titles).
const cardGroupGerman = {
  CardGroup.personal: 'Persönliche Angaben',
  CardGroup.health: 'Krankenversicherung',
  CardGroup.bank: 'Bankverbindung',
  CardGroup.work: 'Arbeit',
  CardGroup.housing: 'Wohnung',
  CardGroup.tax: 'Steuer',
  CardGroup.pension: 'Rentenversicherung',
  CardGroup.jobcenter: 'Jobcenter',
  CardGroup.kindergeld: 'Kindergeld (Familienkasse)',
  CardGroup.wohngeld: 'Wohngeld',
  CardGroup.residence: 'Ausländerbehörde',
};

/// Number -> the institution name that must go with it.
const cardInstitutionOf = {
  CardField.iban: CardField.bankName,
  CardField.bgNr: CardField.jobcenter,
  CardField.kgNr: CardField.familienkasse,
  CardField.wgNr: CardField.wohngeldstelle,
  CardField.abhNr: CardField.abh,
};

/// Institution names missing next to a filled number (shown as a note,
/// never blocks saving).
List<CardField> missingInstitutions(Map<CardField, String> card) => [
      for (final e in cardInstitutionOf.entries)
        if ((card[e.key] ?? '').trim().isNotEmpty && (card[e.value] ?? '').trim().isEmpty) e.value,
    ];

/// Official German names (they stay German in every app language, because
/// they are printed like this on the letters and forms).
const cardGerman = {
  CardField.address: 'Straße und Hausnummer',
  CardField.plz: 'PLZ',
  CardField.city: 'Ort',
  CardField.nationality: 'Staatsangehörigkeit',
  CardField.birthPlace: 'Geburtsort',
  CardField.employer: 'Arbeitgeber',
  CardField.netIncome: 'Nettoeinkommen (monatlich, €)',
  CardField.workSince: 'Beschäftigt seit',
  CardField.landlord: 'Vermieter',
  CardField.rentWarm: 'Warmmiete (monatlich, €)',
  CardField.flatSize: 'Wohnfläche (m²)',
  CardField.email: 'E-Mail',
  CardField.familyStatus: 'Familienstand',
  CardField.steuerId: 'Steuer-ID',
  CardField.finanzamt: 'Finanzamt',
  CardField.rvNr: 'Rentenversicherungsnummer',
  CardField.bankName: 'Bank',
  CardField.iban: 'IBAN',
  CardField.bic: 'BIC',
  CardField.jobcenter: 'Jobcenter',
  CardField.bgNr: 'BG-Nummer',
  CardField.familienkasse: 'Familienkasse',
  CardField.kgNr: 'Kindergeldnummer',
  CardField.wohngeldstelle: 'Wohngeldstelle',
  CardField.wgNr: 'Wohngeld-Aktenzeichen',
  CardField.abh: 'Ausländerbehörde',
  CardField.abhNr: 'Aktenzeichen Ausländerbehörde',
  CardField.insurer: 'Krankenkasse',
  CardField.kvnr: 'Krankenversichertennummer',
};

/// Names of offices and companies: written in their own (Latin) letters,
/// but the field follows the page direction.
const _names = {
  CardField.familyStatus,
  CardField.city,
  CardField.nationality,
  CardField.birthPlace,
  CardField.employer,
  CardField.landlord,
  CardField.finanzamt,
  CardField.bankName,
  CardField.jobcenter,
  CardField.familienkasse,
  CardField.wohngeldstelle,
  CardField.abh,
  CardField.insurer,
};

/// Fields written left-to-right (numbers, e-mail, address).
bool cardLtr(CardField f) => !_names.contains(f);

/// Removes spaces and makes letters capital (for IDs only).
String compact(String v) => v.replaceAll(RegExp(r'\s+'), '').toUpperCase();

/// IBAN check: German format DE + 20 digits, and the mod-97 check digits.
bool ibanValid(String v) {
  final s = compact(v);
  if (!RegExp(r'^DE\d{20}$').hasMatch(s)) return false;
  final moved = s.substring(4) + s.substring(0, 4);
  final digits = moved.split('').map((c) {
    final code = c.codeUnitAt(0);
    return code >= 65 ? '${code - 55}' : c;
  }).join();
  var rest = 0;
  for (final ch in digits.split('')) {
    rest = (rest * 10 + int.parse(ch)) % 97;
  }
  return rest == 1;
}

/// "DE89 3704 0044 0532 0130 00"
String ibanGroups(String v) {
  final s = compact(v);
  final out = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && i % 4 == 0) out.write(' ');
    out.write(s[i]);
  }
  return out.toString();
}

/// Null = fine (empty is fine too: every field is optional).
bool cardValueOk(CardField f, String v) {
  if (v.trim().isEmpty) return true;
  return switch (f) {
    CardField.steuerId => RegExp(r'^\d{11}$').hasMatch(compact(v)),
    CardField.rvNr => RegExp(r'^\d{8}[A-Z]\d{3}$').hasMatch(compact(v)),
    CardField.iban => ibanValid(v),
    CardField.bic => RegExp(r'^[A-Z]{6}[A-Z0-9]{2}([A-Z0-9]{3})?$').hasMatch(compact(v)),
    CardField.plz => RegExp(r'^\d{5}$').hasMatch(v.trim()),
    CardField.netIncome || CardField.rentWarm || CardField.flatSize =>
      RegExp(r'^\d+([.,]\d{1,2})?$').hasMatch(v.trim()),
    CardField.email => RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v.trim()),
    _ => true,
  };
}

/// Stored form: IDs without spaces, IBAN in groups of 4.
String cardNormalize(CardField f, String v) => switch (f) {
      CardField.steuerId || CardField.rvNr || CardField.bic || CardField.kvnr => compact(v),
      CardField.iban => ibanGroups(v),
      _ => v.trim(),
    };

/// One block of "German name: value" lines, ready to paste into a form.
String cardAsGermanText(List<(String, String)> lines) =>
    [for (final (k, v) in lines) if (v.trim().isNotEmpty) '$k: $v'].join('\n');
