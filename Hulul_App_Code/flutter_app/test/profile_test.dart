import 'package:flutter_test/flutter_test.dart';
import 'package:hulul/features/profile/data/profile.dart';
import 'package:hulul/features/profile/data/profile_repository.dart';
import 'package:hulul/features/profile/domain/profile_rules.dart';
import 'package:shared_preferences/shared_preferences.dart';

final _now = DateTime(2026, 11, 23);
final _ok = Profile(
    name: 'Ahmad Al Ali', birthDate: DateTime(1990, 5, 1), phone: '+49 151 2345678');

void main() {
  test('complete profile is ready for booking; insurer and number optional', () {
    expect(profileProblems(_ok, now: _now), isEmpty);
    expect(readyForBooking(_ok, now: _now), isTrue);
  });

  test('missing or wrong fields', () {
    expect(profileProblems(const Profile(), now: _now),
        [ProfileProblem.name, ProfileProblem.birthDate, ProfileProblem.phone]);
    final bad = Profile(
        name: 'Ahmad', // no last name
        birthDate: DateTime(2027),
        phone: '12ab',
        insuranceNo: '123');
    expect(profileProblems(bad, now: _now), ProfileProblem.values);
  });

  test('insurance number: letter + 9 digits', () {
    Profile withNo(String n) => Profile(
        name: _ok.name, birthDate: _ok.birthDate, phone: _ok.phone, insuranceNo: n);
    expect(profileProblems(withNo('A123456789'), now: _now), isEmpty);
    expect(profileProblems(withNo('a 123 456 789'), now: _now), isEmpty);
    expect(profileProblems(withNo('A12345'), now: _now), [ProfileProblem.insuranceNo]);
  });

  test('local repository saves trimmed data and reloads it', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    await LocalProfileRepository(prefs).save(Profile(
        name: ' Ahmad Al Ali ', birthDate: DateTime(1990, 5, 1), phone: ' 0151 234 ',
        insurer: 'AOK', insuranceNo: 'a 123 456 789'));
    final p = await LocalProfileRepository(prefs).load();
    expect(p.name, 'Ahmad Al Ali');
    expect(p.phone, '0151 234');
    expect(p.birthDate, DateTime(1990, 5, 1));
    expect(p.insuranceNo, 'A123456789');
    expect((await LocalProfileRepository(await SharedPreferences.getInstance()).load()).insurer,
        'AOK');
  });
}
