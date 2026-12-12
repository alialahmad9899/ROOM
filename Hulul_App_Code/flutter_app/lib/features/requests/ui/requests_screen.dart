import 'package:hulul/core/app_flavor.dart';
import '../../../core/router/app_router.dart' show SettingsIconButton;
import '../../notifications/inbox.dart' show inboxSeenProvider;
import '../../interpret/ui/interpret_screen.dart' show InterpretCard;
import '../../interpret/data/interpret_request.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/design/hulul_design.dart';
import '../../../core/widgets/state_views.dart';
import '../../../core/widgets/choice_pill.dart';
import '../../../l10n/app_localizations.dart';
import '../../arrange/data/appointment_request.dart';
import '../../arrange/data/arrange_repository.dart';
import '../../arrange/ui/arrange_labels.dart';
import '../../consult/ui/consult_labels.dart' show euro;
import '../../documents/data/attachments_repository.dart';
import '../../documents/ui/attachments_widgets.dart';
import '../data/requests_repository.dart';
import '../data/service_request.dart';
import '../domain/request_rules.dart';
import 'new_messages_strip.dart';
import 'request_widgets.dart';

/// "طلباتي" (client) / "الطلبات" (office), round 11 (owner 2026-12-02):
/// one list of request files. The office gets filters by state and topic
/// and a name search, and never creates requests itself.
class RequestsScreen extends ConsumerStatefulWidget {
  const RequestsScreen({super.key, this.filter});

  /// Office: 'received' | 'working' | 'done'.
  final String? filter;

  @override
  ConsumerState<RequestsScreen> createState() => _RequestsScreenState();
}

class _RequestsScreenState extends ConsumerState<RequestsScreen> {
  late RequestFilter? _chosen = RequestFilter.values.asNameMap()[widget.filter];
  String _q = '';

  @override
  void initState() {
    super.initState();
    // Opening the list = the client has seen the office news.
    Future.microtask(() {
      if (mounted && !_office) ref.read(inboxSeenProvider.notifier).markSeen(DateTime.now());
    });
  }

  bool get _office => isAdminApp || ref.read(officeTestModeProvider);

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final office = isAdminApp || ref.watch(officeTestModeProvider);
    final requests = ref.watch(requestsProvider);
    final canvas = office ? HululDesign.officeCanvas : HululDesign.clientCanvas;
    final ink = office ? HululDesign.officeInk : HululDesign.clientInk;
    return Scaffold(
      backgroundColor: canvas,
      appBar: AppBar(
        backgroundColor: canvas,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: Text(
          office ? t.navRequestsOffice : t.navRequests,
          style: TextStyle(color: ink, fontWeight: FontWeight.w800),
        ),
        actions: [if (isAdminApp) const SettingsIconButton()],
      ),
      floatingActionButton: office
          ? null
          : FloatingActionButton.extended(
              key: const Key('req-new-fab'),
              backgroundColor: HululDesign.clientPrimary,
              foregroundColor: Colors.white,
              onPressed: () => context.push('/new-request'),
              icon: const Icon(Icons.add),
              label: Text(t.newRequest, style: const TextStyle(fontWeight: FontWeight.w800)),
            ),
      body: requests.when(
        loading: () => const LoadingView(),
        error: (_, _) => ErrorView(onRetry: () => ref.invalidate(requestsProvider)),
        data: (list) => office ? _officeList(t, list) : _clientList(t, list),
      ),
    );
  }

  Widget _clientList(AppLocalizations t, List<ServiceRequest> all) {
    // Round 18: what the client deleted is gone from his list.
    final list = [for (final r in all) if (!r.deleted) r];
    final interpret = [for (final r in ref.watch(interpretProvider)) if (r.mine) r];
    if (list.isEmpty && interpret.isEmpty) return const _StartView();
    final h = Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700);
    // Round 18 (owner): a new message moves its request to the top; what
    // the office asks of the client (papers, price, Vollmacht) stays above all.
    final sorted = newMessagesFirst(sortRequests(list), office: false, seen: ref.watch(requestSeenProvider));
    final todo = [for (final r in sorted) if (needsClient(r, onFile: vollmachtOnFile(list, r))) r];
    // Round 18 (point 1): pull down to reload; the last card always clears
    // the "طلب جديد" button.
    return RefreshIndicator(
      onRefresh: () async => ref.invalidate(requestsProvider),
      child: ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(AppSpace.m, AppSpace.m, AppSpace.m, 104),
      children: [
        const LocalNote(),
        // Round 19 (owner): which request got a new message, on top.
        NewMessagesStrip(requests: list, office: false),
        if (todo.isNotEmpty) ...[
          Text(t.needsYouTitle, style: h?.copyWith(color: AppColors.error)),
          const SizedBox(height: 8),
          for (final r in todo) ...[RequestCard(request: r), const SizedBox(height: 10)],
          const SizedBox(height: 8),
        ],
        if (list.isNotEmpty) ...[
          Text(t.myRequests, style: h),
          const SizedBox(height: 10),
          _AgencyFolders(requests: list, seen: ref.watch(requestSeenProvider)),
          for (final r in sorted)
            if (!todo.contains(r)) ...[const SizedBox(height: 10), RequestCard(request: r)],
        ],
        if (interpret.isNotEmpty) ...[
          const SizedBox(height: 16),
          Text(t.myInterpret, style: h),
          for (final r in interpret) ...[const SizedBox(height: 10), InterpretCard(request: r)],
        ],
      ],
    ),
    );
  }

  Widget _officeList(AppLocalizations t, List<ServiceRequest> list) {
    final q = _q.trim().toLowerCase();
    // New requests come first: open "new" while there is something new.
    final f0 = _chosen ??
        (list.any((r) => matchesFilter(r, RequestFilter.received))
            ? RequestFilter.received
            : RequestFilter.working);
    final shown = [
      // Round 18: a client's new message moves his request to the top.
      for (final r in newMessagesFirst(sortRequests(list), office: true, seen: ref.watch(requestSeenProvider)))
        // A typed name searches everything; search by name only, no topic
        // filter (owner 2026-12-06).
        if ((q.isNotEmpty || matchesFilter(r, f0)) && (q.isEmpty || r.clientName.toLowerCase().contains(q)))
          r
    ];
    final interpret = [
      for (final r in ref.watch(interpretProvider))
        if (r.status == InterpretStatus.searching) r
    ];
    return RefreshIndicator(
      onRefresh: () async => ref.invalidate(requestsProvider),
      child: ListView(
        padding: const EdgeInsets.all(AppSpace.m),
        children: [
          // Round 19 (owner): new client messages in ANY tab, on top.
          NewMessagesStrip(requests: list, office: true),
          TextField(
            key: const Key('req-search'),
            decoration: InputDecoration(prefixIcon: const Icon(Icons.search), hintText: t.reqSearchName),
            onChanged: (v) => setState(() => _q = v),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final f in RequestFilter.values)
                ChoicePill(
                  key: ValueKey('rf-${f.name}'),
                  label: switch (f) {
                    RequestFilter.received => t.rfNew,
                    RequestFilter.working => t.rfWorking,
                    RequestFilter.done => t.rfDone,
                  },
                  selected: f0 == f,
                  onTap: () => setState(() => _chosen = f),
                ),
            ],
          ),
          const SizedBox(height: 12),
          if (shown.isEmpty)
            Padding(
              padding: const EdgeInsets.all(24),
              child: Text(t.officeQueueEmpty,
                  textAlign: TextAlign.center, style: const TextStyle(color: AppColors.muted)),
            ),
          for (final r in shown) ...[RequestCard(request: r), const SizedBox(height: 10)],
          if (interpret.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(t.myInterpret, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: AppText.l)),
            for (final r in interpret) ...[const SizedBox(height: 10), InterpretCard(request: r)],
          ],
        ],
      ),
    );
  }
}

/// One folder per office the client has requests with (owner 2026-11-23:
/// sorted like Jobcenter, Familienkasse, residence ...). Tap = case file.
class _AgencyFolders extends StatelessWidget {
  const _AgencyFolders({required this.requests, this.seen = const {}});

  final List<ServiceRequest> requests;
  final Map<String, DateTime> seen;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final counts = <Agency, int>{};
    for (final request in requests) {
      counts[request.agency] = (counts[request.agency] ?? 0) + 1;
    }
    final agencies = [
      for (final agency in Agency.values)
        if (counts.containsKey(agency)) agency,
    ];

    return SizedBox(
      height: 104,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: agencies.length,
        separatorBuilder: (_, _) => const SizedBox(width: 10),
        itemBuilder: (context, index) {
          final agency = agencies[index];
          final unread = requests.any(
            (request) =>
                request.agency == agency &&
                hasNewMessage(
                  request,
                  office: false,
                  onPhone: seen[request.id],
                ),
          );
          return SizedBox(
            width: 142,
            child: HululPanel(
              key: ValueKey('folder-${agency.name}'),
            padding: const EdgeInsets.all(12),
            color: unread
                ? const Color(0xFFE4EEE7)
                : HululDesign.clientSurface,
            borderColor: unread
                ? HululDesign.clientPrimary
                : HululDesign.clientLine,
            onTap: () => context.push('/case/${agency.name}'),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      agencyIcon(agency),
                      color: HululDesign.clientPrimary,
                      size: 20,
                    ),
                    const Spacer(),
                    HululStatusTag(
                      label: '${counts[agency]}',
                      foreground: HululDesign.clientPrimary,
                      background: const Color(0xFFDDE9DE),
                    ),
                  ],
                ),
                const Spacer(),
                Text(
                  agencyLabel(t, agency),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: HululDesign.clientInk,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    height: 1.3,
                  ),
                ),
                if (unread) ...[
                  const SizedBox(height: 3),
                  const Text(
                    '●',
                    style: TextStyle(
                      color: HululDesign.clientAccent,
                      fontSize: 8,
                    ),
                  ),
                ],
              ],
            ),
          ),
          );
        },
      ),
    );
  }
}


class RequestCard extends ConsumerWidget {
  const RequestCard({super.key, required this.request});

  final ServiceRequest request;

  String _turnLabel(AppLocalizations t, Turn turn, bool office) => switch (turn) {
        Turn.fresh => office ? t.turnNewOffice : t.turnNewClient,
        Turn.working => office ? t.turnWorkOffice : t.turnWorkClient,
        Turn.client => office ? t.turnClientOffice : t.needsYouTag,
        Turn.done => office ? t.turnDoneOffice : t.turnDoneClient,
      };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final office = isAdminApp || ref.watch(officeTestModeProvider);
    final t = AppLocalizations.of(context);
    final r = request;
    final seen = ref.watch(requestSeenProvider)[r.id];
    final unread = unreadCount(r, office: office, onPhone: seen);
    final newMessage = hasNewMessage(r, office: office, onPhone: seen);
    final allRequests =
        ref.watch(requestsProvider).value ?? const <ServiceRequest>[];
    final onFile = vollmachtOnFile(allRequests, r);
    final ink = office ? HululDesign.officeInk : HululDesign.clientInk;
    final muted = office ? HululDesign.officeMuted : HululDesign.clientMuted;
    final primary = office ? HululDesign.officePrimary : HululDesign.clientPrimary;
    final raised = office ? HululDesign.officeRaised : HululDesign.clientRaised;
    final line = office ? HululDesign.officeLine : HululDesign.clientLine;
    final done = r.status == RequestStatus.done;
    final turn = turnOf(r, onFile: onFile);

    return HululPanel(
      key: ValueKey('request-card-${r.id}'),
      padding: EdgeInsets.zero,
      color: office ? HululDesign.officeSurface : HululDesign.clientSurface,
      borderColor: newMessage ? primary : line,
      radius: HululDesign.radiusLarge,
      child: InkWell(
        onTap: () => context.push('/request/${r.id}'),
        borderRadius: BorderRadius.circular(HululDesign.radiusLarge),
        child: Padding(
          padding: const EdgeInsets.all(15),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 43,
                    height: 43,
                    decoration: BoxDecoration(
                      color: raised,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    alignment: Alignment.center,
                    child: Icon(kindIcon(r.kind), color: primary, size: 22),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          r.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 15,
                            height: 1.35,
                            fontWeight: FontWeight.w800,
                            color: ink,
                          ),
                        ),
                        if (r.clientName.isNotEmpty) ...[
                          const SizedBox(height: 5),
                          InkWell(
                            key: const Key('request-client-link'),
                            onTap: office && r.clientId != null
                                ? () => context.push('/client/${r.clientId}')
                                : null,
                            borderRadius: BorderRadius.circular(6),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                vertical: 2,
                                horizontal: 2,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.person_outline_rounded,
                                    size: 15,
                                    color: muted,
                                  ),
                                  const SizedBox(width: 5),
                                  Flexible(
                                    child: Text(
                                      r.clientCity.isEmpty
                                          ? r.clientName
                                          : '${r.clientName} · ${r.clientCity}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: office ? primary : muted,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        decoration: office && r.clientId != null
                                            ? TextDecoration.underline
                                            : null,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (unread > 0) ...[
                    const SizedBox(width: 7),
                    Container(
                      key: ValueKey('unread-bubble-${r.id}'),
                      constraints: const BoxConstraints(
                        minWidth: 25,
                        minHeight: 25,
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 7),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: primary,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        '$unread',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: 11,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 13),
              Wrap(
                spacing: 6,
                runSpacing: 7,
                children: [
                  HululStatusTag(
                    label: agencyLabel(t, r.agency),
                    foreground: primary,
                    background: raised,
                  ),
                  HululStatusTag(
                    label: kindLabel(t, r.kind),
                    foreground: muted,
                    background: raised,
                  ),
                  HululStatusTag(
                    label: _turnLabel(t, turn, office),
                    foreground: switch (turn) {
                      Turn.done => office
                          ? HululDesign.officeSuccess
                          : HululDesign.clientSuccess,
                      Turn.client when !office => HululDesign.clientWarning,
                      Turn.fresh => office
                          ? HululDesign.officeWarning
                          : HululDesign.clientPrimary,
                      _ => primary,
                    },
                    background: switch (turn) {
                      Turn.done => office
                          ? HululDesign.officeSuccessBg
                          : HululDesign.clientSuccessBg,
                      Turn.client when !office => HululDesign.clientWarningBg,
                      Turn.fresh => office
                          ? HululDesign.officeWarningBg
                          : HululDesign.clientRaised,
                      _ => raised,
                    },
                  ),
                  if (r.urgent)
                    HululStatusTag(
                      label: t.urgentTag,
                      foreground: office
                          ? HululDesign.officeWarning
                          : HululDesign.clientWarning,
                      background: office
                          ? HululDesign.officeWarningBg
                          : HululDesign.clientWarningBg,
                    ),
                  if (newMessage)
                    HululStatusTag(
                      key: ValueKey('new-msg-${r.id}'),
                      label: t.newMessage,
                      foreground: primary,
                      background: raised,
                    ),
                  if (office && r.deleted)
                    HululStatusTag(
                      key: ValueKey('deleted-${r.id}'),
                      label: t.reqDeletedByClient,
                      foreground: const Color(0xFFB64D43),
                      background: const Color(0xFFF7E6E2),
                    ),
                  DeadlineChip(deadline: r.deadline, now: DateTime.now()),
                ],
              ),
              const SizedBox(height: 13),
              Divider(height: 1, color: line),
              const SizedBox(height: 11),
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  HululStatusTag(
                    label: done ? t.reqDoneShort : t.reqOpen,
                    foreground: done
                        ? (office
                            ? HululDesign.officeSuccess
                            : HululDesign.clientSuccess)
                        : (office
                            ? HululDesign.officeWarning
                            : HululDesign.clientWarning),
                    background: done
                        ? (office
                            ? HululDesign.officeSuccessBg
                            : HululDesign.clientSuccessBg)
                        : (office
                            ? HululDesign.officeWarningBg
                            : HululDesign.clientWarningBg),
                  ),
                  const Spacer(),
                  if (!done &&
                      r.clientEntries.every(
                        (entry) => entry.by != EntryBy.office,
                      ))
                    Flexible(
                      child: Text(
                        t.replyBy(
                          formatDate(
                            context,
                            replyPromise(r.createdAt, urgent: r.urgent),
                            time: true,
                          ),
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.end,
                        style: TextStyle(
                          fontSize: 10,
                          color: muted,
                          height: 1.35,
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}


class ArrangeCard extends ConsumerWidget {
  const ArrangeCard({super.key, required this.request, this.office = false, bool? showUpload})
      : showUpload = showUpload ?? !office;

  /// The client's "send the referral" button.
  final bool showUpload;

  final AppointmentRequest request;

  /// On the office board: whole text and the time windows, no client buttons.
  final bool office;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final a = request;
    final waiting = a.status == ArrangeStatus.waitingForDocuments;
    final what = [
      categoryLabel(t, a.category),
      if (a.specialty != null) specialtyLabel(t, a.specialty!),
    ].join(' · ');
    return AppCard(
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            color: AppColors.softBlue,
            borderRadius: BorderRadius.circular(AppRadius.tile),
            border: Border.all(color: AppColors.line),
          ),
          child: Icon(categoryIcon(a.category), color: AppColors.primary, size: 22),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(
                  child: Text(what, style: const TextStyle(fontWeight: FontWeight.w700))),
              if (a.urgency == ArrangeUrgency.urgent)
                Pill(text: t.urgentTag, bg: AppColors.errorSoft, fg: AppColors.error),
            ]),
            if (a.wishedPlace.isNotEmpty)
              Text(a.wishedPlace,
                  textDirection: TextDirection.ltr,
                  style: const TextStyle(fontSize: AppText.s, fontWeight: FontWeight.w600)),
            Text([a.city, if (a.plz.isNotEmpty) a.plz].join(' '),
                style: const TextStyle(color: AppColors.muted, fontSize: AppText.s)),
            Text(a.reason,
                maxLines: office ? null : 2,
                overflow: office ? null : TextOverflow.ellipsis,
                style: const TextStyle(fontSize: AppText.s)),
            if (office && a.windows.isNotEmpty)
              Text(a.windows.map((w) => windowLabel(t, w)).join('، '),
                  style: const TextStyle(fontSize: AppText.s, color: AppColors.muted)),
            const SizedBox(height: 6),
            Wrap(spacing: 8, runSpacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: [
              Pill(
                text: arrangeStatusLabel(t, a.status),
                bg: waiting ? AppColors.warningSoft : AppColors.softBlue,
                fg: waiting ? AppColors.warning : AppColors.primaryStrong,
                icon: waiting ? Icons.description_outlined : Icons.search,
              ),
              Text(a.feeEuro == 0 ? t.inPlan : t.arrFeeOnSuccess(euro(context, a.feeEuro)),
                  style: const TextStyle(fontSize: AppText.s, color: AppColors.muted)),
            ]),
            if (waiting && showUpload) ...[
              const SizedBox(height: 8),
              OutlinedButton.icon(
                key: ValueKey('ref-upload-${a.id}'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primaryStrong,
                  side: const BorderSide(color: AppColors.line),
                ),
                icon: const Icon(Icons.upload_file),
                label: Text(t.refUpload),
                onPressed: () => _upload(context, ref),
              ),
            ],
            if (a.referralFile != null) ...[
              const SizedBox(height: 8),
              AttachmentsList(files: [a.referralFile!]),
            ],
          ]),
        ),
      ]),
    );
  }

  Future<void> _upload(BuildContext context, WidgetRef ref) async {
    final t = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final files = await pickAttachments(context, alreadyPicked: 0, single: true);
    if (files.isEmpty) return;
    try {
      await ref.read(arrangeProvider.notifier).uploadReferral(request.id, files.first);
      messenger.showSnackBar(SnackBar(content: Text(t.refUploaded)));
    } on StorageFullException {
      messenger.showSnackBar(SnackBar(content: Text(t.attStorageFull)));
    }
  }
}


/// Whose move it is, in the same words in both apps (round 13).
class TurnPill extends StatelessWidget {
  const TurnPill({super.key, required this.turn, required this.office});
  final Turn turn;
  final bool office;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return switch (turn) {
      Turn.fresh => Pill(
          text: office ? t.turnNewOffice : t.turnNewClient,
          bg: office ? AppColors.errorSoft : AppColors.softBlue,
          fg: office ? AppColors.error : AppColors.primaryStrong),
      Turn.working => Pill(
          text: office ? t.turnWorkOffice : t.turnWorkClient,
          bg: AppColors.softBlue,
          fg: AppColors.primaryStrong),
      Turn.client => office
          ? Pill(text: t.turnClientOffice, bg: AppColors.softBlue, fg: AppColors.primaryStrong)
          : Pill(text: t.needsYouTag, bg: AppColors.errorSoft, fg: AppColors.error, icon: Icons.priority_high),
      Turn.done => Pill(
          text: office ? t.turnDoneOffice : t.turnDoneClient, bg: AppColors.okSoft, fg: AppColors.ok),
    };
  }
}

/// Empty طلباتي (owner 2026-11-25 "stronger screens"): instead of a lone
/// icon, three clear ways to start, same look as the home.
class _StartView extends StatelessWidget {
  const _StartView();

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return ListView(
      padding: const EdgeInsetsDirectional.fromSTEB(18, 24, 18, 112),
      children: [
        HululPanel(
          color: HululDesign.clientPrimaryDeep,
          borderColor: HululDesign.clientPrimaryDeep,
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.folder_open_rounded,
                size: 30,
                color: Color(0xFFD7E6DC),
              ),
              const SizedBox(height: 14),
              Text(
                t.reqStartTitle,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 21,
                  fontWeight: FontWeight.w800,
                  height: 1.3,
                ),
              ),
              const SizedBox(height: 7),
              Text(
                t.reqStartSub,
                style: const TextStyle(
                  color: Color(0xFFE1EBE4),
                  fontSize: 13,
                  height: 1.5,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),
        HululSectionHeading(
          title: t.homeAllServices,
          color: HululDesign.clientInk,
        ),
        _StartCard(
          key: const Key('req-start-letter'),
          icon: Icons.document_scanner_outlined,
          title: t.homeHeroTitle,
          sub: t.homeHeroSub,
          onTap: () => context.push('/new-request?start=scan'),
        ),
        const SizedBox(height: 10),
        _StartCard(
          key: const Key('req-start-consult'),
          icon: Icons.support_agent,
          title: t.homeConsultTitle,
          sub: t.consultSub,
          onTap: () => context.push('/consult'),
        ),
      ],
    );
  }
}

class _StartCard extends StatelessWidget {
  const _StartCard({
    super.key,
    required this.icon,
    required this.title,
    required this.sub,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String sub;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => HululPanel(
        onTap: onTap,
        padding: const EdgeInsetsDirectional.fromSTEB(14, 14, 14, 14),
        child: Row(
          children: [
            Container(
              width: 47,
              height: 47,
              decoration: BoxDecoration(
                color: HululDesign.clientRaised,
                borderRadius: BorderRadius.circular(13),
              ),
              alignment: Alignment.center,
              child: Icon(
                icon,
                color: HululDesign.clientPrimary,
                size: 24,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: HululDesign.clientInk,
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      height: 1.3,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    sub,
                    style: const TextStyle(
                      color: HululDesign.clientMuted,
                      fontSize: 12,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Directionality.of(context) == TextDirection.rtl
                  ? Icons.chevron_left
                  : Icons.chevron_right,
              color: HululDesign.clientMuted,
            ),
          ],
        ),
      );
}