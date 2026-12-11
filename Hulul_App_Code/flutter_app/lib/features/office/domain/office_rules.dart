import '../../requests/data/service_request.dart';
import '../../requests/domain/request_rules.dart';

/// Office work rules (staff view). Pure Dart so the server can use the same.

/// The office has answered at least once.
bool officeAnswered(ServiceRequest r) =>
    r.clientEntries.any((e) => e.by == EntryBy.office || e.by == EntryBy.offer);

/// Waiting for the office: open, and the client spoke last (or nobody yet).
bool needsAnswer(ServiceRequest r) {
  if (r.status == RequestStatus.done) return false;
  final talk = [for (final e in r.clientEntries) if (e.by != EntryBy.status) e];
  return talk.isEmpty || talk.last.by == EntryBy.client || talk.last.by == EntryBy.answer;
}

/// Promise broken: no office answer yet and the reply time has passed.
bool isLate(ServiceRequest r, DateTime now) =>
    r.status != RequestStatus.done &&
    !officeAnswered(r) &&
    now.isAfter(replyPromise(r.createdAt, urgent: r.urgent));

/// Work order for staff: late, then urgent, then nearest client deadline,
/// then oldest first (first come, first served).
List<ServiceRequest> workQueue(List<ServiceRequest> all, DateTime now) {
  final far = DateTime(9999);
  final open = [for (final r in all) if (needsAnswer(r)) r];
  int rank(ServiceRequest r) => isLate(r, now) ? 0 : (r.urgent ? 1 : 2);
  return open
    ..sort((a, b) {
      final byRank = rank(a) - rank(b);
      if (byRank != 0) return byRank;
      final byDeadline = (a.deadline ?? far).compareTo(b.deadline ?? far);
      if (byDeadline != 0) return byDeadline;
      return a.createdAt.compareTo(b.createdAt);
    });
}

class OfficeCounts {
  const OfficeCounts({
    required this.open,
    required this.late,
    required this.urgent,
    required this.toAnswer,
  });

  final int open;
  final int late;
  final int urgent;
  final int toAnswer;
}

OfficeCounts officeCounts(List<ServiceRequest> all, DateTime now) => OfficeCounts(
      open: all.where((r) => r.status != RequestStatus.done).length,
      late: all.where((r) => isLate(r, now)).length,
      urgent: all.where((r) => r.urgent && r.status != RequestStatus.done).length,
      toAnswer: all.where(needsAnswer).length,
    );
