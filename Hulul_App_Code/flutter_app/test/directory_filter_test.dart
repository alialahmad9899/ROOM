import 'package:flutter_test/flutter_test.dart';
import 'package:hulul/features/directory/data/place.dart';
import 'package:hulul/features/directory/ui/directory_screen.dart';

Place _p(String name, PlaceCategory c) =>
    Place(id: name, name: name, category: c, address: 'Hauptstraße 1, 04109 Leipzig', postcode: '04109', website: '');

void main() {
  final all = [
    _p('Friseur Salon A', PlaceCategory.hair),
    _p('Barber B', PlaceCategory.hair),
    _p('Immobilien C', PlaceCategory.realestate),
    _p('Zahnarzt D', PlaceCategory.dentist),
    _p('Sprachschule E', PlaceCategory.language),
  ];

  test('a chosen category shows only rows of that category', () {
    for (final c in PlaceCategory.values) {
      expect(filterPlaces(all, category: c).every((p) => p.category == c), isTrue);
    }
    expect(filterPlaces(all, category: PlaceCategory.hair).length, 2);
    expect(filterPlaces(all, category: PlaceCategory.realestate).single.name, 'Immobilien C');
    expect(filterPlaces(all).length, all.length);
    // even a search word of another category does not pull rows in
    expect(filterPlaces(all, category: PlaceCategory.hair, query: 'Zahnarzt'), isEmpty);
  });

  test('translator / unverified hits only in all and language', () {
    expect(showTranslatorHits(null, 'ترجمة'), isTrue);
    expect(showTranslatorHits(PlaceCategory.language, 'ترجمة'), isTrue);
    expect(showTranslatorHits(PlaceCategory.hair, 'ترجمة'), isFalse);
    expect(showTranslatorHits(PlaceCategory.realestate, 'friseur'), isFalse);
    expect(showTranslatorHits(null, 'a'), isFalse);
  });
}
