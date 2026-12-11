import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../l10n/app_localizations.dart';
import '../data/requests_repository.dart';
import '../data/service_request.dart';
import '../domain/request_rules.dart';
import 'request_widgets.dart';

/// Round 19 (owner 2026-12-09): "وقت ارسال رسالة لازم يظهر اشعار داخل
/// الطلبات ... وخلي تكون فوق. مثلاً إذا بعت 3 قضايا وراسلته أنا بقضية
/// الجوب، بدي طريقة ذكية وتكون واضحة".
///
/// One clear strip on TOP of the requests list (client and office): each
/// request with an unread message gets one line that says WHICH request
/// (office/topic, for the office also the client's name), the first words
/// of the newest message and when. One tap opens that request; opening it
/// clears the line (seen). Works the same in both apps.
class NewMessagesStrip extends ConsumerWidget {
  const NewMessagesStrip({super.key, required this.requests, required this.office});

  final List<ServiceRequest> requests;
  final bool office;

  static const _max = 4;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final seen = ref.watch(requestSeenProvider);
    final news = newMessagesFirst(
      [for (final r in requests) if (hasNewMessage(r, office: office, onPhone: seen[r.id])) r],
      office: office,
      seen: seen,
    );
    if (news.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Material(
        key: const Key('new-msg-strip'),
        color: AppColors.softBlue,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.tile),
          side: const BorderSide(color: AppColors.primary, width: 1.2),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 4),
            child: Row(children: [
              const Icon(Icons.mark_chat_unread, color: AppColors.primaryStrong, size: 22),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  news.length == 1 ? t.nmTitleOne : t.nmTitleMany(news.length),
                  style: const TextStyle(
                      color: AppColors.ink, fontWeight: FontWeight.w800, fontSize: AppText.m),
                ),
              ),
            ]),
          ),
          for (final r in news.take(_max)) _Line(request: r, office: office),
          if (news.length > _max)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 2, 14, 10),
              child: Text(t.nmMore(news.length - _max),
                  style: const TextStyle(color: AppColors.primaryStrong, fontSize: AppText.s)),
            ),
          const SizedBox(height: 4),
        ]),
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line({required this.request, required this.office});

  final ServiceRequest request;
  final bool office;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final r = request;
    final last = lastLineFromOther(r, office: office);
    final what = agencyLabel(t, r.agency);
    // Which request, said plainly: the office/topic first, the title if
    // it adds something; in the office also whose request it is.
    final which = [
      if (office && r.clientName.isNotEmpty) r.clientName,
      what,
      if (r.title.trim().isNotEmpty && r.title.trim() != what) r.title.trim(),
    ].join(' · ');
    final snippet = last == null ? '' : _snippet(t, last);
    return InkWell(
      key: ValueKey('new-msg-line-${r.id}'),
      onTap: () => context.push('/request/${r.id}'),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 8, 10, 8),
        child: Row(children: [
          Container(
            width: 8,
            height: 8,
            decoration: const BoxDecoration(color: AppColors.primary, shape: BoxShape.circle),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(which,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w800)),
              if (snippet.isNotEmpty)
                Text(snippet,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: AppColors.ink, fontSize: AppText.s)),
            ]),
          ),
          if (last != null) ...[
            const SizedBox(width: 8),
            Text(formatDate(context, last.at, time: true),
                style: const TextStyle(color: AppColors.muted, fontSize: AppText.xs)),
          ],
          Icon(
            Directionality.of(context) == TextDirection.rtl ? Icons.chevron_left : Icons.chevron_right,
            color: AppColors.primary,
          ),
        ]),
      ),
    );
  }

  String _snippet(AppLocalizations t, RequestEntry e) {
    if (e.by == EntryBy.offer) return t.nmOffer;
    if (e.text.startsWith(vollmachtMark)) return t.nmVollmacht;
    if (e.text.startsWith(papersMark)) return t.nmPapers;
    final text = withoutMarks(e.text).replaceAll('\n', ' ').trim();
    if (text.isNotEmpty) return text;
    return e.files.isEmpty ? '' : t.nmFile;
  }
}
