import 'package:flutter_test/flutter_test.dart';
import 'package:hulul/features/directory/data/place.dart';

void main() {
  test('Arabic mark only for rows the office checked', () {
    final row = {'id': 'osm-1', 'name': 'Praxis A', 'cat': 'doctor'};
    expect(Place.fromJson(row)!.arabic, isFalse);
    expect(Place.fromJson(row, arabicIds: {'osm-1'})!.arabic, isTrue);
    expect(Place.fromJson({...row, 'arabic': true})!.arabic, isTrue);
  });
}
