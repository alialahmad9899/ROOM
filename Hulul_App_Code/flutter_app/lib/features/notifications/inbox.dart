import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';
import '../../l10n/app_localizations.dart';
import '../office/data/announcements.dart';
import '../providers/data/provider_application.dart';
import '../requests/data/requests_repository.dart';
import '../requests/data/service_request.dart';
import '../requests/domain/request_rules.dart';
import '../requests/ui/request_widgets.dart';
import '../settings/locale_controller.dart';

/// In-app notifications (bell on home): office answers, status steps and
/// the provider decision, newest first. Built from the data itself, so
/// nothing can get out of step. Push messages come with the server; their
/// text never names a paper or an office (privacy), only "new answer".
enum InboxKind { answer, status, provider, offer, papers, vollmacht, rejected, announcement }

class InboxItem {
  const InboxItem({
    required this.kind,
    required this.at,
    required this.title,
    required this.route,
    this.status,
    this.providerStatus,
  });

  final InboxKind kind;
  final DateTime at;

  /// Request title or provider name.
  final String title;
  final String route;
  final RequestStatus? status;
  final ApplicationStatus? providerStatus;

  /// Stable id for "delete" (same item = same route + time).
  String get id => '$route@${at.toUtc().toIso8601String()}';
}

List<InboxItem> inboxItems(List<ServiceRequest> requests, ProviderApplication? app,
    {List<Announcement> news = const []}) {
  final out = <InboxItem>[
    // Round 19: office news for everybody.
    for (final a in news)
      InboxItem(kind: InboxKind.announcement, at: a.createdAt, title: a.title, route: '/news'),
    for (final r in requests)
      for (final e in r.clientEntries)
        // Round 19 (owner): not every message; see [inboxWorthy].
        if (!r.deleted && inboxWorthy(e))
          InboxItem(
            kind: switch (e.by) {
              EntryBy.status => InboxKind.status,
              EntryBy.offer => InboxKind.offer,
              _ when e.text.startsWith(papersMark) => InboxKind.papers,
              _ when e.text.startsWith(vollmachtMark) => InboxKind.vollmacht,
              _ when e.text.startsWith(rejectMark) => InboxKind.rejected,
              _ => InboxKind.answer,
            },
            at: e.at,
            title: r.title,
            route: '/request/${r.id}',
            status: e.status,
          ),
    if (app != null && app.decidedAt != null && app.status != ApplicationStatus.pending)
      InboxItem(
        kind: InboxKind.provider,
        at: app.decidedAt!,
        title: app.name,
        route: '/provider',
        providerStatus: app.status,
      ),
  ];
  return out..sort((a, b) => b.at.compareTo(a.at));
}

int unseenCount(List<InboxItem> items, DateTime? seen) =>
    seen == null ? items.length : items.where((i) => i.at.isAfter(seen)).length;

final inboxProvider = Provider<List<InboxItem>>((ref) {
  final hidden = ref.watch(inboxHiddenProvider);
  return [
    for (final it in inboxItems(
        ref.watch(requestsProvider).value ?? const [], ref.watch(providerApplicationProvider),
        news: ref.watch(announcementsProvider).value ?? const []))
      if (!hidden.hides(it)) it,
  ];
});

/// Deleted notifications (owner 2026-11-24): one by one (ids) or all up to
/// a time. Only hides them on this phone; the request itself stays.
class InboxHiddenState {
  const InboxHiddenState({this.clearedAt, this.ids = const {}});
  final DateTime? clearedAt;
  final Set<String> ids;

  bool hides(InboxItem it) =>
      ids.contains(it.id) || (clearedAt != null && !it.at.isAfter(clearedAt!));
}

final inboxHiddenProvider =
    NotifierProvider<InboxHidden, InboxHiddenState>(InboxHidden.new);

class InboxHidden extends Notifier<InboxHiddenState> {
  static const _ids = 'inbox_hidden_ids_v1';
  static const _cleared = 'inbox_cleared_v1';

  @override
  InboxHiddenState build() {
    final p = ref.watch(sharedPreferencesProvider);
    final c = p.getString(_cleared);
    return InboxHiddenState(
      clearedAt: c == null ? null : DateTime.tryParse(c),
      ids: {...?p.getStringList(_ids)},
    );
  }

  Future<void> hide(InboxItem it) async {
    final ids = {...state.ids, it.id};
    await ref.read(sharedPreferencesProvider).setStringList(_ids, ids.toList());
    state = InboxHiddenState(clearedAt: state.clearedAt, ids: ids);
  }

  Future<void> clearAll(DateTime now) async {
    final p = ref.read(sharedPreferencesProvider);
    await p.setString(_cleared, now.toIso8601String());
    await p.setStringList(_ids, const []);
    state = InboxHiddenState(clearedAt: now);
  }
}

/// When the client last opened the list.
final inboxSeenProvider = NotifierProvider<InboxSeen, DateTime?>(InboxSeen.new);

class InboxSeen extends Notifier<DateTime?> {
  static const key = 'inbox_seen_v1';

  @override
  DateTime? build() {
    final v = ref.watch(sharedPreferencesProvider).getString(key);
    return v == null ? null : DateTime.tryParse(v);
  }

  Future<void> markSeen(DateTime now) async {
    await ref.read(sharedPreferencesProvider).setString(key, now.toIso8601String());
    state = now;
  }
}

/// Bell with a red count, for the home bar.
class InboxBell extends ConsumerWidget {
  const InboxBell({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final n = unseenCount(ref.watch(inboxProvider), ref.watch(inboxSeenProvider));
    return IconButton(
      key: const Key('inbox-bell'),
      tooltip: AppLocalizations.of(context).inboxTitle,
      onPressed: () => context.push('/inbox'),
      icon: Badge(
        isLabelVisible: n > 0,
        label: Text('${n > 9 ? '9+' : n}'),
        child: const Icon(Icons.notifications_outlined),
      ),
    );
  }
}

class InboxScreen extends ConsumerStatefulWidget {
  const InboxScreen({super.key});

  @override
  ConsumerState<InboxScreen> createState() => _InboxScreenState();
}

class _InboxScreenState extends ConsumerState<InboxScreen> {
  /// What was new when the page opened stays bold until it closes.
  late final DateTime? _seenBefore = ref.read(inboxSeenProvider);

  @override
  void initState() {
    super.initState();
    Future.microtask(() => ref.read(inboxSeenProvider.notifier).markSeen(DateTime.now()));
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final items = ref.watch(inboxProvider);
    return Scaffold(
      appBar: AppBar(
        title: Text(t.inboxTitle),
        actions: [
          if (items.isNotEmpty)
            TextButton.icon(
              key: const Key('inbox-clear'),
              style: TextButton.styleFrom(foregroundColor: Colors.white),
              onPressed: () async {
                final yes = await showDialog<bool>(
                  context: context,
                  builder: (c) => AlertDialog(
                    title: Text(t.inboxClearQ),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(c, false), child: Text(t.cancel)),
                      FilledButton(
                        key: const Key('inbox-clear-yes'),
                        onPressed: () => Navigator.pop(c, true),
                        child: Text(t.inboxClear),
                      ),
                    ],
                  ),
                );
                if (yes == true) await ref.read(inboxHiddenProvider.notifier).clearAll(DateTime.now());
              },
              icon: const Icon(Icons.delete_sweep_outlined),
              label: Text(t.inboxClear),
            ),
        ],
      ),
      body: items.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(AppSpace.l),
                child: Text(t.inboxEmpty,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: AppColors.muted, height: 1.6)),
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.all(AppSpace.m),
              itemCount: items.length,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (context, i) {
                final it = items[i];
                final isNew = _seenBefore == null || it.at.isAfter(_seenBefore);
                final (icon, color, text) = switch (it.kind) {
                  InboxKind.answer => (Icons.forum_outlined, AppColors.primary, t.inboxAnswer),
                  InboxKind.offer => (Icons.sell_outlined, AppColors.warning, t.nmOffer),
                  InboxKind.papers => (Icons.post_add, AppColors.primary, t.nmPapers),
                  InboxKind.vollmacht => (Icons.draw_outlined, AppColors.primary, t.nmVollmacht),
                  InboxKind.rejected => (Icons.block, AppColors.error, t.inboxRejected),
                  InboxKind.announcement => (Icons.campaign_outlined, AppColors.primary, t.annFromOffice),
                  InboxKind.status => (
                      Icons.flag,
                      AppColors.ok,
                      it.status == RequestStatus.done ? t.reqDoneLine : t.reqReopenLine
                    ),
                  InboxKind.provider => it.providerStatus == ApplicationStatus.approved
                      ? (Icons.verified, AppColors.ok, t.provApproved)
                      : (Icons.cancel_outlined, AppColors.error, t.provRejected),
                };
                // Swipe to delete (owner 2026-11-24), or the bin icon.
                return Dismissible(
                  key: ValueKey('inbox-${it.id}'),
                  background: Container(
                    alignment: AlignmentDirectional.centerEnd,
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    decoration: BoxDecoration(
                        color: AppColors.errorSoft, borderRadius: BorderRadius.circular(AppRadius.tile)),
                    child: const Icon(Icons.delete_outline, color: AppColors.error),
                  ),
                  onDismissed: (_) => ref.read(inboxHiddenProvider.notifier).hide(it),
                  child: AppCard(
                  padding: EdgeInsets.zero,
                  child: ListTile(
                    onTap: () => context.push(it.route),
                    leading: Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: .10),
                        borderRadius: BorderRadius.circular(AppRadius.button),
                        border: Border.all(color: color.withValues(alpha: .12)),
                      ),
                      alignment: Alignment.center,
                      child: Icon(icon, color: color, size: 21),
                    ),
                    title: Text(text,
                        style: TextStyle(
                            fontWeight: isNew ? FontWeight.w800 : FontWeight.w500)),
                    subtitle: Text('${it.title} · ${formatDate(context, it.at, time: true)}',
                        maxLines: 2, overflow: TextOverflow.ellipsis),
                    trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                      if (isNew)
                        Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                            color: AppColors.primary,
                            shape: BoxShape.circle,
                          ),
                        ),
                      IconButton(
                        key: ValueKey('inbox-del-${it.id}'),
                        tooltip: t.delete,
                        onPressed: () => ref.read(inboxHiddenProvider.notifier).hide(it),
                        icon: const Icon(Icons.close, size: 20, color: AppColors.muted),
                      ),
                    ]),
                  ),
                ),
                );
              },
            ),
    );
  }
}
