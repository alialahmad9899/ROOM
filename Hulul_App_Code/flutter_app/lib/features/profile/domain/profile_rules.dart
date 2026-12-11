import '../data/profile.dart';

/// Rules for the basic data (pure Dart; the server will run the same).

enum ProfileProblem { name, birthDate, phone, insuranceNo }

final _phoneChars = RegExp(r'^\+?[0-9 ()/-]+$');
final _insuranceNo = RegExp(r'^[A-Za-z][0-9]{9}$'); // German KVNR, e.g. A123456789

/// Digits in a phone number, without spaces and signs.
int phoneDigits(String p) => p.replaceAll(RegExp(r'[^0-9]'), '').length;

List<ProfileProblem> profileProblems(Profile p, {required DateTime now}) => [
      if (p.name.trim().length < 3 || !p.name.trim().contains(' ')) ProfileProblem.name,
      if (p.birthDate == null ||
          p.birthDate!.isAfter(now) ||
          p.birthDate!.isBefore(DateTime(now.year - 120)))
        ProfileProblem.birthDate,
      if (!_phoneChars.hasMatch(p.phone.trim()) || phoneDigits(p.phone) < 6) ProfileProblem.phone,
      if (p.insuranceNo.trim().isNotEmpty &&
          !_insuranceNo.hasMatch(p.insuranceNo.trim().replaceAll(' ', '')))
        ProfileProblem.insuranceNo,
    ];

/// Enough to book an appointment in the client's name.
bool readyForBooking(Profile p, {required DateTime now}) => profileProblems(p, now: now).isEmpty;

/// Sign-up (owner 2026-11-24): name + phone are a must; birth date and
/// insurance only when given (they are checked, and needed later to book).
/// Owner 2026-12-01: the phone is asked only to book (consultation,
/// appointment, interpreter); at sign-up it is optional, checked if given.
List<ProfileProblem> signupProblems(Profile p, {required DateTime now, bool needPhone = false}) => [
      for (final x in profileProblems(p, now: now))
        if ((x != ProfileProblem.birthDate || p.birthDate != null) &&
            (x != ProfileProblem.phone || needPhone || p.phone.trim().isNotEmpty))
          x,
    ];

bool signupComplete(Profile p, {required DateTime now}) =>
    signupProblems(p, now: now).isEmpty;

bool hasPhone(Profile p) => phoneDigits(p.phone) >= 6;

/// Insurance number check alone ('' = fine, it is optional).
bool kvnrOk(String v) => v.trim().isEmpty || _insuranceNo.hasMatch(v.trim().replaceAll(' ', ''));
