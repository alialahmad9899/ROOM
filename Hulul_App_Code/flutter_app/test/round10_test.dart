import 'package:flutter_test/flutter_test.dart';
import 'package:hulul/core/account_gate.dart';
import 'package:hulul/features/directory/data/place.dart';
import 'package:hulul/features/requests/data/service_request.dart';
import 'package:hulul/features/requests/ui/lawyer_case_actions.dart';

/// Round 10 (owner 2026-12-01): lawyer case consent, specialties, gate.
void main() {
  ServiceRequest req({String details = '', List<RequestEntry> entries = const []}) => ServiceRequest(
        id: 'r1',
        kind: RequestKind.lawyerCase,
        title: 'x',
        details: details,
        urgent: false,
        createdAt: DateTime(2026, 12, 1),
        entries: entries,
      );

  test('lawyer case: papers only after the client consented', () {
    expect(hasLawyerConsent(req()), isFalse);
    expect(hasLawyerConsent(req(details: '$lawConsentMark ok (2026-12-01)')), isTrue);
    final byClient = RequestEntry(id: 'e1', at: DateTime(2026, 12, 2), by: EntryBy.client, text: '$lawConsentMark ok');
    expect(hasLawyerConsent(req(entries: [byClient])), isTrue);
    // The office cannot consent for the client.
    final byOffice = RequestEntry(id: 'e2', at: DateTime(2026, 12, 2), by: EntryBy.office, text: '$lawConsentMark ok');
    expect(hasLawyerConsent(req(entries: [byOffice])), isFalse);
  });

  test('doctor and lawyer specialties come from name and website', () {
    const kids = Place(
        id: '1', name: 'Kinderarztpraxis Dr. A', category: PlaceCategory.doctor, address: '', postcode: '', website: '');
    const family = Place(
        id: '2', name: 'Kanzlei B', category: PlaceCategory.lawyer, address: '', postcode: '',
        website: 'https://familienrecht-leipzig.de');
    expect(placeHasSpec(kids, 'kids'), isTrue);
    expect(placeHasSpec(kids, 'eyes'), isFalse);
    expect(placeHasSpec(family, 'family'), isTrue);
    expect(specsFor(PlaceCategory.tax), isNull);
  });

  test('a new account browses and writes without phone; booking asks for it', () {
    for (final p in ['/consult', '/arrange', '/interpret']) {
      expect(gateRedirect(Uri.parse(p), signedIn: true, profileComplete: true, hasPhone: false),
          startsWith('/signup'), reason: p);
    }
    for (final p in ['/chat', '/requests/new', '/wallet', '/clients']) {
      expect(gateRedirect(Uri.parse(p), signedIn: true, profileComplete: true, hasPhone: false), isNull,
          reason: p);
    }
    expect(gateRedirect(Uri.parse('/clients'), signedIn: false, profileComplete: null), startsWith('/login'));
  });
}
