import '../../documents/data/attachment.dart';
import '../data/appointment_request.dart';

/// Pure rules for "احجزلي موعد" (owner decisions 2026-11-22). The server will
/// later run the same checks.

/// Specialties per category (same keys as the prototype's SUBS).
const doctorSpecialties = [
  'general', 'internal', 'ortho', 'gyn', 'kids', 'psychiatry',
  'eye', 'ent', 'skin', 'uro', 'surgery', 'radio',
];
const lawyerSpecialties = [
  'family', 'criminal', 'asylum', 'labour', 'rent', 'social',
  'traffic', 'inherit', 'business',
];

List<String> specialtiesFor(ArrangeCategory c) => switch (c) {
      ArrangeCategory.doctor => doctorSpecialties,
      ArrangeCategory.lawyer => lawyerSpecialties,
      _ => const [],
    };

/// Health insurance is asked for medical categories only.
bool asksInsurance(ArrangeCategory c) =>
    c == ArrangeCategory.doctor || c == ArrangeCategory.dentist || c == ArrangeCategory.psy;

/// A paper for the appointment is asked for every kind (owner round 9):
/// a doctor's referral (Überweisung), or a post from the police, a court or
/// an office for a lawyer and the rest. "Not needed" is always a choice.
bool asksReferral(ArrangeCategory c) => true;

/// Tip shown under the form: 116117 for doctors/psy, Beratungshilfeschein for lawyers.
enum ArrangeTip { none, service116117, beratungshilfe }

ArrangeTip tipFor(ArrangeCategory c) => switch (c) {
      ArrangeCategory.doctor || ArrangeCategory.psy => ArrangeTip.service116117,
      ArrangeCategory.lawyer => ArrangeTip.beratungshilfe,
      _ => ArrangeTip.none,
    };

/// Arranging fee in euro: 15 normal, 25 urgent; 0 for subscribers.
/// Paid only when an appointment was booked.
int arrangeFee(ArrangeUrgency u, {bool subscriber = false}) =>
    subscriber ? 0 : (u == ArrangeUrgency.urgent ? 25 : 15);

/// Urgent = an appointment within 7 days of the request.
const urgentDays = 7;

/// "Any time" replaces the other windows; nothing or all three = any time.
Set<TimeWindow> normalizeWindows(Set<TimeWindow> w) =>
    (w.isEmpty || w.contains(TimeWindow.any) || w.length == 3) ? {TimeWindow.any} : {...w};

/// A referral that comes later means Hulul waits for the document first.
ArrangeStatus initialStatus(ArrangeCategory c, Referral? r) =>
    asksReferral(c) && r == Referral.later
        ? ArrangeStatus.waitingForDocuments
        : ArrangeStatus.searching;

final _plz = RegExp(r'^\d{5}$');

enum ArrangeProblem { city, plz, reason, referralFile, consentBook, consentFee }

/// Everything the form must have before it can be sent.
class ArrangeDraft {
  ArrangeCategory category = ArrangeCategory.doctor;
  String? specialty;
  String city = 'Leipzig';
  String plz = '';
  bool arabicWish = true;
  Insurance insurance = Insurance.public;
  String insuranceName = '';
  Referral referral = Referral.have;

  /// "I have a referral" = the photo must come with the request.
  PickedFile? referralFile;

  /// From the directory button "احجزلي عن طريق حلول".
  String wishedPlace = '';
  String reason = '';
  ArrangeUrgency urgency = ArrangeUrgency.normal;
  Set<TimeWindow> windows = {TimeWindow.any};
  String avoid = '';
  Alternative alternative = Alternative.sameNearby;
  bool consentBook = false;
  bool consentFee = false;
}

List<ArrangeProblem> arrangeProblems(ArrangeDraft d) => [
      if (d.city.trim().isEmpty) ArrangeProblem.city,
      if (d.plz.trim().isNotEmpty && !_plz.hasMatch(d.plz.trim())) ArrangeProblem.plz,
      if (d.reason.trim().isEmpty) ArrangeProblem.reason,
      if (asksReferral(d.category) && d.referral == Referral.have && d.referralFile == null)
        ArrangeProblem.referralFile,
      if (!d.consentBook) ArrangeProblem.consentBook,
      if (!d.consentFee) ArrangeProblem.consentFee,
    ];

/// Builds the stored request; drops fields that do not belong to the category.
AppointmentRequest requestFromDraft(ArrangeDraft d,
    {required String id,
    required DateTime now,
    Attachment? referralFile,
    bool subscriber = false}) {
  final problems = arrangeProblems(d);
  if (problems.isNotEmpty) throw ArgumentError('Draft not complete: $problems');
  final specs = specialtiesFor(d.category);
  return AppointmentRequest(
    id: id,
    category: d.category,
    specialty: specs.contains(d.specialty) ? d.specialty : null,
    city: d.city.trim(),
    plz: d.plz.trim(),
    arabicWish: d.arabicWish,
    insurance: asksInsurance(d.category) ? d.insurance : null,
    insuranceName: asksInsurance(d.category) ? d.insuranceName.trim() : '',
    referral: asksReferral(d.category) ? d.referral : null,
    reason: d.reason.trim(),
    wishedPlace: d.wishedPlace.trim(),
    urgency: d.urgency,
    windows: normalizeWindows(d.windows),
    avoid: d.avoid.trim(),
    alternative: d.alternative,
    feeEuro: arrangeFee(d.urgency, subscriber: subscriber),
    createdAt: now,
    status: initialStatus(d.category, d.referral),
    referralFile:
        asksReferral(d.category) && d.referral == Referral.have ? referralFile : null,
  );
}
