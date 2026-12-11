import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../../../core/server_config.dart';
import '../../../core/theme/app_theme.dart';
import '../../../l10n/app_localizations.dart';
import '../data/requests_repository.dart';
import '../data/service_request.dart';

/// Owner 2026-12-01: case with a lawyer, office side and client consent.

/// Stable mark for the client's consent to send papers to the lawyer (in
/// the request text of a new case, or as a client line after a conversion).
const lawConsentMark = '✓ [Anwalt-Einwilligung]';

bool hasLawyerConsent(ServiceRequest r) =>
    r.details.contains(lawConsentMark) ||
    r.entries.any((e) => e.by == EntryBy.client && e.text.contains(lawConsentMark));

/// Office: an existing request becomes a case with a lawyer (server 0031).
Future<void> convertToLawyerCase(BuildContext context, WidgetRef ref, ServiceRequest r) async {
  final t = AppLocalizations.of(context);
  final ok = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(t.lawConvertAsk),
      content: Text(t.lawConvertSub),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c, false), child: Text(t.cancel)),
        FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(t.lawConvert)),
      ],
    ),
  );
  if (ok != true || !serverConfigured) return;
  await sb.Supabase.instance.client.rpc('convert_to_lawyer_case', params: {'p_request': r.id});
  ref.invalidate(requestsProvider);
}

/// Office: open a new case with a lawyer for a client (e.g. after a
/// consultation). The client is asked for consent in the case.
Future<void> openLawyerCase(BuildContext context, WidgetRef ref, String clientId) async {
  final t = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.of(context);
  // Round 11: no title to type (owner removed titles); a short question.
  // (The old field's controller was disposed while the dialog was still
  // closing = red/white screen.)
  final title = await showDialog<String>(
    context: context,
    builder: (d) => AlertDialog(
      title: Text(t.lawOpenCase),
      content: Text(t.lawOpenCaseSub),
      actions: [
        TextButton(onPressed: () => Navigator.pop(d), child: Text(t.cancel)),
        FilledButton(
          key: const Key('law-open-confirm'),
          onPressed: () => Navigator.pop(d, t.kindLawyerCase),
          child: Text(t.lawOpenCase),
        ),
      ],
    ),
  );
  if (title == null || !serverConfigured) return;
  await sb.Supabase.instance.client
      .rpc('open_lawyer_case', params: {'p_client': clientId, 'p_title': title});
  ref.invalidate(requestsProvider);
  messenger.showSnackBar(SnackBar(content: Text(t.lawOpened)));
}

/// Office: record which papers went to which lawyer and when (DSGVO).
/// Only after the client's consent. The line is visible to the client.
Future<void> logPapersToLawyer(BuildContext context, WidgetRef ref, ServiceRequest r) async {
  final t = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.of(context);
  if (!hasLawyerConsent(r)) {
    messenger.showSnackBar(SnackBar(content: Text(t.lawNoConsent)));
    return;
  }
  final files = [
    ...r.attachments.map((a) => a.name),
    for (final e in r.entries)
      if (e.by == EntryBy.client || e.by == EntryBy.office) ...e.files.map((a) => a.name),
  ];
  final lawyer = TextEditingController();
  final picked = <String>{};
  final text = await showDialog<String>(
    context: context,
    builder: (d) => StatefulBuilder(
      builder: (d, set) => AlertDialog(
        title: Text(t.lawLogTitle),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView(shrinkWrap: true, children: [
            TextField(
              key: const Key('law-log-lawyer'),
              controller: lawyer,
              maxLength: 80,
              decoration: InputDecoration(labelText: t.lawLawyerName),
            ),
            if (files.isEmpty) Text(t.lawLogNoFiles, style: const TextStyle(color: AppColors.muted)),
            for (final f in files)
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                value: picked.contains(f),
                title: Text(f, maxLines: 1, overflow: TextOverflow.ellipsis),
                onChanged: (v) => set(() => v == true ? picked.add(f) : picked.remove(f)),
              ),
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d), child: Text(t.cancel)),
          FilledButton(
            onPressed: () {
              if (lawyer.text.trim().isEmpty || picked.isEmpty) return;
              Navigator.pop(d, '${t.lawLogLine} ${lawyer.text.trim()}: ${picked.join('، ')}');
            },
            child: Text(t.lawLogSave),
          ),
        ],
      ),
    ),
  );
  // Not disposed here: the dialog still draws the field while it closes.
  if (text == null) return;
  await ref.read(requestsProvider.notifier).addLine(r.id, by: EntryBy.office, text: text);
}

/// Client: a case opened or converted by the office still needs consent.
class LawyerConsentCard extends ConsumerWidget {
  const LawyerConsentCard({super.key, required this.request});
  final ServiceRequest request;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.warningSoft,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.warning),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(t.lawNote, style: const TextStyle(height: 1.45)),
        const SizedBox(height: 8),
        Text(t.lawConsent, style: const TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        FilledButton(
          key: const Key('law-consent-give'),
          onPressed: () => ref.read(requestsProvider.notifier).addLine(request.id,
              by: EntryBy.client, text: '$lawConsentMark ${t.lawConsent}'),
          child: Text(t.lawConsentGive),
        ),
      ]),
    );
  }
}
