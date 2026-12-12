import '../../auth/auth_repository.dart';

import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/services.dart' show Clipboard, ClipboardData, HapticFeedback;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../../consents/consent_gate.dart';
import '../../consents/consent_store.dart' show consentProvider;
import '../../../core/format.dart';
import '../../../core/server_config.dart';
import '../../../core/design/hulul_design.dart';
import '../../../core/vault.dart';
import '../../../l10n/app_localizations.dart';
import '../../consult/data/bookings_repository.dart' show bookingsProvider;
import '../../consult/ui/consult_labels.dart';
import '../../documents/data/attachment.dart';
import '../../documents/data/attachments_repository.dart';
import '../../documents/domain/attachment_rules.dart';
import '../../documents/ui/attachments_widgets.dart';
import '../../documents/ui/scan_screen.dart';
import '../../requests/data/requests_repository.dart' show officeTestModeProvider;
import '../data/voice_access.dart';

import 'package:go_router/go_router.dart';
import '../../../core/app_flavor.dart';

import '../../requests/ui/request_detail_screen.dart' show OfficeModeButton, OfficeModeStrip;
import '../data/chat_repository.dart';
import '../data/supabase_chat_repository.dart';
import 'voice_widgets.dart';
import '../../call/data/call_providers.dart';
import 'case_timeline.dart';
import '../../requests/data/service_request.dart' show RequestKind;
import '../../requests/ui/new_request_screen.dart' show RequestPrefill;
import '../../notifications/inbox.dart' show inboxSeenProvider;
import '../../call/domain/call_rules.dart';
import 'chat_locked.dart';

/// WhatsApp-like chat background.
const _wall = HululDesign.clientCanvas;

/// "الرسائل": chat with the Hulul office, built like WhatsApp
/// (owner 2026-11-23): swipe or long-press to reply, copy, delete,
/// photos inside the bubble, camera button, quotes.
class ChatScreen extends ConsumerStatefulWidget {
  const ChatScreen({super.key, this.embedded = false});

  /// Inside a client file: no bar of its own (the file has it).
  final bool embedded;

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen> {
  final _text = TextEditingController();
  List<PickedFile> _files = [];
  bool _sending = false;
  ChatMessage? _replyTo;
  String _lastText = '';

  /// Client with requests: the tab opens on ONE list (office chat + every
  /// request thread), owner 2026-11-24. false = the office chat is open.

  @override
  void initState() {
    super.initState();
    _text.addListener(() {
      // "عم يكتب…" for the other side (server only, throttled).
      if (_text.text != _lastText && _text.text.isNotEmpty) {
        ref.read(chatProvider.notifier).typing();
      }
      _lastText = _text.text;
      setState(() {});
    });
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  bool get _office => ref.read(officeTestModeProvider);

  bool get _canSend => !_sending && (_text.text.trim().isNotEmpty || _files.isNotEmpty);

  Future<void> _send() async {
    final t = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _sending = true);
    try {
      await ref
          .read(chatProvider.notifier)
          .send(_text.text, files: _files, replyTo: _replyTo?.id, fromClient: !_office);
      _text.clear();
      _files = [];
      _replyTo = null;
    } on StorageFullException {
      messenger.showSnackBar(SnackBar(content: Text(t.attStorageFull)));
    }
    if (mounted) setState(() => _sending = false);
  }

  Future<void> _addPicked(Future<List<PickedFile>> Function() pick) async {
    final t = AppLocalizations.of(context);
    if (_files.length >= maxAttachments) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(t.attTooMany(maxAttachments))));
      return;
    }
    final picked = await pick();
    if (picked.isNotEmpty && mounted) setState(() => _files = [..._files, ...picked]);
  }

  Future<void> _scan() => _addPicked(() async => [?await openScanner(context)]);

  Future<void> _attach() async {
    final t = AppLocalizations.of(context);
    final choice = await showModalBottomSheet<int>(
      context: context,
      useRootNavigator: true, // above the bottom bar
      showDragHandle: true,
      backgroundColor: HululDesign.clientSurface,
      elevation: 0,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (c) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.document_scanner_outlined, color: HululDesign.clientPrimary),
              title: Text(t.scanBtn, style: const TextStyle(fontWeight: FontWeight.w700)),
              onTap: () => Navigator.pop(c, 0),
            ),
            ListTile(
              leading: const Icon(Icons.attach_file, color: HululDesign.clientPrimary),
              title: Text(t.attAdd, style: const TextStyle(fontWeight: FontWeight.w700)),
              onTap: () => Navigator.pop(c, 1),
            ),
            // Owner 2026-12-01: new requests and bookings start from the
            // one conversation too.
            if (!_office) ...[
              const Divider(height: 1),
              ListTile(
                key: const Key('chat-new-request'),
                leading: const Icon(Icons.assignment_outlined, color: HululDesign.clientPrimary),
                title: Text(t.caseNewRequest, style: const TextStyle(fontWeight: FontWeight.w700)),
                onTap: () => Navigator.pop(c, 2),
              ),
              ListTile(
                key: const Key('chat-new-booking'),
                leading: const Icon(Icons.event_outlined, color: HululDesign.clientPrimary),
                title: Text(t.caseBooking, style: const TextStyle(fontWeight: FontWeight.w700)),
                onTap: () => Navigator.pop(c, 3),
              ),
              ListTile(
                key: const Key('chat-new-lawyer-case'),
                leading: const Icon(Icons.gavel_outlined, color: HululDesign.clientPrimary),
                title: Text(t.lawFromChat, style: const TextStyle(fontWeight: FontWeight.w700)),
                onTap: () => Navigator.pop(c, 4),
              ),
            ],
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (!mounted || choice == null) return;
    if (choice == 4) {
      context.push('/new-request',
          extra: const RequestPrefill(title: '', kind: RequestKind.lawyerCase));
      return;
    }
    if (choice == 2 || choice == 3) {
      context.push(choice == 2 ? '/new-request' : '/consult');
      return;
    }
    choice == 0
        ? await _scan()
        : await _addPicked(() => pickAttachments(context, alreadyPicked: _files.length));
  }

  Future<void> _voiceLocked() async {
    final t = AppLocalizations.of(context);
    final go = await showModalBottomSheet<bool>(
      context: context,
      useRootNavigator: true, // above the bottom bar
      showDragHandle: true,
      backgroundColor: HululDesign.clientCanvas,
      elevation: 0,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (c) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircleAvatar(
                radius: 28,
                backgroundColor: HululDesign.clientPrimary,
                child: Icon(Icons.mic, color: Colors.white, size: 30),
              ),
              const SizedBox(height: 12),
              Text(
                t.voiceLockedTitle,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              Text(
                t.voiceLockedText,
                textAlign: TextAlign.center,
                style: const TextStyle(color: HululDesign.clientMuted, height: 1.5),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  key: const Key('voice-plans'),
                  onPressed: () => Navigator.pop(c, true),
                  child: Text(t.voiceLockedBtn),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (go == true && mounted) context.go('/');
  }

  /// Voice = everyone after the first request (owner 2026-11-24); the
  /// office may always. Clients also need the consent for sensitive data;
  /// the office does not (owner 2026-12-01: office could not send voice,
  /// the client consent was asked of the office account).
  bool _voiceReady() =>
      _office || isAdminApp || (ref.read(voiceUnlockedProvider) && ref.read(consentProvider) != null);

  Future<void> _voiceBlocked() async {
    if (!_office && !ref.read(voiceUnlockedProvider)) {
      await _voiceLocked();
      return;
    }
    // Consent given now: the next hold records.
    await ensureSensitiveConsent(context);
  }

  Future<void> _sendVoice(PickedFile file, int secs, String? wave) async {
    final t = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final reply = _replyTo?.id;
    setState(() => _replyTo = null);
    try {
      await ref
          .read(chatProvider.notifier)
          .sendVoice(file, secs, replyTo: reply, wave: wave, fromClient: !_office);
    } on StorageFullException {
      messenger.showSnackBar(SnackBar(content: Text(t.attStorageFull)));
    }
  }

  Future<void> _menu(ChatMessage m) async {
    final t = AppLocalizations.of(context);
    HapticFeedback.selectionClick();
    final choice = await showModalBottomSheet<int>(
      context: context,
      useRootNavigator: true, // above the bottom bar
      showDragHandle: true,
      builder: (c) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              key: const Key('msg-reply'),
              leading: const Icon(Icons.reply, color: HululDesign.clientPrimary),
              title: Text(t.chatReply),
              onTap: () => Navigator.pop(c, 0),
            ),
            if (m.shown.isNotEmpty)
              ListTile(
                key: const Key('msg-copy'),
                leading: const Icon(Icons.copy, color: HululDesign.clientPrimary),
                title: Text(t.chatCopy),
                onTap: () => Navigator.pop(c, 1),
              ),
            // Owner round 14: the office sorts a chat message into the
            // client's topic file (request), or a new request with a topic.
            if (_office && serverConfigured && ref.read(officeChatClientProvider) != null)
              ListTile(
                key: const Key('msg-file'),
                leading: const Icon(Icons.drive_file_move_outline, color: HululDesign.clientPrimary),
                title: Text(t.fileIntoRequest),
                onTap: () => Navigator.pop(c, 3),
              ),
            ListTile(
              key: const Key('msg-delete'),
              leading: const Icon(Icons.delete_outline, color: const Color(0xFFB64F50)),
              title: Text(t.chatDelete, style: const TextStyle(color: const Color(0xFFB64F50))),
              onTap: () => Navigator.pop(c, 2),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (!mounted || choice == null) return;
    switch (choice) {
      case 3:
        final client = ref.read(officeChatClientProvider);
        if (client != null) await fileMessageIntoRequest(context, ref, m, client.clientId);
      case 0:
        setState(() => _replyTo = m);
      case 1:
        await Clipboard.setData(ClipboardData(text: m.shown));
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t.chatCopied)));
        }
      case 2:
        final ok = await showDialog<bool>(
          context: context,
          builder: (c) => AlertDialog(
            title: Text(t.chatDeleteAsk),
            actions: [
              TextButton(onPressed: () => Navigator.pop(c, false), child: Text(t.cancel)),
              FilledButton(
                key: const Key('msg-delete-ok'),
                style: FilledButton.styleFrom(backgroundColor: const Color(0xFFB64F50)),
                onPressed: () => Navigator.pop(c, true),
                child: Text(t.chatDelete),
              ),
            ],
          ),
        );
        if (ok == true) {
          if (_replyTo?.id == m.id) setState(() => _replyTo = null);
          await ref.read(chatProvider.notifier).delete(m.id);
        }
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final messages = ref.watch(chatProvider).value ?? const <ChatMessage>[];
    final office = ref.watch(officeTestModeProvider);
    final byId = {for (final m in messages) m.id: m};
    // Staff on the server: first pick whose conversation to answer.
    final staffBoard = serverConfigured && office && ref.watch(isStaffProvider);
    final picked = ref.watch(officeChatClientProvider);
    if (staffBoard && picked == null) return const _OfficeInbox();
    // Owner 2026-12-01: no list of separate threads any more; the client
    // opens straight into the one conversation (requests are cards in it).

    // The chat is open: the other side's lines count as read (blue ticks),
    // and the request updates shown here count as seen.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(chatProvider.notifier).markRead();
      if (!office) ref.read(inboxSeenProvider.notifier).markSeen(DateTime.now());
    });
    final typing = ref.watch(chatTypingProvider);
    // Owner 2026-12-01: one conversation with everything (requests,
    // updates, bookings as cards between the messages).
    final events = office
            ? (staffBoard && picked != null ? caseEvents(ref, t, clientId: picked.clientId) : const <CaseEvent>[])
            : caseEvents(ref, t);
    final timeline = <Object>[...messages, ...events]
      ..sort((a, b) => _atOf(a).compareTo(_atOf(b)));

    return PopScope(
      canPop: true,
      child: Scaffold(
        backgroundColor: _wall,
        appBar: widget.embedded ? null : AppBar(
          backgroundColor: HululDesign.clientCanvas,
          foregroundColor: HululDesign.clientInk,
          elevation: 0,
          scrolledUnderElevation: 0,
          titleSpacing: 0,
          title: Row(
            children: [
              const SizedBox(width: 12),
              const CircleAvatar(
                radius: 19,
                backgroundColor: HululDesign.clientRaised,
                child: Icon(Icons.support_agent, color: HululDesign.clientPrimary),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      staffBoard && picked != null && picked.name.isNotEmpty
                          ? picked.name
                          : t.chatTitle,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 200),
                      child: typing
                          ? Text(
                              t.chatTyping,
                              key: const Key('chat-typing'),
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: HululDesign.clientPrimary,
                              ),
                            )
                          : Text(
                              t.chatSub,
                              key: const Key('chat-sub'),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 11, color: HululDesign.clientMuted),
                            ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          actions: [
            // Client: during the booked call consultation, ring the office.
            if (!office && serverConfigured && (ref.watch(callConsultationNowProvider).value ?? false))
              IconButton(
                key: const Key('chat-call-office'),
                tooltip: t.callOfficeNow,
                icon: const Icon(Icons.call, color: HululDesign.clientSuccess),
                onPressed: () => context.push('/call-office'),
              ),
            // Owner 2026-12-01: from the chat straight to the client's file.
            if (staffBoard && picked != null)
              IconButton(
                key: const Key('chat-client-file'),
                tooltip: t.officeClients,
                icon: const Icon(Icons.folder_shared_outlined),
                onPressed: () => context.push('/client/${picked.clientId}'),
              ),
            // Office rings the client inside the app (0023, owner: no WhatsApp).
            if (staffBoard && picked != null &&
                (ref.watch(officeCallNowProvider(picked.clientId)).value ?? false))
              IconButton(
                key: const Key('chat-call'),
                tooltip: t.callButton,
                icon: const Icon(Icons.call),
                onPressed: () => context.push('/call-out/${picked.clientId}', extra: picked.name),
              ),
            if (staffBoard && picked != null)
              IconButton(
                key: const Key('chat-inbox'),
                tooltip: t.chatInbox,
                icon: const Icon(Icons.forum_outlined),
                onPressed: () => ref.read(officeChatClientProvider.notifier).pick(null),
              ),
            if (!isAdminApp && (!serverConfigured || ref.watch(isStaffProvider))) const OfficeModeButton(),
          ],
        ),
        body: Column(
          children: [
            if (office && !widget.embedded)
              const OfficeModeStrip()
            else if (!serverConfigured)
              Container(
                width: double.infinity,
                color: HululDesign.clientRaised,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                child: Text(
                  t.chatLocalNote,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 11, color: HululDesign.clientInk),
                ),
              ),
            Expanded(
              child: timeline.isEmpty
                  ? _Empty(text: t.chatEmpty)
                  : ListView.builder(
                      reverse: true,
                      padding: const EdgeInsets.fromLTRB(10, 12, 10, 4),
                      itemCount: timeline.length + 1,
                      itemBuilder: (context, i) {
                        if (i == timeline.length) {
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Text(
                              t.chatSwipeTip,
                              textAlign: TextAlign.center,
                              style: const TextStyle(fontSize: 11, color: HululDesign.clientMuted),
                            ),
                          );
                        }
                        final item = timeline[timeline.length - 1 - i];
                        final prev = i + 1 < timeline.length
                            ? timeline[timeline.length - 2 - i]
                            : null;
                        final newDay = prev == null || !_sameDay(_atOf(prev), _atOf(item));
                        if (item is CaseEvent) {
                          return Column(children: [
                            if (newDay) DayLabel(day: item.at),
                            CaseEventCard(key: ValueKey('case-${item.route}-${item.at.microsecondsSinceEpoch}'), event: item),
                          ]);
                        }
                        final m = item as ChatMessage;
                        // The office view shows the office on the "own" side.
                        final mine = m.fromClient != office;
                        return Column(
                          children: [
                            if (newDay) DayLabel(day: m.sentAt),
                            SwipeToReply(
                              key: ValueKey('swipe-${m.id}'),
                              onReply: () => setState(() => _replyTo = m),
                              child: GestureDetector(
                                key: ValueKey('msg-${m.id}'),
                                onLongPress: () => _menu(m),
                                child: m.callId != null
                                    ? CallLogTile(
                                        message: m,
                                        mine: mine,
                                        // Office: call the client back from the line.
                                        onCallBack: staffBoard && picked != null &&
                                                (ref.watch(officeCallNowProvider(picked.clientId)).value ?? false)
                                            ? () => context.push('/call-out/${picked.clientId}',
                                                extra: picked.name)
                                            : null,
                                      )
                                    : ChatBubble(
                                        message: m,
                                        mine: mine,
                                        quoted: m.replyTo == null ? null : byId[m.replyTo],
                                      ),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
            ),
            if (_replyTo != null)
              _ReplyPreview(message: _replyTo!, onCancel: () => setState(() => _replyTo = null)),
            if (_files.isNotEmpty)
              Container(
                color: Colors.white,
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                child: AttachmentsPicker(
                  files: _files,
                  onChanged: (f) => setState(() => _files = f),
                  single: true, // hides the add buttons; the clip icon adds more
                ),
              ),
            // Owner round 14: the general conversation is for subscribers.
            // Owner 2026-12-06: no general chat for clients any more; every
            // conversation lives inside its request or booking.
            // Round 16 (owner): ONE main conversation "محادثة حلول" is back for
            // every client (general messages, the general power of attorney).
            ChatComposer(
              field: ChatField(
                controller: _text,
                onAttach: _attach,
                onCamera: _scan,
                hint: t.chatHint,
              ),
              canSend: _canSend,
              onSend: _send,
              enabled: !_sending,
              voiceReady: _voiceReady,
              onVoiceBlocked: _voiceBlocked,
              onVoice: _sendVoice,
            ),
          ],
        ),
      ),
    );
  }
}

bool _sameDay(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;

/// Short text for a quoted message.
String _summary(AppLocalizations t, ChatMessage m) {
  if (m.shown.isNotEmpty) return m.shown;
  if (m.voice != null) return t.chatVoiceMsg;
  if (m.files.isNotEmpty) return m.files.first.isPdf ? m.files.first.name : t.chatPhoto;
  return t.chatFileMsg;
}

IconData? _summaryIcon(ChatMessage m) {
  if (m.shown.isNotEmpty) return null;
  if (m.voice != null) return Icons.mic;
  if (m.files.isNotEmpty) return m.files.first.isPdf ? Icons.picture_as_pdf_outlined : Icons.photo;
  return null;
}

/// Swipe a message sideways to answer it (WhatsApp).
class SwipeToReply extends StatefulWidget {
  const SwipeToReply({super.key, required this.child, required this.onReply});

  final Widget child;
  final VoidCallback onReply;

  @override
  State<SwipeToReply> createState() => _SwipeToReplyState();
}

class _SwipeToReplyState extends State<SwipeToReply> {
  double _dx = 0;
  static const _trigger = 64.0;

  @override
  Widget build(BuildContext context) {
    // Swipe towards the reading end (right in Arabic is the start side).
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return GestureDetector(
      onHorizontalDragUpdate: (d) {
        final v = rtl ? -d.delta.dx : d.delta.dx;
        setState(() => _dx = (_dx + v).clamp(0, _trigger * 1.3));
      },
      onHorizontalDragEnd: (_) {
        if (_dx >= _trigger) {
          HapticFeedback.lightImpact();
          widget.onReply();
        }
        setState(() => _dx = 0);
      },
      child: Stack(
        alignment: AlignmentDirectional.centerStart,
        children: [
          Opacity(
            opacity: (_dx / _trigger).clamp(0, 1),
            child: const Padding(
              padding: EdgeInsetsDirectional.only(start: 6),
              child: Icon(Icons.reply, color: HululDesign.clientPrimary),
            ),
          ),
          Transform.translate(offset: Offset(rtl ? -_dx : _dx, 0), child: widget.child),
        ],
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty({required this.text, this.office = false});

  final String text;
  final bool office;

  @override
  // Scrolls when there is no room (landscape: 39 px cut at 640x360, full
  // check 2026-11-26).
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: office ? HululDesign.officePrimary : HululDesign.clientPrimary,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.forum_outlined, color: Colors.white, size: 34),
          ),
          const SizedBox(height: 14),
          Text(
            text,
            textAlign: TextAlign.center,
            style: TextStyle(
              height: 1.6,
              color: office ? HululDesign.officeMuted : HululDesign.clientMuted,
            ),
          ),
        ],
      ),
    ),
  );
}

class DayLabel extends StatelessWidget {
  const DayLabel({super.key, required this.day});

  final DateTime day;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 10),
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: HululDesign.clientSurface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: HululDesign.clientLine),
      ),
      child: Text(
        fmtDate(context, numericDate, day),
        style: const TextStyle(fontSize: 11, color: HululDesign.clientMuted),
      ),
    ),
  );
}

/// A call in the chat, like WhatsApp: "📞 Voice call 4:12" or "Missed
/// call", time, and for the office a "call back" button.
class CallLogTile extends StatelessWidget {
  const CallLogTile({super.key, required this.message, required this.mine, this.onCallBack});

  final ChatMessage message;
  final bool mine;
  final VoidCallback? onCallBack;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final line = CallLogLine.parse(message.text) ?? const CallLogLine(status: CallStatus.ended);
    final talked = line.talked;
    final bad = talked == null;
    final title = talked != null
        ? t.callLogTalked
        : switch (line.status) {
            CallStatus.declined => t.callLogDeclined,
            CallStatus.failed => t.callLogFailed,
            _ => t.callLogMissed,
          };
    return Align(
      alignment: mine ? AlignmentDirectional.centerEnd : AlignmentDirectional.centerStart,
      child: Container(
        key: ValueKey('call-log-${message.id}'),
        margin: const EdgeInsets.only(bottom: 6),
        padding: const EdgeInsets.fromLTRB(12, 8, 10, 8),
        decoration: BoxDecoration(
          color: HululDesign.clientSurface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: HululDesign.clientLine),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: bad ? const Color(0x1FC23B3B) : const Color(0x1F1E9E62),
              child: Icon(
                bad ? Icons.phone_missed : (mine ? Icons.call_made : Icons.call_received),
                size: 19,
                color: bad ? const Color(0xFFB64F50) : HululDesign.clientSuccess,
              ),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(title, style: const TextStyle(fontWeight: FontWeight.w700, color: HululDesign.clientInk)),
                Text(
                  talked != null
                      ? '${callClock(talked)} · ${hm(context, message.sentAt)}'
                      : hm(context, message.sentAt),
                  style: const TextStyle(fontSize: 11, color: HululDesign.clientMuted),
                ),
              ],
            ),
            if (onCallBack != null) ...[
              const SizedBox(width: 10),
              TextButton.icon(
                key: ValueKey('call-back-${message.id}'),
                onPressed: onCallBack,
                icon: const Icon(Icons.call, size: 18),
                label: Text(t.callBack2),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class ChatBubble extends ConsumerWidget {
  const ChatBubble({super.key, required this.message, required this.mine, this.quoted, this.tag = true});

  /// Show the "for appointment" tag (not on the appointment's own page).
  final bool tag;

  final ChatMessage message;
  final bool mine;
  final ChatMessage? quoted;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final me = mine;
    final termin = tag ? message.appointmentId : null;
    final booking = termin == null
        ? null
        : ref.watch(bookingsProvider).value?.where((b) => b.id == termin).firstOrNull;
    const r = Radius.circular(18);
    final photos = [
      for (final f in message.files)
        if (!f.isPdf) f,
    ];
    final pdfs = [
      for (final f in message.files)
        if (f.isPdf) f,
    ];
    return Align(
      alignment: me ? AlignmentDirectional.centerEnd : AlignmentDirectional.centerStart,
      child: Container(
        constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * .76),
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.fromLTRB(12, 9, 12, 7),
        decoration: BoxDecoration(
          color: me ? HululDesign.clientPrimaryDeep : HululDesign.clientSurface,
          border: me ? null : Border.all(color: HululDesign.clientLine),
          borderRadius: BorderRadiusDirectional.only(
            topStart: r,
            topEnd: r,
            bottomStart: me ? r : const Radius.circular(4),
            bottomEnd: me ? const Radius.circular(4) : r,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!message.fromClient)
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 0, 4, 2),
                child: Text(
                  t.officeName,
                  style: TextStyle(
                    color: me ? Colors.white : HululDesign.clientPrimaryDeep,
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
              ),
            if (termin != null)
              InkWell(
                key: ValueKey('msg-appt-${message.id}'),
                onTap: () => context.push('/booking/$termin'),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(4, 0, 4, 4),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Icon(
                      Icons.event_outlined,
                      size: 14,
                      color: me ? Colors.white : HululDesign.clientPrimary,
                    ),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                          t.apptTag(booking == null
                              ? ''
                              : westernDigits('${booking.start.day}/${booking.start.month}')),
                          style: TextStyle(
                            color: me ? Colors.white : HululDesign.clientPrimaryDeep,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          )),
                    ),
                  ]),
                ),
              ),
            if (quoted != null) _Quote(message: quoted!, onDark: me),
            for (final p in photos) _Photo(file: p),
            if (pdfs.isNotEmpty) AttachmentsList(files: pdfs),
            if (message.voice != null)
              VoicePlayer(
                file: message.voice!,
                seconds: message.voiceSeconds,
                mine: me,
                messageId: message.id,
                wave: message.wave,
              ),
            if (message.shown.isNotEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Text(
                  message.shown,
                  // Round 14: bigger text in smaller bubbles.
                  style: TextStyle(fontSize: 16.5, height: 1.3, color: me ? Colors.white : HululDesign.clientInk),
                ),
              ),
            const SizedBox(height: 2),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    hm(context, message.sentAt),
                    style: TextStyle(
                      fontSize: 11,
                      color: me ? const Color(0xD9FFFFFF) : HululDesign.clientMuted,
                    ),
                  ),
                  if (me) ...[const SizedBox(width: 4), MessageTicks(message: message)],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The quoted message inside a bubble.
class _Quote extends StatelessWidget {
  const _Quote({required this.message, required this.onDark});

  final ChatMessage message;
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final icon = _summaryIcon(message);
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 4),
      padding: const EdgeInsets.fromLTRB(8, 5, 8, 5),
      decoration: BoxDecoration(
        color: onDark ? const Color(0x26FFFFFF) : HululDesign.clientSurface,
        borderRadius: BorderRadius.circular(8),
        border: BorderDirectional(
          start: BorderSide(color: onDark ? Colors.white : HululDesign.clientPrimary, width: 3),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            message.fromClient ? t.chatYou : t.officeName,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: onDark ? Colors.white : HululDesign.clientPrimaryDeep,
            ),
          ),
          Row(
            children: [
              if (icon != null) ...[
                Icon(icon, size: 14, color: onDark ? Colors.white70 : HululDesign.clientMuted),
                const SizedBox(width: 4),
              ],
              Expanded(
                child: Text(
                  _summary(t, message),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    color: onDark ? Colors.white70 : HululDesign.clientMuted,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Bytes of a chat photo, loaded ONCE and kept 5 minutes after the last
/// bubble showing it left the screen. Before (check 2026-11-25) every
/// rebuild, i.e. every typed letter, downloaded every photo again.
final chatPhotoProvider = FutureProvider.autoDispose.family<Uint8List?, (String, bool)>((
  ref,
  key,
) async {
  final link = ref.keepAlive();
  final timer = Timer(const Duration(minutes: 5), link.close);
  ref.onDispose(timer.cancel);
  final (id, encrypted) = key;
  var b = await ref.read(attachmentStoreProvider).read(id);
  if (b != null && encrypted) {
    final vault = ref.read(vaultKeyProvider);
    b = vault == null ? null : await decryptBytes(b, vault);
  }
  return b;
});

/// A photo shown inside the bubble; tap = big.
class _Photo extends ConsumerWidget {
  const _Photo({required this.file});

  final Attachment file;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Builder(
    builder: (context) {
      final b = ref.watch(chatPhotoProvider((file.id, file.encrypted))).value;
      return Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: SizedBox(
            width: 200,
            height: 200,
            child: b == null
                ? const ColoredBox(
                    color: HululDesign.clientSurface,
                    child: Icon(Icons.photo, color: HululDesign.clientMuted, size: 40),
                  )
                : InkWell(
                    onTap: () => showFileBytes(context, file.name, b),
                    child: Image.memory(b, fit: BoxFit.cover, cacheWidth: 480),
                  ),
          ),
        ),
      );
    },
  );
}

/// "Answering: …" strip above the input field.
class _ReplyPreview extends StatelessWidget {
  const _ReplyPreview({required this.message, required this.onCancel});

  final ChatMessage message;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) => Container(
    key: const Key('reply-preview'),
    color: HululDesign.clientRaised,
    padding: const EdgeInsets.fromLTRB(12, 8, 4, 0),
    child: Row(
      children: [
        Expanded(child: _Quote(message: message, onDark: false)),
        IconButton(
          key: const Key('reply-cancel'),
          onPressed: onCancel,
          icon: const Icon(Icons.close, color: HululDesign.clientMuted),
        ),
      ],
    ),
  );
}

/// The white field with clip + camera inside, like WhatsApp. The round
/// send/mic button next to it is ChatComposer's.
class ChatField extends StatelessWidget {
  const ChatField({super.key,
    required this.controller,
    required this.onAttach,
    required this.onCamera,
    required this.hint,
  });

  final TextEditingController controller;
  final VoidCallback onAttach;
  final VoidCallback onCamera;
  final String hint;

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: HululDesign.clientSurface,
      borderRadius: BorderRadius.circular(HululDesign.radiusLarge),
      border: Border.all(color: HululDesign.clientLine),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: TextField(
            key: const Key('chat-text'),
            controller: controller,
            minLines: 1,
            maxLines: 5,
            maxLength: 2000,
            textInputAction: TextInputAction.newline,
            decoration: InputDecoration(
              hintText: hint,
              counterText: '',
              isDense: true,
              filled: false,
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              contentPadding: const EdgeInsetsDirectional.fromSTEB(16, 13, 4, 13),
            ),
          ),
        ),
        IconButton(
          key: const Key('chat-attach'),
          onPressed: onAttach,
          icon: const Icon(Icons.attach_file, color: HululDesign.clientMuted),
        ),
        if (controller.text.isEmpty)
          IconButton(
            key: const Key('chat-camera'),
            onPressed: onCamera,
            icon: const Icon(Icons.photo_camera_outlined, color: HululDesign.clientMuted),
          ),
      ],
    ),
  );
}

/// WhatsApp ticks on the own messages: ✓ saved on this phone only,
/// ✓✓ grey = on the server, ✓✓ blue = the other side opened the chat.
class MessageTicks extends StatelessWidget {
  const MessageTicks({super.key, required this.message});

  final ChatMessage message;

  static const read = Color(0xFF53BDEB);

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    if (!message.onServer) {
      return Icon(
        Icons.done,
        key: const Key('tick-sent'),
        size: 15,
        color: const Color(0xB3FFFFFF),
        semanticLabel: t.chatTickSent,
      );
    }
    final isRead = message.readAt != null;
    return Icon(
      Icons.done_all,
      key: Key(isRead ? 'tick-read' : 'tick-delivered'),
      size: 16,
      color: isRead ? read : const Color(0xB3FFFFFF),
      semanticLabel: isRead ? t.chatTickRead : t.chatTickDelivered,
    );
  }
}

/// Office board on the server: every client's conversation, the ones still
/// waiting for an answer marked (client wrote last).
/// The office inbox, loaded once per visit (was: on every rebuild).
/// A new client message anywhere refreshes the list by itself (Realtime).
final officeConversationsProvider = FutureProvider.autoDispose<List<OfficeConversation>>((ref) {
  final db = sb.Supabase.instance.client;
  Timer? soon;
  final channel = db
      .channel('office-inbox')
      .onPostgresChanges(
        event: sb.PostgresChangeEvent.insert,
        schema: 'public',
        table: 'messages',
        callback: (_) {
          soon?.cancel();
          soon = Timer(const Duration(milliseconds: 400), ref.invalidateSelf);
        },
      )
      .subscribe();
  ref.onDispose(() {
    soon?.cancel();
    db.removeChannel(channel);
  });
  return loadOfficeConversations();
});

class _OfficeInbox extends ConsumerWidget {
  const _OfficeInbox();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: HululDesign.officeCanvas,
      appBar: AppBar(
        title: Text(t.chatInbox),
        backgroundColor: HululDesign.officeCanvas,
        foregroundColor: HululDesign.officeInk,
        elevation: 0,
        scrolledUnderElevation: 0,
        actions: const [OfficeModeButton()],
      ),
      body: Column(
        children: [
          const OfficeModeStrip(),
          Expanded(
            child: Builder(
              builder: (context) {
                final async = ref.watch(officeConversationsProvider);
                if (async.hasError && !async.hasValue) {
                  return _Empty(text: t.authNetwork, office: true);
                }
                if (!async.hasValue) return const Center(child: CircularProgressIndicator());
                final list = async.value!;
                if (list.isEmpty) return _Empty(text: t.chatInboxEmpty, office: true);
                return RefreshIndicator(
                  onRefresh: () => ref.refresh(officeConversationsProvider.future),
                  child: ListView.separated(
                  padding: const EdgeInsets.all(14),
                  itemCount: list.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (context, i) {
                    final c = list[i];
                    return Material(
                      color: HululDesign.officeSurface,
                      borderRadius: BorderRadius.circular(HululDesign.radiusLarge),
                      child: InkWell(
                        key: ValueKey('conv-${c.clientId}'),
                        borderRadius: BorderRadius.circular(HululDesign.radiusLarge),
                        onTap: () => context.push('/client/${c.clientId}?tab=chat'),
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Row(
                            children: [
                              Container(
                                width: 43,
                                height: 43,
                                decoration: BoxDecoration(
                                  color: c.fromClient
                                      ? HululDesign.officeWarningBg
                                      : HululDesign.officeRaised,
                                  borderRadius: BorderRadius.circular(13),
                                ),
                                alignment: Alignment.center,
                                child: Icon(
                                  Icons.person_outline_rounded,
                                  color: c.fromClient
                                      ? HululDesign.officeWarning
                                      : HululDesign.officePrimary,
                                ),
                              ),
                              const SizedBox(width: 11),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      c.name.isEmpty ? t.chatUnknownClient : c.name,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 14,
                                        color: HululDesign.officeInk,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      c.lastText.isEmpty ? t.chatMedia : c.lastText,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: HululDesign.officeMuted,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (c.fromClient)
                                HululStatusTag(
                                  label: t.chatToAnswer,
                                  foreground: HululDesign.officeWarning,
                                  background: HululDesign.officeWarningBg,
                                )
                              else
                                const Icon(
                                  Icons.chevron_right_rounded,
                                  color: HululDesign.officeMuted,
                                ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

DateTime _atOf(Object o) => o is ChatMessage ? o.sentAt : (o as CaseEvent).at;
