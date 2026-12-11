import 'package:flutter_test/flutter_test.dart';
import 'package:hulul/features/requests/data/requests_repository.dart';
import 'package:hulul/features/requests/data/service_request.dart';
import 'package:hulul/features/requests/domain/request_rules.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('replyPromise', () {
    // 2026-11-23 is a Monday, 2026-11-27 a Friday.
    test('normal: end of next working day', () {
      expect(replyPromise(DateTime(2026, 11, 23, 9), urgent: false), DateTime(2026, 11, 24, 18));
      expect(replyPromise(DateTime(2026, 11, 27, 9), urgent: false), DateTime(2026, 11, 30, 18));
    });
    test('urgent before noon: same day 18:00', () {
      expect(replyPromise(DateTime(2026, 11, 23, 11, 59), urgent: true), DateTime(2026, 11, 23, 18));
    });
    test('urgent after noon or weekend: next working day 14:00', () {
      expect(replyPromise(DateTime(2026, 11, 23, 12), urgent: true), DateTime(2026, 11, 24, 14));
      expect(replyPromise(DateTime(2026, 11, 28, 9), urgent: true), DateTime(2026, 11, 30, 14));
    });
  });

  test('deadline levels', () {
    final now = DateTime(2026, 11, 23, 15);
    expect(deadlineLevel(null, now), DeadlineLevel.none);
    expect(deadlineLevel(DateTime(2026, 11, 22), now), DeadlineLevel.over);
    expect(deadlineLevel(DateTime(2026, 11, 23), now), DeadlineLevel.critical);
    expect(deadlineLevel(DateTime(2026, 11, 26), now), DeadlineLevel.critical);
    expect(deadlineLevel(DateTime(2026, 11, 30), now), DeadlineLevel.soon);
    expect(deadlineLevel(DateTime(2026, 12, 15), now), DeadlineLevel.ok);
  });

  test('local repository saves, reloads and sorts by deadline', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final repo = LocalRequestsRepository(prefs);
    await repo.create(kind: RequestKind.other, title: 'B', details: 'x', urgent: false);
    await repo.create(
        kind: RequestKind.letter, title: 'A', details: 'y', urgent: true,
        deadline: DateTime(2026, 12, 1));
    final again = await LocalRequestsRepository(prefs).list();
    expect(again.map((r) => r.title), ['A', 'B']);
    expect(again.first.urgent, isTrue);
    expect(again.first.status, RequestStatus.received);
  });

  test('thread: office reply, status step, staff note hidden from the client', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final repo = LocalRequestsRepository(prefs);
    final r = await repo.create(
        kind: RequestKind.letter, title: 'Jobcenter Brief', details: 'x', urgent: false,
        agency: Agency.jobcenter);
    final at = DateTime(2026, 11, 23, 10);
    await repo.addEntry(r.id, RequestEntry(id: '1', at: at, by: EntryBy.note, text: 'called JC'));
    await repo.addEntry(r.id,
        RequestEntry(id: '2', at: at, by: EntryBy.status, status: RequestStatus.working));
    await repo.addEntry(r.id, RequestEntry(id: '3', at: at, by: EntryBy.office, text: 'done'));
    final back = (await LocalRequestsRepository(prefs).list()).single;
    expect(back.agency, Agency.jobcenter);
    expect(back.status, RequestStatus.working);
    expect(back.entries.length, 3);
    expect(back.clientEntries.map((e) => e.id), ['2', '3']);
    expect(back.officeAnsweredLast, isTrue);
    await repo.addEntry(r.id, RequestEntry(id: '4', at: at, by: EntryBy.client, text: 'thanks'));
    expect((await repo.list()).single.officeAnsweredLast, isFalse);
  });

  test('old saved requests without agency or thread still load', () {
    final r = ServiceRequest.fromJson({
      'id': 'a', 'kind': 'letter', 'title': 'T', 'createdAt': '2026-11-20T10:00:00.000',
    });
    expect(r.agency, Agency.other);
    expect(r.entries, isEmpty);
  });
}
