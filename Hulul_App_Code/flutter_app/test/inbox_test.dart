import 'package:flutter_test/flutter_test.dart';
import 'package:hulul/features/notifications/inbox.dart';
import 'package:hulul/features/providers/data/provider_application.dart';
import 'package:hulul/features/requests/data/service_request.dart';

void main() {
  test('inbox: office answers + status lines, never staff notes; newest first; unseen count', () {
    final r = ServiceRequest(
      id: 'r',
      kind: RequestKind.letter,
      title: 'JC',
      details: '',
      urgent: false,
      createdAt: DateTime(2026, 11, 23, 9),
      entries: [
        RequestEntry(id: '1', at: DateTime(2026, 11, 23, 10), by: EntryBy.note, text: 'secret'),
        RequestEntry(
            id: '2',
            at: DateTime(2026, 11, 23, 11),
            by: EntryBy.status,
            status: RequestStatus.working),
        RequestEntry(id: '3', at: DateTime(2026, 11, 23, 12), by: EntryBy.office, text: 'ok'),
        RequestEntry(id: '4', at: DateTime(2026, 11, 23, 13), by: EntryBy.client, text: 'thx'),
      ],
    );
    final app = ProviderApplication(
      kind: ProviderKind.translator,
      name: 'Ali Hassan',
      languages: const ['ar'],
      plz: '04315',
      phone: '',
      about: '',
      createdAt: DateTime(2026, 11, 22),
      status: ApplicationStatus.approved,
      decidedAt: DateTime(2026, 11, 23, 14),
    );
    final items = inboxItems([r], app);
    // Round 19 (owner): a plain office message is NOT a bell item.
    expect(items.map((i) => i.kind), [InboxKind.provider, InboxKind.status]);
    expect(items.any((i) => i.title == 'secret'), isFalse);
    expect(unseenCount(items, null), 2);
    expect(unseenCount(items, DateTime(2026, 11, 23, 11, 30)), 1);
  });
}
