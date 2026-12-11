enum PlaceCategory { doctor, dentist, psy, lawyer, tax, driving, language, car, moving, cleaning, realestate, hair, jobs }

/// Kinds Hulul can book an appointment with (driving and language schools:
/// contact only, owner 2026-11-25; workshops, movers, cleaners, estate agents,
/// hairdressers: contact only, owner 2026-12-06).
const bookablePlaces = {
  PlaceCategory.doctor,
  PlaceCategory.dentist,
  PlaceCategory.psy,
  PlaceCategory.lawyer,
  PlaceCategory.tax,
};

/// One entry of the local directory: OpenStreetMap (ODbL) + Overture Maps
/// (CDLA-Permissive-2.0 / CC0), merged by tools/overture_import.py.
class Place {
  const Place({
    required this.id,
    required this.name,
    required this.category,
    required this.address,
    required this.postcode,
    required this.website,
    this.phone = '',
    this.arabic = false,
    this.specs = const {},
    this.official = const {},
    this.officialNames = const [],
    this.hululOk = false,
  });

  /// Round 18: checked by the Hulul office ("مؤكد من حلول", admin app).
  final bool hululOk;

  /// The office's marks on top of the bundled row.
  Place withMark({required bool hululOk, bool? arabic}) => Place(
        id: id,
        name: name,
        category: category,
        address: address,
        postcode: postcode,
        website: website,
        phone: phone,
        arabic: arabic ?? this.arabic,
        specs: specs,
        official: official,
        officialNames: officialNames,
        hululOk: hululOk,
      );

  final String id;
  final String name;
  final PlaceCategory category;
  final String address;
  final String postcode;
  final String website;

  /// Business phone (+49...), from Overture; empty when not known.
  final String phone;

  /// Staff speak Arabic (checked by the Hulul office, see
  /// assets/data/arabic_speakers.json). Never guessed.
  final bool arabic;

  /// Fields of law (asylum, family, labour, ...) read from the lawyer's own
  /// website or the official register (tools/lawyer_deep.py, brav_merge.py).
  final Set<String> specs;

  /// Official Fachanwalt titles from the Bundesweites Amtliches
  /// Anwaltsverzeichnis (codes mig, fam, arb, ...): 100 % sure.
  final Set<String> official;

  /// Lawyers in this office holding an official title ("Awe, Markus").
  final List<String> officialNames;

  /// Returns null for rows with an unknown category, so bad rows are skipped.
  static Place? fromJson(Map<String, dynamic> json, {Set<String> arabicIds = const {}}) {
    final cat = PlaceCategory.values.asNameMap()[json['cat']];
    final name = (json['name'] as String?)?.trim() ?? '';
    if (cat == null || name.isEmpty) return null;
    return Place(
      id: json['id'] as String,
      name: name,
      category: cat,
      address: (json['addr'] as String?) ?? '',
      postcode: (json['plz'] as String?) ?? '',
      website: (json['web'] as String?) ?? '',
      phone: (json['tel'] as String?) ?? '',
      arabic: json['arabic'] == true || arabicIds.contains(json['id']),
      specs: {...?(json['sub'] as List?)?.whereType<String>()},
      official: {...?(json['fachOff'] as List?)?.whereType<String>()},
      officialNames: [
        for (final n in (json['offNames'] as List?) ?? const [])
          if (n is Map && n['n'] is String) n['n'] as String,
      ],
    );
  }

  /// Plain Google Maps search link (no Google data is stored or scraped).
  Uri get mapsUri => Uri.https('www.google.com', '/maps/search/', {
        'api': '1',
        'query': '$name, $address',
      });

  /// Search (full-test walk 2026-11-26: "دكتور اسنان" found nothing, the data
  /// is German). The whole query still matches name/address/PLZ as before;
  /// otherwise EVERY word must match: name/address/PLZ, a word for the
  /// category (Arabic or German) or an Arabic specialty word (عيون -> Augen).
  bool matches(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return true;
    final n = name.toLowerCase();
    final a = address.toLowerCase();
    if (n.contains(q) || a.contains(q) || postcode.startsWith(q)) return true;
    final words = normalizeSearch(q)
        .split(RegExp(r'\s+'))
        .map(_stripArticle)
        .where((w) => w.isNotEmpty && !_stopWords.contains(w))
        .toList();
    if (words.isEmpty) return true;
    final catWords = _categoryWords[category]!;
    for (final w in words) {
      final hit = n.contains(w) ||
          a.contains(w) ||
          postcode.startsWith(w) ||
          catWords.any((c) => c == w || (w.length >= 3 && c.startsWith(w)) || (c.length >= 4 && w.startsWith(c))) ||
          (_specialty[w]?.any(n.contains) ?? false);
      if (!hit) return false;
    }
    return true;
  }
}

/// Lower case, no Arabic vowel marks/tatweel, one form of alef, ة -> ه, ى -> ي.
String normalizeSearch(String s) => s
    .toLowerCase()
    .replaceAll(RegExp('[ً-ْـ]'), '')
    .replaceAll(RegExp('[أإآ]'), 'ا')
    .replaceAll('ة', 'ه')
    .replaceAll('ى', 'ي');

String _stripArticle(String w) {
  for (final p in const ['لل', 'ال']) {
    if (w.length > p.length + 2 && w.startsWith(p)) return w.substring(p.length);
  }
  return w;
}

const _stopWords = {
  'بدي', 'دور', 'دورلي', 'ابحث', 'عن', 'على', 'في', 'من', 'عند', 'شي', 'مع',
  'لايبزيغ', 'بلايبزيغ', 'leipzig',
};

const _doctorWords = ['دكتور', 'دكاتره', 'دكتوره', 'طبيب', 'اطباء', 'حكيم', 'عياده'];

/// Normalised (see normalizeSearch) Arabic words + German stems per category.
const _categoryWords = <PlaceCategory, List<String>>{
  PlaceCategory.doctor: [..._doctorWords, 'arzt', 'ärzt', 'praxis'],
  PlaceCategory.dentist: [..._doctorWords, 'اسنان', 'سنان', 'زاهنارتست', 'zahn', 'dental', 'dentist'],
  PlaceCategory.psy: [..._doctorWords, 'نفسي', 'نفسيه', 'معالج', 'علاج', 'psych', 'therap'],
  PlaceCategory.lawyer: ['محامي', 'محاميه', 'محامين', 'محاماه', 'قانوني', 'انفالت', 'anwalt', 'anwält', 'kanzlei'],
  PlaceCategory.tax: ['ضرايب', 'ضرائب', 'ضريبه', 'محاسب', 'محاسبه', 'شتوير', 'steuer', 'buchhalt'],
  PlaceCategory.driving: ['سواقه', 'شوفيره', 'رخصه', 'فارشوله', 'fahrschul', 'führerschein'],
  PlaceCategory.language: ['لغه', 'لغات', 'كورس', 'الماني', 'sprach', 'deutschkurs'],
  PlaceCategory.car: ['ورشه', 'ورشات', 'سياره', 'سيارات', 'ميكانيك', 'ميكانيكي', 'تصليح', 'كراج', 'دواليب',
    'اطارات', 'werkstatt', 'kfz', 'auto', 'reifen', 'karosserie'],
  PlaceCategory.moving: ['نقل', 'شحن', 'عفش', 'ترحيل', 'تعزيل', 'umzug', 'umzüg', 'spedition', 'transport'],
  PlaceCategory.cleaning: ['تنظيف', 'تنضيف', 'نظافه', 'شطف', 'reinigung', 'clean', 'putz', 'hausmeister'],
  PlaceCategory.realestate: ['عقار', 'عقارات', 'بيت', 'بيوت', 'شقه', 'شقق', 'سكن', 'ايجار', 'اجار', 'مكتب عقاري',
    'immobil', 'makler', 'wohnung', 'hausverwalt', 'verwaltung'],
  PlaceCategory.hair: ['كوافير', 'كوافيره', 'حلاق', 'حلاقه', 'حلاقين', 'صالون', 'شعر', 'friseur', 'frisör',
    'barber', 'haar', 'salon'],
  // Round 18 (owner point 10): work, temp-work agencies, employers.
  PlaceCategory.jobs: ['شغل', 'شغلات', 'عمل', 'وظيفه', 'وظايف', 'وظائف', 'شركه', 'شركات', 'زايت', 'تسايت',
    'معمل', 'مستودع', 'zeitarbeit', 'personal', 'arbeit', 'job', 'firma', 'logistik', 'lager', 'werk'],
};

/// Arabic specialty word -> German stems found in doctors' practice names.
const _specialty = <String, List<String>>{
  'عيون': ['augen'],
  'عين': ['augen'],
  'اطفال': ['kinder', 'pädiat'],
  'نسائي': ['frauen', 'gynäk'],
  'نسائيه': ['frauen', 'gynäk'],
  'نسوان': ['frauen', 'gynäk'],
  'جلديه': ['haut', 'derma'],
  'جلد': ['haut', 'derma'],
  'عظام': ['orthop'],
  'قلب': ['kardio', 'herz'],
  'اذن': ['hno'],
  'انف': ['hno'],
  'حنجره': ['hno'],
  'باطنيه': ['innere', 'internist'],
  'اعصاب': ['neuro'],
  'مسالك': ['urolog'],
  'بوليه': ['urolog'],
  'عام': ['allgemein', 'hausarzt'],
  'عائلي': ['hausarzt', 'allgemein'],
  'عايلي': ['hausarzt', 'allgemein'],
};


/// Owner 2026-12-01: doctors and lawyers sorted by specialty. Found from the
/// practice name and website (OpenStreetMap has no specialty for most).
const doctorSpecs = <String, List<String>>{
  'gp': ['allgemein', 'hausarzt', 'hausärzt'],
  'kids': ['kinder', 'pädiat', 'paediat'],
  'women': ['frauen', 'gynäk', 'gynaek'],
  'eyes': ['augen'],
  'skin': ['haut', 'derma'],
  'ortho': ['orthop'],
  'ent': ['hno'],
  'internal': ['innere', 'internist'],
  'neuro': ['neuro', 'psychiat'],
  'uro': ['urolog'],
  'heart': ['kardio', 'herz'],
};

const lawyerSpecs = <String, List<String>>{
  'family': ['famil'],
  'migration': ['migration', 'ausländer', 'auslaender', 'asyl', 'aufenthalt'],
  'criminal': ['straf'],
  'work': ['arbeitsr', 'arbeit'],
  'rent': ['miet'],
  'traffic': ['verkehr'],
  'social': ['sozialr', 'sozial'],
};

/// Owner 2026-12-09: dentists by official field (KZV Sachsen register).
const dentistSpecs = <String, List<String>>{
  'braces': ['kieferorthop', 'kfo', 'zahnspange'],
  'kids': ['kinderzahn'],
  'surgery': ['oralchirurg', 'kieferchirurg', 'mkg'],
  'implant': ['implant'],
};

/// Owner 2026-12-09: language schools by official BAMF integration courses.
const languageSpecs = <String, List<String>>{
  'integration': ['integrationskurs'],
  'alpha': ['alphabetis'],
  'deaf': ['gebärden', 'gehörlos'],
};

/// Round 18 (owner point 10): work. 'temp' = Zeitarbeit / staffing,
/// 'employer' = plants, logistics hubs, warehouses (tools/jobs_import.py).
const jobsSpecs = <String, List<String>>{
  'temp': ['zeitarbeit', 'personaldienst', 'personalvermittl', 'personalservice'],
  'employer': ['werk', 'logistik', 'lager', 'hub', 'distribution'],
  // Round 19 (owner): more companies that hire workers (tools/jobs_clean.py).
  'security': ['sicherheit', 'wachschutz', 'bewachung', 'security'],
  'care': ['pflege', 'senioren'],
  'construction': ['bau', 'dach', 'fliesen'],
};

Map<String, List<String>>? specsFor(PlaceCategory? c) => switch (c) {
      PlaceCategory.jobs => jobsSpecs,
      PlaceCategory.language => languageSpecs,
      PlaceCategory.doctor => doctorSpecs,
      PlaceCategory.dentist => dentistSpecs,
      PlaceCategory.lawyer => lawyerSpecs,
      _ => null,
    };

/// Chip key -> field code in the data and official Fachanwalt code.
const _specData = {
  'family': 'family', 'migration': 'asylum', 'criminal': 'criminal', 'work': 'labour',
  'rent': 'rent', 'traffic': 'traffic', 'social': 'social',
};
const _specOfficial = {
  'family': 'fam', 'migration': 'mig', 'criminal': 'straf', 'work': 'arb',
  'rent': 'miet', 'traffic': 'verk', 'social': 'soz',
};

/// Older doctor rows (OSM/Overture import) used other words for the same field.
const _specAlias = {
  'gp': ['general'], 'eyes': ['eye'], 'women': ['gyn'], 'neuro': ['psychiatry'],
};

/// How sure we are that [p] works in [key]: 2 = official title (register),
/// 1 = own website or name says so, 0 = not known.
int specTier(Place p, String key) {
  final stems = specsFor(p.category)?[key];
  if (stems == null) return 0;
  final codes = {_specData[key] ?? key, ...?_specAlias[key]};
  if (p.official.contains(_specOfficial[key]) ||
      (p.category != PlaceCategory.lawyer && p.official.contains(key))) {
    return 2;
  }
  if (codes.any(p.specs.contains)) return 1;
  final text = '${p.name} ${p.website}'.toLowerCase();
  return stems.any(text.contains) ? 1 : 0;
}

bool placeHasSpec(Place p, String key) => specTier(p, key) > 0;

/// Nothing known about the fields of [p] (shown under "field not known").
bool specUnknown(Place p) =>
    p.specs.isEmpty && p.official.isEmpty &&
    !(specsFor(p.category)?.keys.any((k) => placeHasSpec(p, k)) ?? false);
