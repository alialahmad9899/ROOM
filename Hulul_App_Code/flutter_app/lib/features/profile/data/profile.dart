/// The client's basic data. Hulul needs it to book in the client's name
/// (owner 2026-11-23): name, date of birth, phone, health insurer.
/// The insurance number is optional: practices book with name + birth date +
/// insurer + phone, and the card comes along to the appointment.
class Profile {
  const Profile({
    this.name = '',
    this.birthDate,
    this.phone = '',
    this.insurer = '',
    this.insuranceNo = '',
    this.city = '',
  });

  final String name;
  final DateTime? birthDate;
  final String phone;
  final String insurer;
  final String insuranceNo;
  final String city;

  Map<String, dynamic> toJson() => {
        'name': name,
        'birthDate': birthDate?.toIso8601String(),
        'phone': phone,
        'insurer': insurer,
        'insuranceNo': insuranceNo,
        'city': city,
      };

  static Profile fromJson(Map<String, dynamic> j) => Profile(
        name: j['name'] as String? ?? '',
        birthDate: j['birthDate'] == null ? null : DateTime.tryParse(j['birthDate'] as String),
        phone: j['phone'] as String? ?? '',
        insurer: j['insurer'] as String? ?? '',
        insuranceNo: j['insuranceNo'] as String? ?? '',
        city: j['city'] as String? ?? '',
      );
}
