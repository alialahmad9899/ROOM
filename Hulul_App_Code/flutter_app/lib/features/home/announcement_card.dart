import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';
import '../../l10n/app_localizations.dart';
import '../office/data/announcements.dart';
import '../requests/ui/request_widgets.dart' show formatDate;

/// Round 19: the newest office announcement on the client's home (until
/// its end day or until he closes it on this phone).
class AnnouncementCard extends ConsumerWidget {
  const AnnouncementCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final closed = ref.watch(announcementsClosedProvider);
    final now = DateTime.now();
    final a = (ref.watch(announcementsProvider).value ?? const <Announcement>[])
        .where((a) => a.activeOn(now) && !closed.contains(a.id))
        .firstOrNull;
    if (a == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Material(
        key: const Key('home-announcement'),
        color: AppColors.softBlue,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.tile),
          side: const BorderSide(color: AppColors.line, width: 1),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.tile),
          onTap: () => context.push('/news'),
          child: Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(14, 12, 4, 12),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Padding(
                padding: EdgeInsets.only(top: 2),
                child: Icon(Icons.campaign_outlined, color: AppColors.primary),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(t.annFromOffice,
                      style: const TextStyle(color: AppColors.muted, fontSize: AppText.xs)),
                  Text(a.title,
                      style: const TextStyle(
                          color: AppColors.primaryStrong,
                          fontWeight: FontWeight.w800,
                          fontSize: AppText.m,
                        )),
                  const SizedBox(height: 2),
                  Text(a.body,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: AppColors.ink, height: 1.45)),
                ]),
              ),
              IconButton(
                key: const Key('home-announcement-close'),
                tooltip: t.annClose,
                onPressed: () => ref.read(announcementsClosedProvider.notifier).close(a.id),
                icon: const Icon(Icons.close, size: 20, color: AppColors.muted),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

/// All office announcements (from the bell or the home card).
class NewsScreen extends ConsumerWidget {
  const NewsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final all = ref.watch(announcementsProvider).value ?? const <Announcement>[];
    return Scaffold(
      appBar: AppBar(title: Text(t.annFromOffice)),
      body: all.isEmpty
          ? Center(child: Text(t.annNone, style: const TextStyle(color: AppColors.muted)))
          : ListView.separated(
              padding: const EdgeInsets.all(AppSpace.m),
              itemCount: all.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, i) {
                final a = all[i];
                return AppCard(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(a.title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: AppText.l)),
                    const SizedBox(height: 4),
                    Text(a.body, style: const TextStyle(height: 1.5)),
                    const SizedBox(height: 6),
                    Text(formatDate(context, a.createdAt),
                        style: const TextStyle(color: AppColors.muted, fontSize: AppText.xs)),
                  ]),
                );
              },
            ),
    );
  }
}
