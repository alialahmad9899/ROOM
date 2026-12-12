import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/design/hulul_design.dart';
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
    final announcement =
        (ref.watch(announcementsProvider).value ?? const <Announcement>[])
            .where((item) => item.activeOn(now) && !closed.contains(item.id))
            .firstOrNull;
    if (announcement == null) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: HululPanel(
        key: const Key('home-announcement'),
        color: const Color(0xFFF1E8DB),
        borderColor: const Color(0xFFE6D6C1),
        padding: const EdgeInsetsDirectional.fromSTEB(14, 13, 5, 13),
        onTap: () => context.push('/news'),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: const Color(0xFFE7D7C3),
                borderRadius: BorderRadius.circular(11),
              ),
              alignment: Alignment.center,
              child: const Icon(
                Icons.campaign_outlined,
                color: HululDesign.clientAccent,
                size: 21,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    t.annFromOffice,
                    style: const TextStyle(
                      color: HululDesign.clientMuted,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    announcement.title,
                    style: const TextStyle(
                      color: HululDesign.clientInk,
                      fontWeight: FontWeight.w800,
                      fontSize: 14,
                      height: 1.3,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    announcement.body,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: HululDesign.clientInk,
                      fontSize: 12,
                      height: 1.45,
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              key: const Key('home-announcement-close'),
              tooltip: t.annClose,
              onPressed: () => ref
                  .read(announcementsClosedProvider.notifier)
                  .close(announcement.id),
              icon: const Icon(
                Icons.close,
                size: 19,
                color: HululDesign.clientMuted,
              ),
            ),
          ],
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
      backgroundColor: HululDesign.clientCanvas,
      appBar: AppBar(
        backgroundColor: HululDesign.clientCanvas,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: Text(
          t.annFromOffice,
          style: const TextStyle(
            color: HululDesign.clientInk,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      body: all.isEmpty
          ? ListView(
              padding: const EdgeInsets.all(20),
              children: [
                const SizedBox(height: 55),
                HululPanel(
                  color: HululDesign.clientSurface,
                  borderColor: HululDesign.clientLine,
                  padding: const EdgeInsets.all(23),
                  child: Column(
                    children: [
                      const Icon(
                        Icons.campaign_outlined,
                        size: 30,
                        color: HululDesign.clientMuted,
                      ),
                      const SizedBox(height: 9),
                      Text(
                        t.annNone,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: HululDesign.clientMuted,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            )
          : ListView.separated(
              padding: const EdgeInsetsDirectional.fromSTEB(16, 10, 16, 28),
              itemCount: all.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final announcement = all[index];
                return HululPanel(
                  key: ValueKey('news-${announcement.id}'),
                  color: HululDesign.clientSurface,
                  borderColor: HululDesign.clientLine,
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.campaign_outlined,
                            size: 18,
                            color: HululDesign.clientAccent,
                          ),
                          const SizedBox(width: 7),
                          Text(
                            t.annFromOffice,
                            style: const TextStyle(
                              color: HululDesign.clientMuted,
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const Spacer(),
                          Text(
                            formatDate(context, announcement.createdAt),
                            style: const TextStyle(
                              color: HululDesign.clientMuted,
                              fontSize: 10,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 11),
                      Text(
                        announcement.title,
                        style: const TextStyle(
                          color: HululDesign.clientInk,
                          fontSize: 16,
                          height: 1.35,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 7),
                      Text(
                        announcement.body,
                        style: const TextStyle(
                          color: HululDesign.clientInk,
                          fontSize: 13,
                          height: 1.65,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
    );
  }
}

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
