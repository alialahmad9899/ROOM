import 'package:flutter_test/flutter_test.dart';
import 'package:hulul/features/office/domain/office_rules.dart';
import 'package:hulul/features/requests/data/service_request.dart';

ServiceRequest _r(String id, DateTime created,
        {bool urgent = false, List<RequestEntry> entries = const [], DateTime? deadline}) =>
    ServiceRequest(
        id: id,
        kind: RequestKind.letter,
        title: id,
        details: '',
        urgent: urgent,
        createdAt: created,
        deadline: deadline,
        entries: entries);

RequestEntry _e(EntryBy by, DateTime at) => RequestEntry(id: '$by$at', at: at, by: by, text: 'x');

void main() {
  // 2026-11-23 Monday.
  final now = DateTime(2026, 11, 25, 9);

  test('late = no office answer after the promised time', () {
    expect(isLate(_r('a', DateTime(2026, 11, 23, 9)), now), isTrue); // promise 24.11 18:00
    expect(isLate(_r('b', DateTime(2026, 11, 24, 9)), now), isFalse); // promise 25.11 18:00
    final answered = _r('c', DateTime(2026, 11, 23, 9),
        entries: [_e(EntryBy.office, DateTime(2026, 11, 23, 12))]);
    expect(isLate(answered, now), isFalse);
  });

  test('needs answer: client spoke last; staff notes do not count', () {
    final t = DateTime(2026, 11, 24);
    expect(needsAnswer(_r('a', t)), isTrue);
    expect(needsAnswer(_r('b', t, entries: [_e(EntryBy.office, t)])), isFalse);
    expect(
        needsAnswer(_r('c', t, entries: [_e(EntryBy.office, t), _e(EntryBy.client, t)])), isTrue);
    expect(needsAnswer(_r('d', t, entries: [_e(EntryBy.note, t)])), isTrue);
  });

  test('queue: late, then urgent, then deadline, then oldest', () {
    final q = workQueue([
      _r('normal-new', DateTime(2026, 11, 25, 8)),
      _r('urgent', DateTime(2026, 11, 25, 8, 30), urgent: true),
      _r('late', DateTime(2026, 11, 23, 9)),
      _r('deadline', DateTime(2026, 11, 25, 8, 45), deadline: DateTime(2026, 11, 28)),
      _r('answered', DateTime(2026, 11, 24),
          entries: [_e(EntryBy.office, DateTime(2026, 11, 24, 10))]),
    ], now);
    expect(q.map((r) => r.id), ['late', 'urgent', 'deadline', 'normal-new']);
    final c = officeCounts([...q], now);
    expect((c.toAnswer, c.late, c.urgent), (4, 1, 1));
  });
}
