import '../../auth/auth_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/server_config.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/state_views.dart';
import '../../../l10n/app_localizations.dart';
import '../data/requests_repository.dart';
import '../data/service_request.dart';
import 'request_detail_screen.dart';
import 'request_widgets.dart';
import 'requests_screen.dart' show RequestCard;

/// The client's file at one office (owner 2026-11-23): all requests with
/// that office, and in the office view every work note in date order, so
/// staff see at once what was already done.
class CaseFileScreen extends ConsumerWidget {
  const CaseFileScreen({super.key, required this.agency});

  final Agency agency;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final office = ref.watch(officeTestModeProvider);
    final name = agencyLabel(t, agency);
    return Scaffold(
      appBar: AppBar(
        title: Text(t.caseFile(name)),
        actions: [if (!serverConfigured || ref.watch(isStaffProvider)) const OfficeModeButton()],
      ),
      body: ref.watch(requestsProvider).when(
            loading: () => const LoadingView(),
            error: (_, _) => ErrorView(onRetry: () => ref.invalidate(requestsProvider)),
            data: (all) {
              final list = [for (final r in all) if (r.agency == agency) r];
              final notes = [
                for (final r in list)
                  for (final e in r.entries)
                    if (e.by == EntryBy.note) (r, e)
              ]..sort((a, b) => b.$2.at.compareTo(a.$2.at));
              return ListView(
                padding: const EdgeInsets.all(AppSpace.m),
                children: [
                  if (office) ...[const OfficeModeStrip(), const SizedBox(height: 12)],
                  AppCard(
                    child: Row(children: [
                      CircleAvatar(
                        radius: 24,
                        backgroundColor: AppColors.softBlue,
                        child: Icon(agencyIcon(agency), color: AppColors.primary),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(name,
                              style: const TextStyle(fontSize: AppText.l, fontWeight: FontWeight.w700)),
                          const SizedBox(height: 2),
                          Text(t.caseFileSub,
                              style: const TextStyle(fontSize: AppText.s, color: AppColors.muted)),
                        ]),
                      ),
                      Pill(
                          text: t.caseRequests(list.length),
                          bg: AppColors.softBlue,
                          fg: AppColors.primaryStrong),
                    ]),
                  ),
                  for (final r in list) ...[
                    const SizedBox(height: 10),
                    RequestCard(request: r),
                  ],
                  if (office) ...[
                    const SizedBox(height: 18),
                    Text(t.caseNotes,
                        style: const TextStyle(fontSize: AppText.l, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 8),
                    if (notes.isEmpty)
                      Text(t.caseNoNotes, style: const TextStyle(color: AppColors.muted))
                    else
                      for (final (r, e) in notes)
                        InkWell(
                          onTap: () => context.push('/request/${r.id}'),
                          child: NoteLine(entry: e, title: r.title),
                        ),
                  ],
                ],
              );
            },
          ),
    );
  }
}
