import 'package:flutter_test/flutter_test.dart';
import 'package:hulul/features/directory/data/place.dart';

Place _p(String name, PlaceCategory c, {String addr = 'Hauptstraße 1, 04109 Leipzig'}) =>
    Place(id: name, name: name, category: c, address: addr, postcode: '04109', website: '');

void main() {
  final dentist = _p('Zahnarztpraxis Müller', PlaceCategory.dentist);
  final eyes = _p('Dr. Schmidt Augenarztpraxis', PlaceCategory.doctor);
  final kids = _p('Kinderarztpraxis Lindenau', PlaceCategory.doctor);
  final lawyer = _p('Kanzlei Weber', PlaceCategory.lawyer);
  final tax = _p('8steuerberatung Kuegler', PlaceCategory.tax);
  final school = _p('123 Fahrschule', PlaceCategory.driving);
  final all = [dentist, eyes, kids, lawyer, tax, school];
  List<Place> find(String q) => all.where((p) => p.matches(q)).toList();

  test('Arabic words find the right category and specialty (walk 2026-11-26)', () {
    expect(find('دكتور اسنان'), [dentist]);
    expect(find('دكتور أسنان'), [dentist]);
    expect(find('طبيب الأسنان'), [dentist]);
    expect(find('دكتور عيون'), [eyes]);
    expect(find('دكتور اطفال'), [kids]);
    expect(find('محامي'), [lawyer]);
    expect(find('ضرائب'), [tax]);
    expect(find('بدي محامي بلايبزيغ'), [lawyer]);
    expect(find('دكتور').toSet(), {dentist, eyes, kids});
  });

  test('old search still works: name, German word, PLZ, address', () {
    expect(find('Zahnarzt'), [dentist]);
    expect(find('kanzlei weber'), [lawyer]);
    expect(find('04109').length, all.length);
    expect(find('Hauptstraße').length, all.length);
    expect(find('xyz'), isEmpty);
    expect(find('دكتور xyz'), isEmpty);
  });
}
