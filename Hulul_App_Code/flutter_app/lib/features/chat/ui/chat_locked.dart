import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../../../core/theme/app_theme.dart';
import '../../../l10n/app_localizations.dart';
import '../../requests/data/requests_repository.dart';
import '../../requests/data/service_request.dart';
import '../../requests/ui/request_widgets.dart' show agencyLabel;
import '../data/chat_repository.dart';

/// Owner 2026-12-06 ("محادثة وحدة وفيها الطلبات، متل الجوب سنتر"): no general
/// chat. Every conversation lives inside its request (or booking); this panel
/// shows the ways there: a new request, my requests, a booking.
class ChatLockedPanel extends StatelessWidget {
  const ChatLockedPanel({super.key});

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Container(
      key: const Key('chat-locked'),
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: SafeArea(
        top: false,
        // Small phones with big fonts: scroll instead of overflowing.
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.45),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const Icon(Icons.forum_outlined, color: AppColors.primary, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        t.chatLockedTitle,
                        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: AppText.m),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(t.chatLockedText, style: const TextStyle(color: AppColors.muted, height: 1.4)),
                const SizedBox(height: 10),
                FilledButton.icon(
                  key: const Key('chat-locked-plan'),
                  onPressed: () => context.go('/requests'),
                  icon: const Icon(Icons.folder_open_outlined),
                  label: Text(t.chatToRequests),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        key: const Key('chat-locked-request'),
                        onPressed: () => context.push('/new-request'),
                        child: Text(t.caseNewRequest, textAlign: TextAlign.center),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton(
                        key: const Key('chat-locked-book'),
                        onPressed: () => context.push('/consult'),
                        child: Text(t.caseBooking, textAlign: TextAlign.center),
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

/// Office long-press "حطها بملف": into an open request of this client, or a
/// new request with a topic (server RPC file_message, migration 0033).
Future<void> fileMessageIntoRequest(BuildContext context, WidgetRef ref, ChatMessage m, String clientId) async {
  final t = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.of(context);
  final open = [
    for (final r in ref.read(requestsProvider).value ?? const <ServiceRequest>[])
      if (r.clientId == clientId && r.status != RequestStatus.done) r,
  ];
  final pick = await showModalBottomSheet<Object>(
    context: context,
    useRootNavigator: true,
    showDragHandle: true,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (c) => ListView(
      shrinkWrap: true,
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      children: [
        Text(
          t.fileIntoRequest,
          style: const TextStyle(fontSize: AppText.l, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        for (final r in open)
          ListTile(
            key: ValueKey('file-req-${r.id}'),
            leading: const Icon(Icons.folder_outlined, color: AppColors.primary),
            title: Text(r.title, maxLines: 1, overflow: TextOverflow.ellipsis),
            subtitle: Text(agencyLabel(t, r.agency)),
            onTap: () => Navigator.pop(c, r),
          ),
        const Divider(),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Text(t.fileNewTopic, style: const TextStyle(fontWeight: FontWeight.w700)),
        ),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final a in Agency.values)
              ActionChip(
                key: ValueKey('file-new-${a.name}'),
                label: Text(agencyLabel(t, a)),
                onPressed: () => Navigator.pop(c, a),
              ),
          ],
        ),
      ],
    ),
  );
  if (pick == null) return;
  try {
    final String? request = pick is ServiceRequest ? pick.id : null;
    final Agency agency = pick is Agency ? pick : (pick as ServiceRequest).agency;
    await sb.Supabase.instance.client.rpc(
      'file_message',
      params: {'p_message': m.id, 'p_request': request, 'p_agency': agency.name, 'p_title': agencyLabel(t, agency)},
    );
    ref.invalidate(requestsProvider);
    messenger.showSnackBar(SnackBar(content: Text(t.fileIntoDone)));
  } catch (_) {
    messenger.showSnackBar(SnackBar(content: Text(t.bkFailed)));
  }
}
