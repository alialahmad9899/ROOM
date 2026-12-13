import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../../../core/server_config.dart';
import '../../../core/design/hulul_design.dart';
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
    return Dialog(
      backgroundColor: HululDesign.officeSurface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: HululDesign.officeLine),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: Theme(
          data: Theme.of(context).copyWith(
            inputDecorationTheme: const InputDecorationTheme(
              filled: true,
              fillColor: HululDesign.officeCanvas,
              contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 13),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.all(Radius.circular(12)),
                borderSide: BorderSide(color: HululDesign.officeLine),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.all(Radius.circular(12)),
                borderSide: BorderSide(color: HululDesign.officeLine),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.all(Radius.circular(12)),
                borderSide: BorderSide(color: HululDesign.officePrimary, width: 1.5),
              ),
            ),
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsetsDirectional.fromSTEB(20, 20, 20, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: HululDesign.officeRaised,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      alignment: Alignment.center,
                      child: const Icon(
                        Icons.outgoing_mail,
                        color: HululDesign.officePrimary,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        t.officeMsgTitle,
                        style: const TextStyle(
                          color: HululDesign.officeInk,
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                HululPanel(
                  color: HululDesign.officeRaised,
                  borderColor: HululDesign.officeRaised,
                  padding: const EdgeInsets.all(13),
                  child: Text(
                    t.officeMsgNote,
                    style: const TextStyle(
                      color: HululDesign.officeInk,
                      fontSize: 12,
                      height: 1.5,
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  key: const Key('office-msg-text'),
                  controller: _text,
                  minLines: 3,
                  maxLines: 6,
                  maxLength: 1000,
                  autofocus: true,
                  decoration: InputDecoration(
                    hintText: t.officeMsgTitle,
                    border: InputBorder.none,
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: HululDesign.officeInk,
                          side: const BorderSide(color: HululDesign.officeLine),
                          minimumSize: const Size.fromHeight(46),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: () => Navigator.pop(context),
                        child: Text(t.cancel),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton(
                        key: const Key('office-msg-send'),
                        style: FilledButton.styleFrom(
                          backgroundColor: HululDesign.officePrimary,
                          foregroundColor: Colors.white,
                          minimumSize: const Size.fromHeight(46),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: () => Navigator.pop(context, _text.text),
                        child: Text(t.officeMsgSend),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
