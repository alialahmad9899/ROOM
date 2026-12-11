import '../../documents/data/attachment.dart';

/// "احجزلي موعد": the client asks Hulul to find and book an appointment
/// (doctor, dentist, psychotherapy, lawyer, tax adviser) without choosing a
/// provider (owner rules 2026-11-22, HANDOFF.md "Appointment arranging").
enum ArrangeCategory { doctor, dentist, psy, lawyer, tax }

enum Insurance { public, private }

enum Referral { have, later, no }

enum ArrangeUrgency { normal, urgent }

enum TimeWindow { morning, noon, afternoon, any }

/// What Hulul may do when the wished provider has no early date.
enum Alternative { onlyThis, sameNearby, earliest }

enum ArrangeStatus { searching, waitingForDocuments, booked, notFound, cancelled }

class AppointmentRequest {
  const AppointmentRequest({
    required this.id,
    required this.category,
    required this.city,
    required this.arabicWish,
    required this.reason,
    required this.urgency,
    required this.windows,
    required this.alternative,
    required this.feeEuro,
    required this.createdAt,
    this.specialty,
    this.plz = '',
    this.insurance,
    this.insuranceName = '',
    this.referral,
    this.avoid = '',
    this.status = ArrangeStatus.searching,
    this.referralFile,
    this.wishedPlace = '',
    this.userId,
  });

  /// Whose request (server only; for the client file).
  final String? userId;

  final String id;
  final ArrangeCategory category;

  /// Key from [specialtiesFor]; null = "don't know / general".
  final String? specialty;
  final String city;
  final String plz;
  final bool arabicWish;

  /// Only for doctor / dentist / psy.
  final Insurance? insurance;
  final String insuranceName;

  /// Only for doctor.
  final Referral? referral;

  /// Practice / office the client picked in the directory (name + address),
  /// empty = Hulul chooses.
  final String wishedPlace;

  /// Photo / PDF of the referral (doctor only).
  final Attachment? referralFile;
  final String reason;
  final ArrangeUrgency urgency;
  final Set<TimeWindow> windows;

  /// Days or hours that do not suit (free text, optional).
  final String avoid;
  final Alternative alternative;

  /// Due only after a successful booking.
  final int feeEuro;
  final DateTime createdAt;
  final ArrangeStatus status;

  Map<String, dynamic> toJson() => {
        'id': id,
        'category': category.name,
        'specialty': specialty,
        'city': city,
        'plz': plz,
        'arabicWish': arabicWish,
        'insurance': insurance?.name,
        'insuranceName': insuranceName,
        'referral': referral?.name,
        'reason': reason,
        'urgency': urgency.name,
        'windows': [for (final w in windows) w.name],
        'avoid': avoid,
        'alternative': alternative.name,
        'fee': feeEuro,
        'createdAt': createdAt.toIso8601String(),
        'status': status.name,
        'referralFile': referralFile?.toJson(),
        'wishedPlace': wishedPlace,
      };

  static AppointmentRequest fromJson(Map<String, dynamic> j) => AppointmentRequest(
        userId: j['userId'] as String?,
        id: j['id'] as String,
        category: ArrangeCategory.values.asNameMap()[j['category']] ?? ArrangeCategory.doctor,
        specialty: j['specialty'] as String?,
        city: j['city'] as String? ?? '',
        plz: j['plz'] as String? ?? '',
        arabicWish: j['arabicWish'] as bool? ?? true,
        insurance: Insurance.values.asNameMap()[j['insurance']],
        insuranceName: j['insuranceName'] as String? ?? '',
        referral: Referral.values.asNameMap()[j['referral']],
        reason: j['reason'] as String? ?? '',
        urgency: ArrangeUrgency.values.asNameMap()[j['urgency']] ?? ArrangeUrgency.normal,
        windows: {
          for (final w in (j['windows'] as List? ?? const []))
            ?TimeWindow.values.asNameMap()[w],
        },
        avoid: j['avoid'] as String? ?? '',
        alternative: Alternative.values.asNameMap()[j['alternative']] ?? Alternative.sameNearby,
        feeEuro: j['fee'] as int? ?? 15,
        createdAt: DateTime.parse(j['createdAt'] as String),
        status: ArrangeStatus.values.asNameMap()[j['status']] ?? ArrangeStatus.searching,
        wishedPlace: j['wishedPlace'] as String? ?? '',
        referralFile: j['referralFile'] == null
            ? null
            : Attachment.fromJson(j['referralFile'] as Map<String, dynamic>),
      );
}
