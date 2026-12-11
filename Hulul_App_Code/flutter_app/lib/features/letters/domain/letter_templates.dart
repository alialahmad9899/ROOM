// "رسائل جاهزة بالألماني" (owner 2026-11-23): everyday German messages the
// client fills in and sends himself (school sick note, appointments, asking
// an office about the state of a case...). Plain notices only: no
// objections (Widerspruch) and no legal claims (RDG). Owner 2026-11-24: add
// contract notices (Kündigung per contract type, Widerruf) + address change,
// deadline extension, certificate request: generic Musterbriefe the client
// fills in himself (a generator, no check of his case). Pure Dart.

enum LetterGroup { contracts, school, work, appointments, offices, home }

enum LetterId {
  schoolSick,
  schoolExcuse,
  workSick,
  cancelAppointment,
  moveAppointment,
  requestAppointment,
  sendDocuments,
  statusInquiry,
  repair,
  cancelContract,
  withdrawContract,
  addressChange,
  extendDeadline,
  requestCertificate,
}

/// Contract kinds for the Kündigung (order = order of the pills).
const contractKinds = [
  'phone', 'internet', 'energy', 'gym', 'insurance', 'subscription', 'flat', 'job', 'bank', 'club',
  'otherContract',
];

/// Notices the law wants on paper with a hand signature (BGB 568, 623):
/// e-mail or WhatsApp is not enough.
const paperOnlyContracts = {'flat', 'job'};

enum FieldType { text, longText, date, time, choice, toggle }

/// One input of a template. [key] is used by the builder.
class LetterField {
  const LetterField(this.key, this.type,
      {this.required = true, this.options = const [], this.showIf = const {}});
  final String key;
  final FieldType type;
  final bool required;

  /// Shown (and required) only while every named field has one of the values.
  final Map<String, List<String>> showIf;

  bool visible(Map<String, String> v) =>
      showIf.entries.every((e) => e.value.contains(v[e.key]));

  /// Choice keys (labels come from the UI).
  final List<String> options;
}

class LetterTemplate {
  const LetterTemplate(this.id, this.group, this.fields);
  final LetterId id;
  final LetterGroup group;
  final List<LetterField> fields;
}

const _salutation = [
  LetterField('anrede', FieldType.choice, options: ['none', 'frau', 'herr']),
  LetterField('lastName', FieldType.text, required: false),
];

const _sepaKinds = ['phone', 'internet', 'energy', 'gym', 'insurance', 'subscription', 'club'];

const letterTemplates = <LetterTemplate>[
  LetterTemplate(LetterId.cancelContract, LetterGroup.contracts, [
    LetterField('contract', FieldType.choice, options: contractKinds),
    LetterField('contractWhat', FieldType.text, showIf: {'contract': ['otherContract']}),
    ..._salutation,
    LetterField('myAddress', FieldType.text),
    LetterField('number', FieldType.text, required: false),
    LetterField('when', FieldType.choice, options: ['whenNext', 'whenDate']),
    LetterField('endDate', FieldType.date, showIf: {'when': ['whenDate']}),
    LetterField('keepNumber', FieldType.toggle, required: false, showIf: {'contract': ['phone']}),
    LetterField('meter', FieldType.text, required: false, showIf: {'contract': ['energy']}),
    LetterField('iban', FieldType.text, required: false, showIf: {'contract': ['bank']}),
    LetterField('sepa', FieldType.toggle, required: false, showIf: {'contract': _sepaKinds}),
  ]),
  LetterTemplate(LetterId.withdrawContract, LetterGroup.contracts, [
    ..._salutation,
    LetterField('contractWhat', FieldType.text),
    LetterField('date', FieldType.date),
    LetterField('myAddress', FieldType.text),
    LetterField('number', FieldType.text, required: false),
  ]),
  LetterTemplate(LetterId.schoolSick, LetterGroup.school, [
    LetterField('place', FieldType.choice, options: ['school', 'kita']),
    ..._salutation,
    LetterField('child', FieldType.text),
    LetterField('className', FieldType.text, required: false),
    LetterField('from', FieldType.date),
    LetterField('to', FieldType.date, required: false),
  ]),
  LetterTemplate(LetterId.schoolExcuse, LetterGroup.school, [
    ..._salutation,
    LetterField('child', FieldType.text),
    LetterField('className', FieldType.text, required: false),
    LetterField('from', FieldType.date),
    LetterField('to', FieldType.date, required: false),
    LetterField('reason', FieldType.choice, options: ['sick', 'doctor', 'family']),
  ]),
  LetterTemplate(LetterId.workSick, LetterGroup.work, [
    ..._salutation,
    LetterField('from', FieldType.date),
    LetterField('to', FieldType.date, required: false),
    LetterField('eau', FieldType.toggle, required: false),
  ]),
  LetterTemplate(LetterId.cancelAppointment, LetterGroup.appointments, [
    ..._salutation,
    LetterField('date', FieldType.date),
    LetterField('time', FieldType.time),
    LetterField('number', FieldType.text, required: false),
    LetterField('newOne', FieldType.toggle, required: false),
  ]),
  LetterTemplate(LetterId.moveAppointment, LetterGroup.appointments, [
    ..._salutation,
    LetterField('date', FieldType.date),
    LetterField('time', FieldType.time),
    LetterField('number', FieldType.text, required: false),
    LetterField('free', FieldType.text, required: false),
  ]),
  LetterTemplate(LetterId.requestAppointment, LetterGroup.appointments, [
    ..._salutation,
    LetterField('topic', FieldType.text),
    LetterField('number', FieldType.text, required: false),
    LetterField('free', FieldType.text, required: false),
  ]),
  LetterTemplate(LetterId.sendDocuments, LetterGroup.offices, [
    ..._salutation,
    LetterField('number', FieldType.text, required: false),
    LetterField('docs', FieldType.longText),
  ]),
  LetterTemplate(LetterId.statusInquiry, LetterGroup.offices, [
    ..._salutation,
    LetterField('what', FieldType.text),
    LetterField('date', FieldType.date),
    LetterField('number', FieldType.text, required: false),
  ]),
  LetterTemplate(LetterId.addressChange, LetterGroup.offices, [
    ..._salutation,
    LetterField('newAddress', FieldType.text),
    LetterField('from', FieldType.date),
    LetterField('oldAddress', FieldType.text, required: false),
    LetterField('number', FieldType.text, required: false),
  ]),
  LetterTemplate(LetterId.extendDeadline, LetterGroup.offices, [
    ..._salutation,
    LetterField('number', FieldType.text, required: false),
    LetterField('docs', FieldType.longText),
    LetterField('deadline', FieldType.date),
    LetterField('until', FieldType.date, required: false),
    LetterField('why', FieldType.text, required: false),
  ]),
  LetterTemplate(LetterId.requestCertificate, LetterGroup.offices, [
    ..._salutation,
    LetterField('certWhat', FieldType.text),
    LetterField('purpose', FieldType.text, required: false),
    LetterField('number', FieldType.text, required: false),
  ]),
  LetterTemplate(LetterId.repair, LetterGroup.home, [
    ..._salutation,
    LetterField('address', FieldType.text),
    LetterField('problem', FieldType.longText),
    LetterField('date', FieldType.date, required: false),
  ]),
];

LetterTemplate templateOf(LetterId id) => letterTemplates.firstWhere((t) => t.id == id);

/// Missing required fields.
List<String> missingFields(LetterTemplate t, Map<String, String> v) => [
      for (final f in t.fields)
        if (f.required && f.visible(v) && (v[f.key] ?? '').trim().isEmpty) f.key,
    ];

/// dd.MM.yyyy from an ISO date string; '' stays ''.
String deDate(String iso) {
  final d = DateTime.tryParse(iso);
  if (d == null) return iso;
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(d.day)}.${two(d.month)}.${d.year}';
}

String _salute(Map<String, String> v) {
  final last = (v['lastName'] ?? '').trim();
  return switch (v['anrede']) {
    'frau' when last.isNotEmpty => 'Sehr geehrte Frau $last,',
    'herr' when last.isNotEmpty => 'Sehr geehrter Herr $last,',
    _ => 'Sehr geehrte Damen und Herren,',
  };
}

String _span(Map<String, String> v) {
  final from = deDate(v['from'] ?? '');
  final to = deDate(v['to'] ?? '');
  return to.isEmpty || to == from ? 'am $from' : 'vom $from bis $to';
}

String _ref(Map<String, String> v) {
  final n = (v['number'] ?? '').trim();
  return n.isEmpty ? '' : 'Aktenzeichen / Kundennummer: $n\n\n';
}

String _sign(String name, String phone, [String address = '']) =>
    'Mit freundlichen Grüßen\n$name'
    '${address.trim().isEmpty ? '' : '\n${address.trim()}'}'
    '${phone.trim().isEmpty ? '' : '\nTel.: ${phone.trim()}'}';

/// "meines Mobilfunkvertrags" etc. (genitive after "Kündigung").
String contractObject(String kind, String other) => switch (kind) {
      'phone' => 'meines Mobilfunkvertrags',
      'internet' => 'meines Internet- und Festnetzvertrags',
      'energy' => 'meines Energieliefervertrags (Strom/Gas)',
      'gym' => 'meiner Mitgliedschaft im Fitnessstudio',
      'insurance' => 'meines Versicherungsvertrags',
      'subscription' => 'meines Abonnements',
      'flat' => 'des Mietverhältnisses',
      'job' => 'meines Arbeitsverhältnisses',
      'bank' => 'meines Girokontos',
      'club' => 'meiner Vereinsmitgliedschaft',
      _ => other.trim().isEmpty ? 'meines Vertrags' : 'meines Vertrags ($other)',
    };

/// Builds subject and body. [name] and [phone] come from "معلوماتي".
({String subject, String body}) buildLetter(
    LetterId id, Map<String, String> v, {required String name, String phone = ''}) {
  String g(String k) => (v[k] ?? '').trim();
  final hi = _salute(v);
  final bye = _sign(name, phone);
  final cls = g('className').isEmpty ? '' : ', Klasse ${g('className')}';
  switch (id) {
    case LetterId.schoolSick:
      final kita = v['place'] == 'kita';
      return (
        subject: 'Krankmeldung ${g('child')}$cls',
        body: '$hi\n\n'
            'hiermit teile ich Ihnen mit, dass mein Kind ${g('child')}$cls ${_span(v)} '
            'krankheitsbedingt ${kita ? 'die Kita nicht besuchen' : 'nicht am Unterricht teilnehmen'} kann.\n\n'
            'Vielen Dank für Ihr Verständnis.\n\n$bye',
      );
    case LetterId.schoolExcuse:
      final reason = switch (v['reason']) {
        'doctor' => 'eines Arzttermins',
        'family' => 'eines wichtigen familiären Anlasses',
        _ => 'einer Erkrankung',
      };
      return (
        subject: 'Entschuldigung ${g('child')}$cls',
        body: '$hi\n\n'
            'hiermit bitte ich Sie, das Fehlen meines Kindes ${g('child')}$cls ${_span(v)} '
            'zu entschuldigen. Grund war die Wahrnehmung $reason.\n\n$bye',
      );
    case LetterId.workSick:
      final to = deDate(g('to'));
      return (
        subject: 'Krankmeldung ${name.trim()}',
        body: '$hi\n\n'
            'hiermit melde ich mich ab dem ${deDate(g('from'))} krank'
            '${to.isEmpty ? '' : ' und bin voraussichtlich bis einschließlich $to arbeitsunfähig'}.\n\n'
            '${v['eau'] == 'true' ? 'Die Arbeitsunfähigkeitsbescheinigung wird von meiner Arztpraxis elektronisch an meine Krankenkasse übermittelt (eAU).\n\n' : ''}'
            '$bye',
      );
    case LetterId.cancelAppointment:
      return (
        subject: 'Absage Termin am ${deDate(g('date'))}',
        body: '$hi\n\n${_ref(v)}'
            'leider muss ich meinen Termin am ${deDate(g('date'))} um ${g('time')} Uhr absagen.'
            '${v['newOne'] == 'true' ? ' Ich bitte Sie um einen neuen Termin.' : ''}\n\n'
            'Vielen Dank für Ihr Verständnis.\n\n$bye',
      );
    case LetterId.moveAppointment:
      return (
        subject: 'Bitte um Terminverschiebung (${deDate(g('date'))})',
        body: '$hi\n\n${_ref(v)}'
            'leider kann ich den Termin am ${deDate(g('date'))} um ${g('time')} Uhr nicht wahrnehmen. '
            'Ich bitte Sie, den Termin zu verschieben.'
            '${g('free').isEmpty ? '' : ' Gut passen würde mir: ${g('free')}.'}\n\n'
            'Vielen Dank.\n\n$bye',
      );
    case LetterId.requestAppointment:
      return (
        subject: 'Terminanfrage: ${g('topic')}',
        body: '$hi\n\n${_ref(v)}'
            'ich möchte gerne einen Termin vereinbaren. Anliegen: ${g('topic')}.'
            '${g('free').isEmpty ? '' : ' Gut passen würde mir: ${g('free')}.'}\n\n'
            'Ich freue mich auf Ihre Rückmeldung.\n\n$bye',
      );
    case LetterId.sendDocuments:
      return (
        subject: 'Nachreichung von Unterlagen${g('number').isEmpty ? '' : ' – ${g('number')}'}',
        body: '$hi\n\n${_ref(v)}'
            'anbei sende ich Ihnen die angeforderten Unterlagen:\n${_bullets(g('docs'))}\n\n'
            'Bei Fragen erreichen Sie mich gerne.\n\n$bye',
      );
    case LetterId.statusInquiry:
      return (
        subject: 'Anfrage zum Bearbeitungsstand${g('number').isEmpty ? '' : ' – ${g('number')}'}',
        body: '$hi\n\n${_ref(v)}'
            'am ${deDate(g('date'))} habe ich Folgendes eingereicht: ${g('what')}. '
            'Bisher habe ich dazu keine Rückmeldung erhalten. '
            'Ich bitte Sie freundlich um eine kurze Information zum aktuellen Stand der Bearbeitung.\n\n'
            'Vielen Dank.\n\n$bye',
      );
    case LetterId.cancelContract:
      final kind = v['contract'] ?? 'otherContract';
      final obj = contractObject(kind, g('contractWhat'));
      final end = v['when'] == 'whenDate' && g('endDate').isNotEmpty
          ? 'zum ${deDate(g('endDate'))}, hilfsweise zum nächstmöglichen Zeitpunkt'
          : 'fristgerecht zum nächstmöglichen Zeitpunkt';
      final what = switch (kind) {
        'flat' => 'das Mietverhältnis über die Wohnung ${g('myAddress')}',
        'job' => 'mein Arbeitsverhältnis',
        'phone' => 'meinen Mobilfunkvertrag',
        'internet' => 'meinen Internet- und Festnetzvertrag',
        'energy' => 'meinen Energieliefervertrag (Strom/Gas)',
        'gym' => 'meine Mitgliedschaft im Fitnessstudio',
        'insurance' => 'meinen Versicherungsvertrag',
        'subscription' => 'mein Abonnement',
        'bank' => 'mein Girokonto',
        'club' => 'meine Vereinsmitgliedschaft',
        _ => g('contractWhat').isEmpty ? 'meinen Vertrag' : 'meinen Vertrag (${g('contractWhat')})',
      };
      final extra = <String>[
        if (kind == 'phone' && v['keepNumber'] == 'true')
          'Ich möchte meine Rufnummer zu einem neuen Anbieter mitnehmen.',
        if (kind == 'energy' && g('meter').isNotEmpty) 'Zählernummer / Zählerstand: ${g('meter')}',
        if (kind == 'bank')
          'Bitte überweisen Sie ein eventuelles Restguthaben'
              '${g('iban').isEmpty ? ' auf mein neues Konto.' : ' auf folgendes Konto: ${g('iban')}'}',
        if (kind == 'flat') 'Ich bitte Sie um einen Termin für die Wohnungsübergabe.',
        if (kind == 'job') 'Ich bitte Sie um ein qualifiziertes Arbeitszeugnis.',
        if (_sepaKinds.contains(kind) && v['sepa'] == 'true')
          'Die erteilte Einzugsermächtigung (SEPA-Lastschriftmandat) widerrufe ich zum Vertragsende.',
      ];
      return (
        subject: 'Kündigung $obj${g('number').isEmpty ? '' : ' – ${g('number')}'}',
        body: '$hi\n\n${_ref(v)}'
            'hiermit kündige ich $what $end.\n\n'
            '${extra.isEmpty ? '' : '${extra.join('\n')}\n\n'}'
            'Bitte bestätigen Sie mir den Erhalt dieser Kündigung und das Datum der Beendigung schriftlich.\n\n'
            '${_sign(name, phone, kind == 'flat' ? '' : g('myAddress'))}',
      );
    case LetterId.withdrawContract:
      return (
        subject: 'Widerruf – ${g('contractWhat')}',
        body: '$hi\n\n${_ref(v)}'
            'hiermit widerrufe ich den von mir am ${deDate(g('date'))} abgeschlossenen Vertrag '
            'über ${g('contractWhat')}.\n\n'
            'Bitte bestätigen Sie mir den Eingang dieses Widerrufs schriftlich.\n\n'
            '${_sign(name, phone, g('myAddress'))}',
      );
    case LetterId.addressChange:
      return (
        subject: 'Mitteilung meiner neuen Anschrift${g('number').isEmpty ? '' : ' – ${g('number')}'}',
        body: '$hi\n\n${_ref(v)}'
            'hiermit teile ich Ihnen mit, dass ich ab dem ${deDate(g('from'))} unter folgender '
            'neuen Anschrift wohne:\n${g('newAddress')}\n\n'
            '${g('oldAddress').isEmpty ? '' : 'Meine bisherige Anschrift war: ${g('oldAddress')}\n\n'}'
            'Bitte ändern Sie meine Adresse in Ihren Unterlagen.\n\n$bye',
      );
    case LetterId.extendDeadline:
      final until = deDate(g('until'));
      return (
        subject: 'Bitte um Fristverlängerung${g('number').isEmpty ? '' : ' – ${g('number')}'}',
        body: '$hi\n\n${_ref(v)}'
            'Sie haben mich gebeten, bis zum ${deDate(g('deadline'))} folgende Unterlagen einzureichen:\n'
            '${_bullets(g('docs'))}\n\n'
            'Leider ist mir das bis zu diesem Datum nicht möglich'
            '${g('why').isEmpty ? '' : ', da ${g('why')}'}. '
            'Ich bitte Sie daher freundlich um eine Verlängerung der Frist'
            '${until.isEmpty ? '' : ' bis zum $until'}. '
            'Die Unterlagen reiche ich so schnell wie möglich nach.\n\n'
            'Vielen Dank für Ihr Verständnis.\n\n$bye',
      );
    case LetterId.requestCertificate:
      return (
        subject: 'Bitte um ${g('certWhat')}',
        body: '$hi\n\n${_ref(v)}'
            'ich bitte Sie, mir eine ${g('certWhat')} auszustellen'
            '${g('purpose').isEmpty ? '' : ', die ich für ${g('purpose')} benötige'}.\n\n'
            'Vielen Dank im Voraus.\n\n$bye',
      );
    case LetterId.repair:
      return (
        subject: 'Reparaturbedarf in der Wohnung ${g('address')}',
        body: '$hi\n\n'
            'in meiner Wohnung (${g('address')}) besteht '
            '${g('date').isEmpty ? '' : 'seit dem ${deDate(g('date'))} '}folgendes Problem:\n'
            '${g('problem')}\n\n'
            'Ich bitte Sie, die Reparatur zu veranlassen. Für einen Termin erreichen Sie mich gerne.\n\n'
            '$bye',
      );
  }
}

String _bullets(String lines) => [
      for (final l in lines.split('\n'))
        if (l.trim().isNotEmpty) '- ${l.trim()}'
    ].join('\n');
