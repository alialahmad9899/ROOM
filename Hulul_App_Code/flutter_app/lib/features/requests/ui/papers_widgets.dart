import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../l10n/app_localizations.dart';
import '../../documents/data/attachments_repository.dart';
import '../../documents/ui/attachments_widgets.dart';
import '../../documents/ui/scan_screen.dart';
import '../data/requests_repository.dart';
import '../data/service_request.dart';
import '../domain/request_rules.dart';

/// Round 11 (owner 2026-12-02): the office asks for papers inside the
/// request; the client sees "مطلوب منك" with one button to send them.

/// Office: write which papers are missing (one per line, or quick picks).
Future<void> askForPapers(BuildContext context, WidgetRef ref, ServiceRequest r) async {
  final t = AppLocalizations.of(context);
  // Not disposed: the dialog still draws the field while it closes.
  final c = TextEditingController();
  final quick = [t.paperPassport, t.paperResidence, t.paperLetter, t.paperBank, t.paperRent, t.paperPayslip];
  final text = await showDialog<String>(
    context: context,
    builder: (d) => StatefulBuilder(
      builder: (d, set) => AlertDialog(
        title: Text(t.papersAsk),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView(shrinkWrap: true, children: [
            Wrap(spacing: 6, runSpacing: 6, children: [
              for (final q in quick)
                ActionChip(
                  label: Text(q),
                  onPressed: () => set(() {
                    final now = c.text.trim();
                    c.text = now.isEmpty ? q : '$now\n$q';
                  }),
                ),
            ]),
            const SizedBox(height: 10),
            TextField(
              key: const Key('papers-ask-field'),
              controller: c,
              minLines: 3,
              maxLines: 8,
              maxLength: 600,
              decoration: InputDecoration(hintText: t.papersAskHint),
            ),
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d), child: Text(t.cancel)),
          FilledButton(
            key: const Key('papers-ask-send'),
            onPressed: () {
              if (c.text.trim().isEmpty) return;
              Navigator.pop(d, c.text.trim());
            },
            child: Text(t.send),
          ),
        ],
      ),
    ),
  );
  if (text == null) return;
  await ref.read(requestsProvider.notifier).addLine(r.id, by: EntryBy.office, text: '$papersMark\n$text');
}

/// Client: the papers the office asked for, and one button to send them.
class PapersNeededCard extends ConsumerStatefulWidget {
  const PapersNeededCard({super.key, required this.request});
  final ServiceRequest request;

  @override
  ConsumerState<PapersNeededCard> createState() => _PapersNeededCardState();
}

class _PapersNeededCardState extends ConsumerState<PapersNeededCard> {
  bool _busy = false;

  Future<void> _send() async {
    final t = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final choice = await showModalBottomSheet<int>(
      context: context,
      useRootNavigator: true,
      showDragHandle: true,
      builder: (c) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(
            leading: const Icon(Icons.document_scanner_outlined, color: AppColors.primary),
            title: Text(t.scanBtn, style: const TextStyle(fontWeight: FontWeight.w700)),
            onTap: () => Navigator.pop(c, 0),
          ),
          ListTile(
            leading: const Icon(Icons.attach_file, color: AppColors.primary),
            title: Text(t.attAdd, style: const TextStyle(fontWeight: FontWeight.w700)),
            onTap: () => Navigator.pop(c, 1),
          ),
          const SizedBox(height: 8),
        ]),
      ),
    );
    if (!mounted || choice == null) return;
    final picked = choice == 0 ? [?await openScanner(context)] : await pickAttachments(context, alreadyPicked: 0);
    if (picked.isEmpty || !mounted) return;
    setState(() => _busy = true);
    try {
      await ref
          .read(requestsProvider.notifier)
          .addLine(widget.request.id, by: EntryBy.client, text: t.papersSentLine, files: picked);
      messenger.showSnackBar(SnackBar(content: Text(t.papersSent)));
    } on StorageFullException {
      messenger.showSnackBar(SnackBar(content: Text(t.attStorageFull)));
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final ask = lastPapersAsk(widget.request);
    final papers = ask == null ? const <String>[] : papersOf(ask);
    return Container(
      key: const Key('papers-needed'),
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.errorSoft,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.error),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          const Icon(Icons.priority_high, color: AppColors.error),
          const SizedBox(width: 6),
          Expanded(
            child: Text(t.needsYouTitle,
                style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.error, fontSize: AppText.l)),
          ),
        ]),
        const SizedBox(height: 6),
        for (final p in papers)
          Padding(
            padding: const EdgeInsets.only(bottom: 2),
            child: Text('• $p', style: const TextStyle(height: 1.4, fontWeight: FontWeight.w600)),
          ),
        const SizedBox(height: 8),
        FilledButton.icon(
          key: const Key('papers-send'),
          onPressed: _busy ? null : _send,
          icon: const Icon(Icons.upload_file),
          label: Text(t.papersSendBtn),
        ),
      ]),
    );
  }
}
