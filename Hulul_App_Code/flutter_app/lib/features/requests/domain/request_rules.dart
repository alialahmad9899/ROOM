import '../data/service_request.dart';

/// Business rules for requests (from the approved prototype). Pure functions,
/// no Flutter, so the server can later apply the same rules.

DateTime _nextWorkingDay(DateTime d) {
  var n = DateTime(d.year, d.month, d.day + 1);
  while (n.weekday == DateTime.saturday || n.weekday == DateTime.sunday) {
    n = DateTime(n.year, n.month, n.day + 1);
  }
  return n;
}

bool _isWorkingDay(DateTime d) => d.weekday <= DateTime.friday;

/// When the office promises a first answer.
/// Normal: end of the next working day (18:00).
/// Urgent: same working day 18:00 if sent before 12:00, else next working day 14:00.
DateTime replyPromise(DateTime sent, {required bool urgent}) {
  if (urgent) {
    if (_isWorkingDay(sent) && sent.hour < 12) {
      return DateTime(sent.year, sent.month, sent.day, 18);
    }
    final n = _nextWorkingDay(sent);
    return DateTime(n.year, n.month, n.day, 14);
  }
  final n = _nextWorkingDay(sent);
  return DateTime(n.year, n.month, n.day, 18);
}

enum DeadlineLevel { none, ok, soon, critical, over }

/// Colour level of the client's own deadline: <=3 days red, <=7 yellow.
DeadlineLevel deadlineLevel(DateTime? deadline, DateTime now) {
  if (deadline == null) return DeadlineLevel.none;
  final days = daysLeft(deadline, now);
  if (days < 0) return DeadlineLevel.over;
  if (days <= 3) return DeadlineLevel.critical;
  if (days <= 7) return DeadlineLevel.soon;
  return DeadlineLevel.ok;
}

int daysLeft(DateTime deadline, DateTime now) =>
    DateTime(deadline.year, deadline.month, deadline.day)
        .difference(DateTime(now.year, now.month, now.day))
        .inDays;

/// Open requests first, nearest deadline first, then newest.
List<ServiceRequest> sortRequests(List<ServiceRequest> list) {
  final far = DateTime(9999);
  return [...list]..sort((a, b) {
      final doneA = a.status == RequestStatus.done ? 1 : 0;
      final doneB = b.status == RequestStatus.done ? 1 : 0;
      if (doneA != doneB) return doneA - doneB;
      final byDeadline = (a.deadline ?? far).compareTo(b.deadline ?? far);
      if (byDeadline != 0) return byDeadline;
      return b.createdAt.compareTo(a.createdAt);
    });
}

// ---- Round 11 (owner 2026-12-02): "مطلوب منك" ----------------------------

/// Office line that asks the client for papers: this mark, then one paper
/// per line. Plain text, so no server change is needed.
const papersMark = '[Unterlagen]';

/// The office asks for a power of attorney inside a request (round 13).
const vollmachtMark = '[Vollmacht]';

/// The office declined the request (round 16): this mark, then the reason.
/// Plain text + status done, so no server change is needed.
const rejectMark = '[Abgelehnt]';

/// A Vollmacht the client signed in the app (PDF name from VollmachtScreen),
/// or the client's "sent" line (it starts with [vollmachtMark]).
bool isVollmachtEntry(RequestEntry e) =>
    e.by == EntryBy.client &&
    (e.text.startsWith(vollmachtMark) || e.files.any((f) => f.name.startsWith('Vollmacht_')));

/// Owner 2026-12-07: ONE general Vollmacht for all services. It is on file
/// once the same client signed it in any request (client app: all requests
/// are his; office app: same clientId).
bool vollmachtOnFile(Iterable<ServiceRequest> all, ServiceRequest r) => all.any((x) =>
    x.clientId == r.clientId && x.entries.any(isVollmachtEntry));

/// When the client said yes to the price (paid online, or "I pay at the
/// office"), or null.
DateTime? offerAcceptedAt(ServiceRequest r) {
  RequestEntry? offer;
  for (final e in r.entries) {
    if (e.by == EntryBy.offer) offer = e;
  }
  if (offer == null) return null;
  if (offer.paidAt != null) return offer.paidAt;
  final a = r.answerTo(offer);
  return a?.answer == OfferAnswer.office ? a!.at : null;
}

/// The office asked for the Vollmacht, or (owner 2026-12-07) the client
/// accepted/paid the price and no general Vollmacht is on file yet: "بس
/// يدفع منبلش" -> right after paying the app asks for the Vollmacht.
/// [onFile] = [vollmachtOnFile] over all requests of this client.
bool vollmachtPending(ServiceRequest r, {bool onFile = false}) {
  if (r.status == RequestStatus.done) return false;
  DateTime? asked;
  for (final e in r.entries) {
    if (e.by == EntryBy.office && e.text.startsWith(vollmachtMark)) asked = e.at;
  }
  if (asked != null) {
    return !r.entries.any((e) => e.by == EntryBy.client && !e.at.isBefore(asked!));
  }
  if (onFile || r.entries.any(isVollmachtEntry)) return false;
  return offerAcceptedAt(r) != null;
}

/// A line as people read it (without the app's marks).
String withoutMarks(String text) =>
    text.replaceFirst(papersMark, '').replaceFirst(vollmachtMark, '').replaceFirst(rejectMark, '').trim();

/// The office's latest papers request in this request, or null.
RequestEntry? lastPapersAsk(ServiceRequest r) {
  RequestEntry? last;
  for (final e in r.entries) {
    if (e.by == EntryBy.office && e.text.startsWith(papersMark)) last = e;
  }
  return last;
}

/// The papers named in a papers request.
List<String> papersOf(RequestEntry e) => papersOfText(e.text);

List<String> papersOfText(String text) => [
      for (final l in text.substring(papersMark.length).split('\n'))
        if (l.trim().isNotEmpty) l.trim()
    ];

/// Papers asked and the client has not sent any file since.
bool papersPending(ServiceRequest r) {
  final ask = lastPapersAsk(r);
  if (ask == null || r.status == RequestStatus.done) return false;
  return !r.entries.any((e) => e.by == EntryBy.client && e.files.isNotEmpty && !e.at.isBefore(ask.at));
}

/// A price offer still waiting for the client's answer.
bool offerPending(ServiceRequest r) {
  RequestEntry? offer;
  for (final e in r.entries) {
    if (e.by == EntryBy.offer) offer = e;
  }
  if (offer == null || offer.paidAt != null || r.status == RequestStatus.done) return false;
  return !r.entries.any((e) => e.by == EntryBy.answer && !e.at.isBefore(offer!.at));
}

/// The client has something to do in this request.
bool needsClient(ServiceRequest r, {bool onFile = false}) =>
    papersPending(r) || offerPending(r) || vollmachtPending(r, onFile: onFile);

/// Whose move is it (round 13): the same four states in both apps.
enum Turn { fresh, working, client, done }

Turn turnOf(ServiceRequest r, {bool onFile = false}) {
  if (r.status == RequestStatus.done) return Turn.done;
  if (needsClient(r, onFile: onFile)) return Turn.client;
  if (r.status == RequestStatus.received && r.entries.every((e) => e.by != EntryBy.office)) {
    return Turn.fresh;
  }
  return Turn.working;
}

/// Office list filters: new · in work · done.
enum RequestFilter { received, working, done }

bool matchesFilter(ServiceRequest r, RequestFilter f) => switch (f) {
      RequestFilter.received => turnOf(r) == Turn.fresh,
      RequestFilter.working => turnOf(r) == Turn.working || turnOf(r) == Turn.client,
      RequestFilter.done => turnOf(r) == Turn.done,
    };

// ---- Round 18 (owner 2026-12-08) -----------------------------------------

/// 12: the client may delete a request while the office has not started it
/// (no office line, no step), or after he said "no" to the latest price.
/// Never after paying or "I pay at the office"; then the office cancels
/// with the refund rule. Same rules on the server (0038 client_delete_request).
bool canClientDelete(ServiceRequest r) {
  if (r.deleted) return false;
  final paid = r.entries.any((e) =>
      (e.by == EntryBy.offer && e.paidAt != null) ||
      (e.by == EntryBy.answer && (e.answer == OfferAnswer.online || e.answer == OfferAnswer.office)));
  if (paid) return false;
  RequestEntry? offer;
  for (final e in r.entries) {
    if (e.by == EntryBy.offer) offer = e;
  }
  if (offer != null) {
    return r.entries.any((e) => e.by == EntryBy.answer && e.answer == OfferAnswer.no && !e.at.isBefore(offer!.at));
  }
  return !r.entries.any((e) => e.by == EntryBy.office || e.by == EntryBy.status);
}

/// Lines the OTHER side wrote (what counts as "a new message" for me).
bool _fromOther(RequestEntry e, {required bool office}) => office
    ? (e.by == EntryBy.client || e.by == EntryBy.answer)
    : (e.by == EntryBy.office || e.by == EntryBy.offer);

DateTime? _later(DateTime? a, DateTime? b) => a == null ? b : (b == null || a.isAfter(b) ? a : b);

/// When I last opened it: the server's mark for my side or this phone's.
DateTime? seenByMe(ServiceRequest r, {required bool office, DateTime? onPhone}) =>
    _later(office ? r.officeSeenAt : r.clientSeenAt, onPhone);

/// Round 19: the newest line from the other side itself (for the
/// "رسالة جديدة" strip on top of the list), or null.
RequestEntry? lastLineFromOther(ServiceRequest r, {required bool office}) {
  RequestEntry? last;
  for (final e in r.entries) {
    if (_fromOther(e, office: office) && (last == null || !e.at.isBefore(last.at))) last = e;
  }
  return last;
}

/// Round 19 (owner): what deserves a line under the bell. Plain messages
/// do NOT (the client reads them inside the request, where "رسالة جديدة"
/// marks them); only what asks him to act or tells a decision: price,
/// papers wanted, Vollmacht wanted, request declined, status steps.
bool inboxWorthy(RequestEntry e) =>
    e.by == EntryBy.offer ||
    e.by == EntryBy.status ||
    (e.by == EntryBy.office &&
        (e.text.startsWith(papersMark) || e.text.startsWith(vollmachtMark) || e.text.startsWith(rejectMark)));

/// Round 19 (owner): the office opened the request = it is not "new" for
/// the office tab badge any more (status may still be "received").
bool officeUnopened(ServiceRequest r, {DateTime? onPhone}) =>
    !r.deleted && r.status == RequestStatus.received && seenByMe(r, office: true, onPhone: onPhone) == null;

/// Time of the newest line from the other side, or null.
DateTime? lastFromOther(ServiceRequest r, {required bool office}) {
  DateTime? last;
  for (final e in r.entries) {
    if (_fromOther(e, office: office)) last = _later(last, e.at);
  }
  return last;
}

/// 15: "رسالة جديدة" on THIS request: the other side wrote after I last
/// opened it. A brand-new request is not a message (the office has its
/// own "new" pill for it).
bool hasNewMessage(ServiceRequest r, {required bool office, DateTime? onPhone}) {
  if (r.deleted) return false;
  final last = lastFromOther(r, office: office);
  if (last == null) return false;
  final seen = seenByMe(r, office: office, onPhone: onPhone);
  return seen == null || last.isAfter(seen);
}

/// Round 20: how many lines from the other side I have not seen yet (the
/// number in the bubble on the request card, like a WhatsApp chat).
int unreadCount(ServiceRequest r, {required bool office, DateTime? onPhone}) {
  if (r.deleted) return 0;
  final seen = seenByMe(r, office: office, onPhone: onPhone);
  var n = 0;
  for (final e in r.entries) {
    if (_fromOther(e, office: office) && (seen == null || e.at.isAfter(seen))) n++;
  }
  return n;
}

/// Round 20: requests whose newest line from the other side is NEWER than
/// in [before] (live Realtime / 30 s reload while the app is open): the app
/// shows a short banner for each. A request that was not in [before] is a
/// new request, not a message. Empty when [before] is null (first load).
List<ServiceRequest> newMessageArrivals(List<ServiceRequest>? before, List<ServiceRequest> after,
    {required bool office, Map<String, DateTime> seen = const {}}) {
  if (before == null) return const [];
  final old = {for (final r in before) r.id: lastFromOther(r, office: office)};
  return [
    for (final r in after)
      if (old.containsKey(r.id) &&
          hasNewMessage(r, office: office, onPhone: seen[r.id]) &&
          (old[r.id] == null || lastFromOther(r, office: office)!.isAfter(old[r.id]!)))
        r
  ];
}

/// 3: blue ticks: the other side opened the request after this line.
bool lineRead(ServiceRequest r, RequestEntry e, {required bool office}) {
  final other = office ? r.clientSeenAt : r.officeSeenAt;
  return other != null && !other.isBefore(e.at);
}

/// 15: requests with a new message on top (newest message first), the rest
/// in the usual order ([sortRequests]).
List<ServiceRequest> newMessagesFirst(List<ServiceRequest> sorted,
    {required bool office, Map<String, DateTime> seen = const {}}) {
  final news = [
    for (final r in sorted)
      if (hasNewMessage(r, office: office, onPhone: seen[r.id])) r
  ]..sort((a, b) => lastFromOther(b, office: office)!.compareTo(lastFromOther(a, office: office)!));
  return [...news, for (final r in sorted) if (!news.contains(r)) r];
}

/// 5 (owner): the open request of this topic the new post could join: not
/// done, not deleted, a normal request (not a lawyer case), and no price
/// yet (a priced request stays as agreed). Newest first; null = none.
ServiceRequest? openSameTopic(List<ServiceRequest> all, Agency agency) {
  final open = [
    for (final r in all)
      if (r.agency == agency &&
          agency != Agency.other &&
          r.kind != RequestKind.lawyerCase &&
          r.status != RequestStatus.done &&
          !r.deleted &&
          !r.entries.any((e) => e.by == EntryBy.offer))
        r
  ]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  return open.firstOrNull;
}
