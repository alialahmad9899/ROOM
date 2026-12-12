import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../../../core/design/hulul_design.dart';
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
      color: HululDesign.clientCanvas,
      padding: const EdgeInsetsDirectional.fromSTEB(16, 10, 16, 12),
      child: SafeArea(
        top: false,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.45),
          child: SingleChildScrollView(
            child: HululPanel(
              color: HululDesign.clientSurface,
              borderColor: HululDesign.clientLine,
              radius: HululDesign.radiusLarge,
              padding: const EdgeInsets.all(15),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: HululDesign.clientRaised,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        alignment: Alignment.center,
                        child: const Icon(
                          Icons.forum_outlined,
                          color: HululDesign.clientPrimary,
                        ),
                      ),
                      const SizedBox(width: 11),
                      Expanded(
                        child: Text(
                          t.chatLockedTitle,
                          style: const TextStyle(
                            color: HululDesign.clientInk,
                            fontWeight: FontWeight.w800,
                            fontSize: 15,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 9),
                  Text(
                    t.chatLockedText,
                    style: const TextStyle(
                      color: HululDesign.clientMuted,
                      fontSize: 13,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      key: const Key('chat-locked-plan'),
                      style: FilledButton.styleFrom(
                        backgroundColor: HululDesign.clientPrimary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(13),
                        ),
                      ),
                      onPressed: () => context.go('/requests'),
                      icon: const Icon(Icons.folder_open_outlined),
                      label: Text(t.chatToRequests),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          key: const Key('chat-locked-request'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: HululDesign.clientPrimary,
                            side: const BorderSide(color: HululDesign.clientLine),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(13),
                            ),
                          ),
                          onPressed: () => context.push('/new-request'),
                          child: Text(t.caseNewRequest, textAlign: TextAlign.center),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton(
                          key: const Key('chat-locked-book'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: HululDesign.clientPrimary,
                            side: const BorderSide(color: HululDesign.clientLine),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(13),
                            ),
                          ),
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
    backgroundColor: HululDesign.clientCanvas,
    elevation: 0,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetContext) => SafeArea(
      child: ListView(
        shrinkWrap: true,
        padding: const EdgeInsetsDirectional.fromSTEB(20, 2, 20, 22),
        children: [
          Text(
            t.fileIntoRequest,
            style: const TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w800,
              color: HululDesign.clientInk,
            ),
          ),
          const SizedBox(height: 7),
          Text(
            t.fileNewTopic,
            style: const TextStyle(
              color: HululDesign.clientMuted,
              fontSize: 13,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 15),
          if (open.isEmpty)
            HululPanel(
              color: HululDesign.clientRaised,
              borderColor: HululDesign.clientLine,
              child: Text(
                t.fileNewTopic,
                style: const TextStyle(
                  color: HululDesign.clientMuted,
                  fontSize: 13,
                  height: 1.5,
                ),
              ),
            )
          else ...[
            HululSectionHeading(
              title: t.chatToRequests,
              color: HululDesign.clientInk,
              mutedColor: HululDesign.clientMuted,
            ),
            for (final request in open)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Material(
                  color: HululDesign.clientSurface,
                  borderRadius: BorderRadius.circular(14),
                  child: InkWell(
                    key: ValueKey('file-req-${request.id}'),
                    borderRadius: BorderRadius.circular(14),
                    onTap: () => Navigator.pop(sheetContext, request),
                    child: Padding(
                      padding: const EdgeInsets.all(13),
                      child: Row(
                        children: [
                          Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              color: HululDesign.clientRaised,
                              borderRadius: BorderRadius.circular(11),
                            ),
                            alignment: Alignment.center,
                            child: const Icon(
                              Icons.folder_outlined,
                              color: HululDesign.clientPrimary,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  request.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: HululDesign.clientInk,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 13,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  agencyLabel(t, request.agency),
                                  style: const TextStyle(
                                    color: HululDesign.clientMuted,
                                    fontSize: 11,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Icon(
                            Icons.arrow_forward_ios_rounded,
                            size: 14,
                            color: HululDesign.clientMuted,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
          const SizedBox(height: 12),
          HululSectionHeading(
            title: t.fileNewTopic,
            color: HululDesign.clientInk,
            mutedColor: HululDesign.clientMuted,
          ),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final agency in Agency.values)
                ActionChip(
                  key: ValueKey('file-new-${agency.name}'),
                  avatar: const Icon(
                    Icons.add_rounded,
                    size: 17,
                    color: HululDesign.clientPrimary,
                  ),
                  label: Text(agencyLabel(t, agency)),
                  backgroundColor: HululDesign.clientSurface,
                  side: const BorderSide(color: HululDesign.clientLine),
                  labelStyle: const TextStyle(
                    color: HululDesign.clientInk,
                    fontWeight: FontWeight.w600,
                  ),
                  onPressed: () => Navigator.pop(sheetContext, agency),
                ),
            ],
          ),
        ],
      ),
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
