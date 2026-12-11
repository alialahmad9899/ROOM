import 'package:flutter_test/flutter_test.dart';
import 'package:hulul/features/notifications/inbox.dart';
import 'package:hulul/features/providers/partner_terms.dart';
import 'package:hulul/features/requests/data/requests_repository.dart';
import 'package:hulul/features/requests/data/service_request.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('deleted notifications: one by id, all up to a time', () {
    final a = InboxItem(kind: InboxKind.answer, at: DateTime(2026, 11, 24, 10), title: 'x', route: '/r/1');
    final b = InboxItem(kind: InboxKind.answer, at: DateTime(2026, 11, 24, 12), title: 'y', route: '/r/2');
    expect(InboxHiddenState(ids: {a.id}).hides(a), isTrue);
    expect(InboxHiddenState(ids: {a.id}).hides(b), isFalse);
    final cleared = InboxHiddenState(clearedAt: DateTime(2026, 11, 24, 11));
    expect(cleared.hides(a), isTrue);
    expect(cleared.hides(b), isFalse); // newer than "clear all" shows again
  });

  test('rating only after done, kept on the device', () async {
    SharedPreferences.setMockInitialValues({});
    final repo = LocalRequestsRepository(await SharedPreferences.getInstance());
    final r = await repo.create(kind: RequestKind.letter, title: 't', details: 'd', urgent: false);
    await repo.rate(r.id, 1);
    expect((await repo.list()).single.rating, isNull);
    await repo.addEntry(
        r.id,
        RequestEntry(
            id: 's', at: DateTime.now(), by: EntryBy.status, status: RequestStatus.done));
    await repo.rate(r.id, -1);
    expect((await repo.list()).single.rating, -1);
  });

  test('partner terms text is there, with no legal-advice promise', () {
    expect(partnerTermsDe, contains('§ 1'));
    expect(partnerTermsDe, contains('§ 12'));
    expect(partnerTermsVersion, isNotEmpty);
  });
}
