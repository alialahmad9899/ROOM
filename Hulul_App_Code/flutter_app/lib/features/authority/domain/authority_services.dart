/// "جهّز معاملتك" (owner round 15, 2026-12-06): the common German benefits
/// and residence matters, each with the papers people USUALLY need.
/// Guidance only ("إرشادية"): the office checks every case. Pure Dart.
/// Owner 2026-12-06: every text only in the language the person chose
/// (Arabic, German or English), no second language under it.
library;

import '../../requests/data/service_request.dart' show Agency;
import '../../wallet/data/wallet_doc.dart';
import '../../wallet/domain/wallet_rules.dart' show daysLeft;

enum AuthorityGroup { money, family, housing, residence }

/// Whose paper counts: the person who applies, or anyone in the family file
/// (children's birth certificates, school papers).
enum PaperScope { self, family }

/// 'ar', 'de' or 'en' (anything else = English).
String _pick(String lang, String ar, String de, String en) => switch (lang) {
      'ar' => ar,
      'de' => de,
      _ => en,
    };

class GuidePaper {
  const GuidePaper(this.ar, this.de, this.en, {this.type, this.scope = PaperScope.self});

  final String ar;
  final String de;
  final String en;

  /// Paper kind in "أوراقي"; null = not kept there (bank statements,
  /// income...), the client checks it himself.
  final WalletDocType? type;
  final PaperScope scope;

  String name(String lang) => _pick(lang, ar, de, en);
}

class AuthorityService {
  const AuthorityService({
    required this.id,
    required this.group,
    required this.ar,
    required this.de,
    required this.en,
    required this.aboutAr,
    required this.aboutDe,
    required this.aboutEn,
    required this.officeAr,
    required this.officeDe,
    required this.officeEn,
    required this.agency,
    required this.papers,
    this.words = const [],
  });

  final String id;
  final AuthorityGroup group;
  final String ar;
  final String de;
  final String en;
  final String aboutAr;
  final String aboutDe;
  final String aboutEn;
  final String officeAr;
  final String officeDe;
  final String officeEn;

  /// Agency of the request the client sends.
  final Agency agency;
  final List<GuidePaper> papers;

  /// Extra search words (e.g. "Bürgergeld" only as a search word).
  final List<String> words;

  String name(String lang) => _pick(lang, ar, de, en);
  String about(String lang) => _pick(lang, aboutAr, aboutDe, aboutEn);
  String office(String lang) => _pick(lang, officeAr, officeDe, officeEn);
}

// Often used papers.
const _passport = GuidePaper('جواز السفر', 'Reisepass', 'Passport', type: WalletDocType.passport);
const _residence =
    GuidePaper('الإقامة', 'Aufenthaltstitel', 'Residence permit', type: WalletDocType.residence);
const _anmeldung = GuidePaper('ورقة تسجيل السكن', 'Meldebescheinigung', 'Registration certificate',
    type: WalletDocType.anmeldung);
const _rent = GuidePaper('عقد الإيجار', 'Mietvertrag', 'Rental contract', type: WalletDocType.rentContract);
const _health =
    GuidePaper('كرت التأمين الصحي', 'Gesundheitskarte', 'Health insurance card', type: WalletDocType.healthCard);
const _work = GuidePaper('عقد الشغل', 'Arbeitsvertrag', 'Work contract', type: WalletDocType.workContract);
const _lang = GuidePaper('شهادة اللغة', 'Sprachzertifikat', 'Language certificate', type: WalletDocType.languageCert);
const _bescheid =
    GuidePaper('قرار المساعدة الحالي', 'Aktueller Leistungsbescheid', 'Current benefit decision', type: WalletDocType.bescheid);
const _kidsBirth = GuidePaper('شهادات ميلاد الأولاد', 'Geburtsurkunden der Kinder', "Children's birth certificates",
    type: WalletDocType.birth, scope: PaperScope.family);
const _bank3 = GuidePaper(
    'كشف حساب البنك لآخر 3 شهور', 'Kontoauszüge der letzten 3 Monate', 'Bank statements of the last 3 months');
const _income =
    GuidePaper('إثبات الدخل (إذا في)', 'Einkommensnachweise (falls vorhanden)', 'Proof of income (if any)');
const _income12 = GuidePaper(
    'إثبات الدخل لآخر 12 شهر', 'Einkommensnachweise der letzten 12 Monate', 'Proof of income for the last 12 months');

const authorityServices = <AuthorityService>[
  // ---- Finanzielle Leistungen ----
  AuthorityService(
    id: 'grundsicherung',
    group: AuthorityGroup.money,
    ar: 'مساعدات الجوب سنتر',
    de: 'Grundsicherung (Jobcenter)',
    en: 'Basic income support (Jobcenter)',
    aboutAr: 'مصاري للمعيشة والإيجار إذا الدخل ما بيكفي وإنت قادر تشتغل.',
    aboutDe: 'Geld für Lebensunterhalt und Miete, wenn das Einkommen nicht reicht und Sie arbeiten können.',
    aboutEn: 'Money for living costs and rent when your income is not enough and you are able to work.',
    officeAr: 'الجوب سنتر',
    officeDe: 'Jobcenter',
    officeEn: 'Jobcenter',
    agency: Agency.jobcenter,
    words: ['Bürgergeld', 'Buergergeld', 'بورغرغلد', 'بيرغرغلد', 'Hartz', 'هارتس', 'جوب سنتر', 'Jobcenter', 'SGB II'],
    papers: [_passport, _residence, _anmeldung, _rent, _health, _bank3, _income, _kidsBirth],
  ),
  AuthorityService(
    id: 'wohngeld',
    group: AuthorityGroup.money,
    ar: 'دعم الإيجار',
    de: 'Wohngeld',
    en: 'Housing benefit',
    aboutAr: 'مساعدة على الإيجار إذا عندك دخل بس ما بيكفي، وما بتاخد مساعدات الجوب سنتر.',
    aboutDe: 'Zuschuss zur Miete bei eigenem, aber zu kleinem Einkommen, ohne Jobcenter-Leistungen.',
    aboutEn: 'Help with the rent when you have an income that is too small, without Jobcenter support.',
    officeAr: 'دائرة دعم الإيجار',
    officeDe: 'Wohngeldstelle',
    officeEn: 'Housing benefit office',
    agency: Agency.wohngeld,
    words: ['فونغلد', 'إيجار', 'ايجار', 'Miete', 'Wohngeld'],
    papers: [
      _passport, _residence, _anmeldung, _rent,
      GuidePaper('ورقة الإيجار من المؤجر', 'Mietbescheinigung vom Vermieter', 'Rent certificate from the landlord'),
      _income12, _bank3,
    ],
  ),
  AuthorityService(
    id: 'kindergeld',
    group: AuthorityGroup.money,
    ar: 'الكيندرغلد',
    de: 'Kindergeld',
    en: 'Child benefit',
    aboutAr: 'مصاري كل شهر لكل ولد.',
    aboutDe: 'Monatliches Geld für jedes Kind.',
    aboutEn: 'Monthly money for each child.',
    officeAr: 'الفاميلين كاسه',
    officeDe: 'Familienkasse',
    officeEn: 'Family benefits office (Familienkasse)',
    agency: Agency.familienkasse,
    words: ['كيندرغلد', 'كندرغلد', 'أولاد', 'اولاد', 'Kindergeld'],
    papers: [
      _passport, _residence, _anmeldung, _kidsBirth,
      GuidePaper('الرقم الضريبي إلك وللأولاد', 'Steuer-ID von Ihnen und den Kindern',
          'Tax ID for you and the children'),
      GuidePaper('شهادة مدرسة للأولاد فوق 18 (إذا في)', 'Schulbescheinigung für Kinder über 18 (falls nötig)',
          'School certificate for children over 18 (if needed)',
          type: WalletDocType.school, scope: PaperScope.family),
    ],
  ),
  AuthorityService(
    id: 'kiz',
    group: AuthorityGroup.money,
    ar: 'كيندر تسوشلاغ',
    de: 'Kinderzuschlag (KiZ)',
    en: 'Child supplement (KiZ)',
    aboutAr: 'زيادة فوق الكيندرغلد للعائلات اللي دخلها قليل.',
    aboutDe: 'Zuschlag zum Kindergeld für Familien mit kleinem Einkommen.',
    aboutEn: 'Extra money on top of child benefit for families with a small income.',
    officeAr: 'الفاميلين كاسه',
    officeDe: 'Familienkasse',
    officeEn: 'Family benefits office (Familienkasse)',
    agency: Agency.kinderzuschlag,
    words: ['KiZ', 'كيز', 'تسوشلاغ', 'Kinderzuschlag'],
    papers: [
      _passport, _residence, _anmeldung, _rent, _kidsBirth,
      GuidePaper('إثبات الدخل لآخر 6 شهور', 'Einkommensnachweise der letzten 6 Monate',
          'Proof of income for the last 6 months'),
      _bank3,
    ],
  ),
  AuthorityService(
    id: 'alg1',
    group: AuthorityGroup.money,
    ar: 'مساعدة البطالة',
    de: 'Arbeitslosengeld I',
    en: 'Unemployment benefit I',
    aboutAr: 'إذا خسرت شغلك وكنت مشتغل ومأمّن، بتسجّل بوكالة العمل بأسرع وقت.',
    aboutDe: 'Nach dem Verlust der Arbeit, wenn Sie versichert gearbeitet haben. Früh melden.',
    aboutEn: 'After losing your job, if you worked with insurance. Register early.',
    officeAr: 'وكالة العمل',
    officeDe: 'Agentur für Arbeit',
    officeEn: 'Employment agency (Agentur für Arbeit)',
    agency: Agency.other,
    words: ['ALG', 'Agentur für Arbeit', 'أربايتس أمت', 'بطالة', 'Arbeitsamt', 'Arbeitslosengeld'],
    papers: [
      _passport, _residence, _anmeldung, _work,
      GuidePaper('ورقة إنهاء الشغل', 'Kündigung', 'Termination letter'),
      GuidePaper('شهادة من الشغل', 'Arbeitsbescheinigung', 'Employment certificate from the employer'),
      GuidePaper('بطاقة التأمين الاجتماعي', 'Sozialversicherungsausweis', 'Social insurance card',
          type: WalletDocType.socialInsurance),
    ],
  ),
  AuthorityService(
    id: 'sozialhilfe',
    group: AuthorityGroup.money,
    ar: 'مساعدة السوسيال',
    de: 'Sozialhilfe',
    en: 'Social assistance',
    aboutAr: 'مساعدة للمعيشة لمين ما بيقدر يشتغل لفترة طويلة أو كبير بالعمر.',
    aboutDe: 'Hilfe zum Lebensunterhalt, wenn jemand länger nicht arbeiten kann oder im Rentenalter ist.',
    aboutEn: 'Help with living costs for people who cannot work for a long time or are of retirement age.',
    officeAr: 'السوسيال',
    officeDe: 'Sozialamt',
    officeEn: 'Social welfare office (Sozialamt)',
    agency: Agency.sozialamt,
    words: ['سوسيال', 'Grundsicherung im Alter', 'SGB XII', 'Sozialhilfe'],
    papers: [
      _passport, _residence, _anmeldung, _rent, _health, _bank3,
      GuidePaper('تقرير طبي (إذا في)', 'Ärztliche Bescheinigung (falls vorhanden)', 'Medical certificate (if any)'),
    ],
  ),
  // ---- Familie ----
  AuthorityService(
    id: 'elterngeld',
    group: AuthorityGroup.family,
    ar: 'مصاري الأهل بعد الولادة',
    de: 'Elterngeld',
    en: 'Parental allowance',
    aboutAr: 'مصاري للأم أو الأب بالشهور الأولى بعد الولادة. قدّم بأول 3 شهور.',
    aboutDe: 'Geld für Mutter oder Vater in den ersten Monaten nach der Geburt. In den ersten 3 Monaten beantragen.',
    aboutEn: 'Money for the mother or father in the first months after birth. Apply within the first 3 months.',
    officeAr: 'دائرة مصاري الأهل',
    officeDe: 'Elterngeldstelle',
    officeEn: 'Parental allowance office',
    agency: Agency.other,
    words: ['إلترنغلد', 'ولادة', 'Geburt', 'Elterngeld'],
    papers: [
      _passport, _residence, _anmeldung,
      GuidePaper('شهادة ميلاد الطفل', 'Geburtsurkunde des Kindes', "The baby's birth certificate",
          type: WalletDocType.birth, scope: PaperScope.family),
      GuidePaper('إثبات الدخل قبل الولادة (12 شهر)', 'Einkommensnachweise der 12 Monate vor der Geburt',
          'Proof of income for the 12 months before the birth'),
      GuidePaper('ورقة مصاري الأمومة من التأمين', 'Bescheinigung über Mutterschaftsgeld',
          'Maternity pay certificate from the health insurance'),
    ],
  ),
  AuthorityService(
    id: 'uvg',
    group: AuthorityGroup.family,
    ar: 'سلفة النفقة',
    de: 'Unterhaltsvorschuss',
    en: 'Child maintenance advance',
    aboutAr: 'إذا الولد عايش مع أب أو أم لحالو والطرف التاني ما عم يدفع نفقة.',
    aboutDe: 'Wenn das Kind bei einem Elternteil lebt und der andere keinen Unterhalt zahlt.',
    aboutEn: 'When the child lives with one parent and the other parent does not pay maintenance.',
    officeAr: 'دائرة الشباب',
    officeDe: 'Jugendamt',
    officeEn: 'Youth welfare office (Jugendamt)',
    agency: Agency.other,
    words: ['نفقة', 'Unterhalt', 'يوغند أمت', 'Jugendamt'],
    papers: [
      _passport, _residence, _anmeldung, _kidsBirth,
      GuidePaper('ورقة الطلاق أو الانفصال (إذا في)', 'Scheidungs- oder Trennungsnachweis (falls vorhanden)',
          'Divorce or separation paper (if any)'),
      GuidePaper('معلومات عن الطرف التاني (الاسم والعنوان إذا بتعرفن)', 'Angaben zum anderen Elternteil',
          'Details of the other parent (name and address if known)'),
    ],
  ),
  AuthorityService(
    id: 'but',
    group: AuthorityGroup.family,
    ar: 'التعليم والمشاركة للأولاد',
    de: 'Bildung und Teilhabe (BuT)',
    en: 'Education and participation for children',
    aboutAr: 'مساعدة للأولاد: رحلات المدرسة، أغراض المدرسة، أكل الغدا، النادي.',
    aboutDe: 'Hilfe für Kinder: Klassenfahrt, Schulbedarf, Mittagessen, Verein.',
    aboutEn: 'Help for children: school trips, school supplies, lunch, sports club.',
    officeAr: 'نفس الدائرة اللي بتعطيك المساعدة',
    officeDe: 'Die Stelle, die Ihre Leistung zahlt',
    officeEn: 'The office that pays your benefit',
    agency: Agency.other,
    words: ['BuT', 'مدرسة', 'رحلة', 'Schule', 'Bildung'],
    papers: [
      _bescheid,
      GuidePaper('ورقة من المدرسة أو الروضة', 'Bescheinigung von Schule oder Kita', 'Certificate from school or nursery',
          type: WalletDocType.school, scope: PaperScope.family),
      GuidePaper('الفاتورة أو ورقة الرحلة', 'Rechnung oder Infoblatt zur Fahrt', 'Invoice or trip information sheet'),
    ],
  ),
  // ---- Wohnen ----
  AuthorityService(
    id: 'wbs',
    group: AuthorityGroup.housing,
    ar: 'ورقة السكن الاجتماعي',
    de: 'Wohnberechtigungsschein (WBS)',
    en: 'Social housing certificate (WBS)',
    aboutAr: 'ورقة بتسمحلك تستأجر بيت سوسيال بسعر أرخص.',
    aboutDe: 'Berechtigung für eine günstigere Sozialwohnung.',
    aboutEn: 'A certificate that lets you rent a cheaper social flat.',
    officeAr: 'دائرة السكن',
    officeDe: 'Amt für Wohnungswesen',
    officeEn: 'Housing office',
    agency: Agency.other,
    words: ['WBS', 'بيت', 'سكن', 'Wohnung'],
    papers: [
      _passport, _residence, _anmeldung, _income12,
      GuidePaper('شهادات ميلاد الأولاد (إذا في)', 'Geburtsurkunden der Kinder (falls vorhanden)',
          "Children's birth certificates (if any)", type: WalletDocType.birth, scope: PaperScope.family),
    ],
  ),
  AuthorityService(
    id: 'erstausstattung',
    group: AuthorityGroup.housing,
    ar: 'فرش أول بيت',
    de: 'Erstausstattung',
    en: 'First home furnishing',
    aboutAr: 'مساعدة لأغراض البيت الأساسية لما تسكن لأول مرة، أو للحمل والولادة.',
    aboutDe: 'Hilfe für die Grundausstattung der ersten Wohnung oder bei Schwangerschaft und Geburt.',
    aboutEn: 'Help with basic household items for a first home, or for pregnancy and birth.',
    officeAr: 'الجوب سنتر أو السوسيال',
    officeDe: 'Jobcenter oder Sozialamt',
    officeEn: 'Jobcenter or social welfare office',
    agency: Agency.jobcenter,
    words: ['فرش', 'أثاث', 'Möbel', 'Erstausstattung'],
    papers: [
      _rent, _anmeldung, _bescheid,
      GuidePaper('قائمة الأغراض الناقصة', 'Liste der fehlenden Sachen', 'List of the missing items'),
    ],
  ),
  AuthorityService(
    id: 'mietschulden',
    group: AuthorityGroup.housing,
    ar: 'دين الإيجار',
    de: 'Mietschuldenübernahme',
    en: 'Help with rent arrears',
    aboutAr: 'إذا عليك إيجار متأخر وخايف تطلع من البيت، تحرّك بسرعة، الدائرة ممكن تساعد.',
    aboutDe: 'Bei Mietschulden und drohendem Wohnungsverlust: schnell handeln, das Amt kann helfen.',
    aboutEn: 'If you owe rent and may lose your home, act fast: the office may help.',
    officeAr: 'الجوب سنتر أو السوسيال',
    officeDe: 'Jobcenter oder Sozialamt',
    officeEn: 'Jobcenter or social welfare office',
    agency: Agency.jobcenter,
    words: ['دين', 'ديون', 'Mietschulden', 'Räumung', 'طرد'],
    papers: [
      _rent,
      GuidePaper('ورقة المؤجر عن الدين أو الإنذار', 'Mahnung oder Kündigung vom Vermieter',
          'Reminder or notice from the landlord'),
      _bescheid, _bank3,
    ],
  ),
  // ---- Aufenthalt ----
  AuthorityService(
    id: 'verlaengerung',
    group: AuthorityGroup.residence,
    ar: 'تمديد الإقامة',
    de: 'Verlängerung des Aufenthaltstitels',
    en: 'Residence permit extension',
    aboutAr: 'جدّد إقامتك قبل ما تخلص، وقدّم بكير.',
    aboutDe: 'Den Aufenthaltstitel rechtzeitig vor dem Ablauf verlängern.',
    aboutEn: 'Extend your residence permit in good time before it ends.',
    officeAr: 'دائرة الأجانب',
    officeDe: 'Ausländerbehörde',
    officeEn: 'Immigration office (Ausländerbehörde)',
    agency: Agency.auslaenderbehoerde,
    words: ['إقامة', 'اقامة', 'تجديد', 'Verlängerung', 'Aufenthalt'],
    papers: [
      _passport, _residence, _anmeldung, _rent, _health,
      GuidePaper('صورة بيومترية جديدة', 'Biometrisches Passfoto', 'New biometric photo'),
      GuidePaper('إثبات دخل أو قرار الجوب سنتر', 'Einkommensnachweis oder Jobcenter-Bescheid',
          'Proof of income or Jobcenter decision'),
    ],
  ),
  AuthorityService(
    id: 'niederlassung',
    group: AuthorityGroup.residence,
    ar: 'الإقامة الدائمة',
    de: 'Niederlassungserlaubnis',
    en: 'Permanent residence permit',
    aboutAr: 'إقامة بدون تاريخ نهاية، إلها شروط متل اللغة والشغل.',
    aboutDe: 'Unbefristeter Aufenthalt, mit Bedingungen wie Sprache und Arbeit.',
    aboutEn: 'A residence permit without an end date, with conditions such as language and work.',
    officeAr: 'دائرة الأجانب',
    officeDe: 'Ausländerbehörde',
    officeEn: 'Immigration office (Ausländerbehörde)',
    agency: Agency.auslaenderbehoerde,
    words: ['دائمة', 'Niederlassung', 'unbefristet'],
    papers: [
      _passport, _residence, _anmeldung, _lang, _work, _rent,
      GuidePaper('كشف التقاعد', 'Rentenversicherungsverlauf', 'Pension insurance record'),
      GuidePaper('شهادة امتحان الحياة بألمانيا (إذا في)', 'Test „Leben in Deutschland“ (falls vorhanden)',
          '"Life in Germany" test certificate (if any)'),
    ],
  ),
  AuthorityService(
    id: 'einbuergerung',
    group: AuthorityGroup.residence,
    ar: 'الجنسية الألمانية',
    de: 'Einbürgerung',
    en: 'German citizenship',
    aboutAr: 'طلب الجنسية، إلها شروط متل مدة الإقامة واللغة والدخل.',
    aboutDe: 'Antrag auf die deutsche Staatsangehörigkeit, mit Bedingungen wie Aufenthaltsdauer, Sprache und Einkommen.',
    aboutEn: 'Applying for German citizenship, with conditions such as length of stay, language and income.',
    officeAr: 'دائرة التجنيس',
    officeDe: 'Einbürgerungsbehörde',
    officeEn: 'Naturalisation office',
    agency: Agency.auslaenderbehoerde,
    words: ['جنسية', 'تجنيس', 'Staatsangehörigkeit', 'Einbürgerung', 'citizenship'],
    papers: [
      _passport, _residence,
      GuidePaper('شهادة الميلاد', 'Geburtsurkunde', 'Birth certificate', type: WalletDocType.birth),
      GuidePaper('عقد الزواج (إذا متزوج)', 'Heiratsurkunde (falls verheiratet)', 'Marriage certificate (if married)',
          type: WalletDocType.marriage),
      _lang,
      GuidePaper('شهادة امتحان الجنسية', 'Einbürgerungstest', 'Citizenship test certificate'),
      _work, _income,
    ],
  ),
  AuthorityService(
    id: 'familiennachzug',
    group: AuthorityGroup.residence,
    ar: 'لمّ الشمل',
    de: 'Familiennachzug',
    en: 'Family reunification',
    aboutAr: 'جلب الزوج أو الزوجة أو الأولاد لألمانيا.',
    aboutDe: 'Ehepartner oder Kinder nach Deutschland holen.',
    aboutEn: 'Bringing your spouse or children to Germany.',
    officeAr: 'دائرة الأجانب والسفارة',
    officeDe: 'Ausländerbehörde und Botschaft',
    officeEn: 'Immigration office and embassy',
    agency: Agency.auslaenderbehoerde,
    words: ['لم الشمل', 'شمل', 'Nachzug', 'سفارة', 'Familiennachzug'],
    papers: [
      _passport, _residence,
      GuidePaper('عقد الزواج', 'Heiratsurkunde', 'Marriage certificate', type: WalletDocType.marriage),
      _kidsBirth, _rent, _income,
      GuidePaper('جوازات سفر أهلك اللي برّا', 'Reisepässe der Familienangehörigen im Ausland',
          "Passports of your family members abroad"),
    ],
  ),
];

AuthorityService? authorityById(String id) =>
    authorityServices.where((s) => s.id == id).firstOrNull;

String _norm(String s) => s
    .toLowerCase()
    .replaceAll(RegExp('[أإآ]'), 'ا')
    .replaceAll('ة', 'ه')
    .replaceAll('ى', 'ي')
    .replaceAll('ü', 'u')
    .replaceAll('ä', 'a')
    .replaceAll('ö', 'o')
    .replaceAll('ß', 'ss');

/// Search in all three languages, offices and search words (only the
/// screen text is one language; the search finds any word people type).
List<AuthorityService> searchAuthority(String q) {
  final n = _norm(q.trim());
  if (n.isEmpty) return authorityServices;
  return [
    for (final s in authorityServices)
      if ([s.ar, s.de, s.en, s.officeAr, s.officeDe, s.officeEn, ...s.words].any((w) => _norm(w).contains(n))) s
  ];
}

enum PaperState { have, missing, expired, check }

/// Result for one guide paper: the state and the wallet paper that fits.
class PaperMatch {
  const PaperMatch(this.paper, this.state, [this.doc]);
  final GuidePaper paper;
  final PaperState state;
  final WalletDoc? doc;
}

bool _mine(WalletDoc d) => d.memberId.isEmpty && d.person.isEmpty;

/// Compares one guide paper with the wallet. An expired paper is NOT valid.
/// Papers not kept in the wallet are "check" (the client looks himself).
PaperMatch matchPaper(GuidePaper p, List<WalletDoc> docs, DateTime now) {
  final type = p.type;
  if (type == null) return PaperMatch(p, PaperState.check);
  final fits = [
    for (final d in docs)
      if (d.type == type && (p.scope == PaperScope.family || _mine(d))) d
  ];
  if (fits.isEmpty) return PaperMatch(p, PaperState.missing);
  final valid = [for (final d in fits) if (d.expiry == null || daysLeft(d.expiry!, now) >= 0) d];
  if (valid.isEmpty) return PaperMatch(p, PaperState.expired, fits.first);
  // Prefer the paper that stays valid longest (no end date = best).
  valid.sort((a, b) {
    if (a.expiry == null) return -1;
    if (b.expiry == null) return 1;
    return b.expiry!.compareTo(a.expiry!);
  });
  return PaperMatch(p, PaperState.have, valid.first);
}

List<PaperMatch> matchService(AuthorityService s, List<WalletDoc> docs, DateTime now) =>
    [for (final p in s.papers) matchPaper(p, docs, now)];

/// Wallet papers the client may send (valid ones, each only once).
List<WalletDoc> sendableDocs(List<PaperMatch> m) {
  final seen = <String>{};
  return [
    for (final x in m)
      if (x.state == PaperState.have && x.doc != null && seen.add(x.doc!.id)) x.doc!
  ];
}

/// Text of the request, all in the client's language [lang]: the service,
/// then sent / missing / expired / to check. [chosen] = ids the client
/// agreed to send; for those the number and end date are added.
String authoritySummary(
  AuthorityService s,
  List<PaperMatch> m, {
  required String lang,
  required Set<String> chosen,
  required String head,
  required String haveTitle,
  required String missingTitle,
  required String expiredTitle,
  required String checkTitle,
  required String numberLabel,
  required String untilLabel,
  required String note,
}) {
  String two(int n) => n.toString().padLeft(2, '0');
  String line(PaperMatch x, {bool details = false}) {
    final d = x.doc;
    return [
      '• ${x.paper.name(lang)}',
      if (details && d != null && d.number.isNotEmpty) '$numberLabel ${d.number}',
      if (details && d?.expiry != null)
        '$untilLabel ${two(d!.expiry!.day)}.${two(d.expiry!.month)}.${d.expiry!.year}',
    ].join(' – ');
  }

  List<String> part(String title, Iterable<PaperMatch> xs, {bool details = false}) =>
      xs.isEmpty ? const [] : ['', title, for (final x in xs) line(x, details: details)];
  return [
    '$head: ${s.name(lang)}',
    ...part(haveTitle, m.where((x) => x.state == PaperState.have && chosen.contains(x.doc?.id)), details: true),
    ...part(missingTitle, m.where((x) => x.state == PaperState.missing)),
    ...part(expiredTitle, m.where((x) => x.state == PaperState.expired)),
    ...part(checkTitle, m.where((x) => x.state == PaperState.check)),
    '',
    note,
  ].join('\n');
}
