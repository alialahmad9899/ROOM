import 'package:hulul/core/app_flavor.dart';
import '../../../core/router/app_router.dart' show SettingsIconButton;
import '../../notifications/inbox.dart' show inboxSeenProvider;
import '../../interpret/ui/interpret_screen.dart' show InterpretCard;
import '../../interpret/data/interpret_request.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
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
    return Scaffold(
      appBar: AppBar(
        title: Text(office ? t.navRequestsOffice : t.navRequests),
        actions: [if (isAdminApp) const SettingsIconButton()],
      ),
      // Only clients start requests (owner 2026-12-02: the office must not).
      floatingActionButton: office
          ? null
          : FloatingActionButton.extended(
              key: const Key('req-new-fab'),
              onPressed: () => context.push('/new-request'),
              icon: const Icon(Icons.add),
              label: Text(t.newRequest, style: const TextStyle(fontWeight: FontWeight.w700)),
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
    for (final r in requests) {
      counts[r.agency] = (counts[r.agency] ?? 0) + 1;
    }
    final agencies = [for (final a in Agency.values) if (counts.containsKey(a)) a];
    return SizedBox(
      height: 92,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: agencies.length,
        separatorBuilder: (_, _) => const SizedBox(width: 10),
        itemBuilder: (context, i) {
          final a = agencies[i];
          final unread = requests.any((r) => r.agency == a && hasNewMessage(r, office: false, onPhone: seen[r.id]));
          return InkWell(
            key: ValueKey('folder-${a.name}'),
            borderRadius: BorderRadius.circular(AppRadius.card),
            onTap: () => context.push('/case/${a.name}'),
            child: Container(
              width: 128,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: unread ? AppColors.softBlue : AppColors.card,
                borderRadius: BorderRadius.circular(AppRadius.tile),
                border: Border.all(
                  color: unread ? AppColors.primary : AppColors.line,
                  width: unread ? 1.4 : 1,
                ),
                boxShadow: appShadow,
              ),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Icon(agencyIcon(a), color: AppColors.primary, size: 22),
                  const Spacer(),
                  Text('${counts[a]}',
                      style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.primaryStrong)),
                ]),
                const Spacer(),
                Text(agencyLabel(t, a),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: AppText.s, fontWeight: FontWeight.w600, height: 1.3)),
              ]),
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

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final office = isAdminApp || ref.watch(officeTestModeProvider);
    final t = AppLocalizations.of(context);
    final r = request;
    final seen = ref.watch(requestSeenProvider)[r.id];
    final unread = unreadCount(r, office: office, onPhone: seen);
    final newMessage = hasNewMessage(r, office: office, onPhone: seen);
    final allRequests = ref.watch(requestsProvider).value ?? const <ServiceRequest>[];
    final onFile = vollmachtOnFile(allRequests, r);

    return AppCard(
      padding: EdgeInsets.zero,
      child: InkWell(
        onTap: () => context.push('/request/${r.id}'),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: AppColors.softBlue,
                      borderRadius: BorderRadius.circular(AppRadius.tile),
                    ),
                    child: Icon(kindIcon(r.kind), color: AppColors.primary, size: 23),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          r.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: AppText.l,
                            height: 1.3,
                            fontWeight: FontWeight.w700,
                            color: AppColors.ink,
                          ),
                        ),
                        if (r.clientName.isNotEmpty) ...[
                          const SizedBox(height: 5),
                          InkWell(
                            key: const Key('request-client-link'),
                            onTap: office && r.clientId != null
                                ? () => context.push('/client/${r.clientId}')
                                : null,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.person_outline, size: 16, color: AppColors.muted),
                                const SizedBox(width: 5),
                                Flexible(
                                  child: Text(
                                    r.clientCity.isEmpty
                                        ? r.clientName
                                        : '${r.clientName} · ${r.clientCity}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: AppColors.primaryStrong,
                                      fontSize: AppText.s,
                                      fontWeight: FontWeight.w600,
                                      decoration: office && r.clientId != null
                                          ? TextDecoration.underline
                                          : null,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (unread > 0) ...[
                    const SizedBox(width: 8),
                    Container(
                      key: ValueKey('unread-bubble-${r.id}'),
                      constraints: const BoxConstraints(minWidth: 26, minHeight: 26),
                      padding: const EdgeInsets.symmetric(horizontal: 7),
                      alignment: Alignment.center,
                      decoration: const BoxDecoration(
                        color: AppColors.primary,
                        shape: BoxShape.circle,
                      ),
                      child: Text(
                        '$unread',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: AppText.xs,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 7,
                runSpacing: 7,
                children: [
                  Pill(
                    text: agencyLabel(t, r.agency),
                    bg: AppColors.softBlue,
                    fg: AppColors.primaryStrong,
                  ),
                  Pill(
                    text: kindLabel(t, r.kind),
                    bg: AppColors.surface,
                    fg: AppColors.muted,
                  ),
                  TurnPill(turn: turnOf(r, onFile: onFile), office: office),
                  if (r.urgent)
                    Pill(text: t.urgentTag, bg: AppColors.errorSoft, fg: AppColors.error),
                  if (newMessage)
                    Pill(
                      key: ValueKey('new-msg-${r.id}'),
                      text: t.newMessage,
                      bg: AppColors.softBlue,
                      fg: AppColors.primaryStrong,
                      icon: Icons.mark_chat_unread_outlined,
                    ),
                  if (office && r.deleted)
                    Pill(
                      key: ValueKey('deleted-${r.id}'),
                      text: t.reqDeletedByClient,
                      bg: AppColors.errorSoft,
                      fg: AppColors.error,
                      icon: Icons.delete_outline,
                    ),
                  DeadlineChip(deadline: r.deadline, now: DateTime.now()),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(child: StatusTracker(status: r.status)),
                  if (r.status != RequestStatus.done &&
                      r.clientEntries.every((e) => e.by != EntryBy.office))
                    Flexible(
                      child: Text(
                        t.replyBy(formatDate(
                          context,
                          replyPromise(r.createdAt, urgent: r.urgent),
                          time: true,
                        )),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.end,
                        style: const TextStyle(
                          fontSize: AppText.xs,
                          color: AppColors.muted,
                          height: 1.3,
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
      padding: const EdgeInsets.fromLTRB(AppSpace.m, 28, AppSpace.m, 110),
      children: [
        Center(
          child: Container(
            width: 72,
            height: 72,
            decoration: const BoxDecoration(color: AppColors.softBlue, shape: BoxShape.circle),
            child: const Icon(Icons.inbox_outlined, size: 34, color: AppColors.primary),
          ),
        ),
        const SizedBox(height: 14),
        Text(t.reqStartTitle,
            textAlign: TextAlign.center,
            style: const TextStyle(
                color: AppColors.ink, fontSize: AppText.xl, fontWeight: FontWeight.w800)),
        const SizedBox(height: 4),
        Text(t.reqStartSub,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.muted, fontSize: AppText.m)),
        const SizedBox(height: 20),
        _StartCard(
          key: const Key('req-start-letter'),
          icon: Icons.photo_camera_rounded,
          title: t.homeHeroTitle,
          sub: t.homeHeroSub,
          onTap: () => context.push('/new-request?start=scan'),
        ),
        const SizedBox(height: 12),
        _StartCard(
          key: const Key('req-start-consult'),
          icon: Icons.headset_mic_rounded,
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
  // Phase 5 (2026-11-26): same calm tile as the home (thin line, one colour).
  Widget build(BuildContext context) => Material(
          color: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.card),
            side: const BorderSide(color: AppColors.line),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(children: [
                Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    color: AppColors.softBlue,
                    borderRadius: BorderRadius.circular(AppRadius.tile),
                  ),
                  child: Icon(icon, color: AppColors.primary, size: 26),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(title,
                        style: const TextStyle(
                            color: AppColors.ink,
                            fontSize: AppText.l,
                            fontWeight: FontWeight.w800,
                            height: 1.3)),
                    const SizedBox(height: 2),
                    Text(sub,
                        style: const TextStyle(
                            color: AppColors.muted, fontSize: AppText.s, height: 1.4)),
                  ]),
                ),
                Icon(
                  Directionality.of(context) == TextDirection.rtl ? Icons.chevron_left : Icons.chevron_right,
                  color: AppColors.muted,
                ),
              ]),
            ),
          ),
      );
}
