import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../../../core/server_config.dart';
import '../../../core/theme/app_theme.dart';
import '../../../l10n/app_localizations.dart';
import '../../requests/data/requests_repository.dart';

/// Owner 2026-12-07: no general chat. When the office wants to tell a client
/// something outside a request, it opens a request for him ("رسالة من
/// حلول") with the first office line (server 0037 office_open_request).
/// The client gets the usual "في جديد بطلبك" notification and answers there.
Future<void> officeMessageClient(BuildContext context, WidgetRef ref, String clientId) async {
  final t = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.of(context);
  final router = GoRouter.of(context);
  final text = await showDialog<String>(context: context, builder: (_) => const _MessageDialog());
  if (text == null || text.trim().isEmpty) return;
  if (!serverConfigured) {
    messenger.showSnackBar(SnackBar(content: Text(t.payNotReady)));
    return;
  }
  try {
    final id = await sb.Supabase.instance.client
        .rpc('office_open_request', params: {'p_client': clientId, 'p_text': text.trim()});
    ref.invalidate(requestsProvider);
    messenger.showSnackBar(SnackBar(content: Text(t.officeMsgSent)));
    router.push('/request/$id');
  } catch (_) {
    messenger.showSnackBar(SnackBar(content: Text(t.officeMsgFailed)));
  }
}

class _MessageDialog extends StatefulWidget {
  const _MessageDialog();

  @override
  State<_MessageDialog> createState() => _MessageDialogState();
}

class _MessageDialogState extends State<_MessageDialog> {
  final _text = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return AlertDialog(
      scrollable: true,
      title: Text(t.officeMsgTitle),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(11),
          decoration: BoxDecoration(
            color: AppColors.softBlue,
            borderRadius: BorderRadius.circular(AppRadius.button),
            border: Border.all(color: AppColors.line),
          ),
          child: Text(
            t.officeMsgNote,
            style: const TextStyle(
              color: AppColors.ink,
              fontSize: AppText.s,
              height: 1.45,
            ),
          ),
        ),
        const SizedBox(height: 10),
        TextField(
          key: const Key('office-msg-text'),
          controller: _text,
          minLines: 3,
          maxLines: 6,
          maxLength: 1000,
          autofocus: true,
          decoration: InputDecoration(
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppRadius.button),
            ),
          ),
        ),
      ]),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(t.cancel)),
        FilledButton(
          key: const Key('office-msg-send'),
          onPressed: () => Navigator.pop(context, _text.text),
          child: Text(t.officeMsgSend),
        ),
      ],
    );
  }
}
