import '../../documents/data/attachment.dart';

enum WalletDocType {
  residence,
  passport,
  idCard,
  healthCard,
  birth,
  marriage,
  school,
  other,
  drivingLicence,
  // Owner 2026-11-24: the papers German offices keep asking for.
  anmeldung,
  socialInsurance,
  workContract,
  rentContract,
  languageCert,
  degree,
  bescheid,
  vaccination,
  vollmacht,
}

/// Order in "شو بدك تعبّي؟" (most asked first).
const walletPickOrder = [
  WalletDocType.passport,
  WalletDocType.residence,
  // ID card left out (owner round 9: few have one; add it as another paper).
  WalletDocType.anmeldung,
  WalletDocType.healthCard,
  WalletDocType.birth,
  WalletDocType.marriage,
  WalletDocType.drivingLicence,
  WalletDocType.socialInsurance,
  WalletDocType.workContract,
  WalletDocType.rentContract,
  WalletDocType.languageCert,
  WalletDocType.degree,
  WalletDocType.school,
  WalletDocType.vaccination,
  WalletDocType.bescheid,
  WalletDocType.vollmacht,
];

/// Types a person may have more than once (stay in the list after saving).
const walletManyOf = {WalletDocType.bescheid, WalletDocType.school, WalletDocType.other};

/// One important paper of the client or a family member.
class WalletDoc {
  const WalletDoc({
    required this.id,
    required this.type,
    required this.updatedAt,
    this.person = '',
    this.memberId = '',
    this.number = '',
    this.expiry,
    this.note = '',
    this.title = '',
    this.files = const [],
  });

  final String id;
  final WalletDocType type;

  /// Whose paper: empty = me, otherwise the family member's name.
  final String person;

  /// Family member who owns the paper; '' = me. Newer papers use this,
  /// [person] stays for papers saved before family files existed.
  final String memberId;
  final String number;
  final DateTime? expiry;
  final String note;

  /// Own name of an "other" paper (owner: "ممكن الشخص يسميها").
  final String title;
  final List<Attachment> files;
  final DateTime updatedAt;

  Map<String, dynamic> toJson() => {
        'id': id,
        'type': type.name,
        'person': person,
        'memberId': memberId,
        'number': number,
        'expiry': expiry?.toIso8601String(),
        'note': note,
        if (title.isNotEmpty) 'title': title,
        'files': [for (final f in files) f.toJson()],
        'updatedAt': updatedAt.toIso8601String(),
      };

  static WalletDoc fromJson(Map<String, dynamic> j) => WalletDoc(
        id: j['id'] as String,
        type: WalletDocType.values.asNameMap()[j['type']] ?? WalletDocType.other,
        person: j['person'] as String? ?? '',
        memberId: j['memberId'] as String? ?? '',
        number: j['number'] as String? ?? '',
        expiry: j['expiry'] == null ? null : DateTime.parse(j['expiry'] as String),
        note: j['note'] as String? ?? '',
        title: j['title'] as String? ?? '',
        files: Attachment.listFromJson(j['files']),
        updatedAt: DateTime.parse(j['updatedAt'] as String),
      );
}
