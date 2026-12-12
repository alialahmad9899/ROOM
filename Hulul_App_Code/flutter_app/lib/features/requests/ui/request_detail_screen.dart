import 'lawyer_case_actions.dart';
import '../../auth/auth_repository.dart';
import 'package:hulul/core/app_flavor.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../settings/locale_controller.dart';
import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/format.dart' show ltrIsolate;
import '../../../core/design/hulul_design.dart';
import '../../../core/server_config.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/state_views.dart';
import '../../../l10n/app_localizations.dart';
import '../../documents/data/attachment.dart';
import '../../documents/ui/attachments_widgets.dart';
import '../data/requests_repository.dart';
import '../data/service_request.dart';
import '../domain/request_rules.dart';
import '../../chat/ui/thread_composer.dart';
import '../../chat/ui/chat_screen.dart' show SwipeToReply, DayLabel;
import '../../chat/ui/voice_note_field.dart';
import 'offer_widgets.dart';
import 'vollmacht_card.dart';
import 'request_widgets.dart';
import 'papers_widgets.dart';

/// One request as a conversation (owner 2026-11-23: "do the results show
/// like the chat?"): the request on top, then office answers, status steps
/// and the client's replies. Staff notes only in the office view.
class RequestDetailScreen extends ConsumerWidget {
  const RequestDetailScreen({super.key, required this.id});

  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final requests = ref.watch(requestsProvider);
    final office = isAdminApp || ref.watch(officeTestModeProvider);
    final hidden = ref.watch(threadHiddenProvider);
    final mine = requests.value?.where((e) => e.id == id).firstOrNull;
    return Scaffold(
      backgroundColor: office ? HululDesign.officeCanvas : HululDesign.clientCanvas,
      appBar: AppBar(
        backgroundColor: office ? HululDesign.officeCanvas : HululDesign.clientCanvas,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: Text(
          t.requestFile,
          style: TextStyle(
            color: office ? HululDesign.officeInk : HululDesign.clientInk,
            fontWeight: FontWeight.w800,
          ),
        ),
        actions: [
          // Round 18 (owner): the client deletes a request the office has
          // not started yet, or whose price did not suit him.
          if (!office && mine != null && canClientDelete(mine))
            IconButton(
              key: const Key('req-delete'),
              tooltip: t.reqDelete,
              icon: const Icon(Icons.delete_outline),
              onPressed: () => _deleteRequest(context, ref, mine),
            ),
          // Test version only: the server version gets a real staff app.
          if (!serverConfigured || ref.watch(isStaffProvider)) const OfficeModeButton(),
        ],
      ),
      body: requests.when(
        loading: () => const LoadingView(),
        error: (_, _) => ErrorView(onRetry: () => ref.invalidate(requestsProvider)),
        data: (list) {
          final r = list.where((e) => e.id == id).firstOrNull;
          // The client's own deleted request is gone for him.
          if (r == null || (!office && r.deleted)) return EmptyView(message: t.reqEmpty);
          final entries = office ? r.entries : r.clientEntries;
          final byId = {for (final e in r.entries) e.id: e};
          DateTime? lastDay;
          // Round 18: WhatsApp day labels between the lines.
          List<Widget> dayLabel(DateTime at) {
            final d = DateTime(at.year, at.month, at.day);
            if (lastDay == d) return const [];
            lastDay = d;
            return [Center(child: DayLabel(day: d))];
          }

          final items = <Widget>[
            _Header(request: r, office: office),
            if (!office && r.kind == RequestKind.lawyerCase && !hasLawyerConsent(r))
              LawyerConsentCard(request: r),
            // Round 11: what the client has to do, always on top.
            if (!office && papersPending(r)) PapersNeededCard(request: r),
            if (!office && offerPending(r))
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Pill(
                    key: const Key('offer-waiting'),
                    text: t.offerWaitingYou,
                    bg: AppColors.warningSoft,
                    fg: AppColors.warning,
                    icon: Icons.sell_outlined),
              ),
            if (r.status == RequestStatus.done) _Rating(request: r, office: office),
            const SizedBox(height: 12),
            // WhatsApp: own lines on the own side, also in the office view.
            ...dayLabel(r.createdAt),
            ThreadLine(
                mine: !office,
                at: r.createdAt,
                text: r.details,
                files: r.attachments,
                tick: !office ? tickFor(r, r.createdAt, office: office) : null),
            for (final e in entries)
              if (!hidden.contains(e.id)) ...[
                ...dayLabel(e.at),
                e.by == EntryBy.client || e.by == EntryBy.office
                    ? _LineActions(
                        request: r,
                        entry: e,
                        office: office,
                        child: threadEntry(t, e,
                            request: r, office: office, quoted: e.replyTo == null ? null : byId[e.replyTo]))
                    : threadEntry(t, e, request: r, office: office),
              ],
            // Round 19 (owner): the Vollmacht ask comes right after the
            // office's line, at the END of the talk, so the client sees it
            // at once and does not mix it up (it also stays in "مطلوب منك").
            if (!office && vollmachtPending(r, onFile: vollmachtOnFile(list, r)))
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: VollmachtNeededCard(request: r),
              ),
            if (!office && r.clientEntries.every((e) => e.by != EntryBy.office))
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Text(t.threadEmpty,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: AppColors.muted, fontSize: AppText.s, height: 1.5)),
              ),
          ];
          return Column(children: [
            // Round 18: opening the request = seen (ticks + "رسالة جديدة").
            _SeenMark(request: r, office: office),
            if (office) const OfficeModeStrip(),
            if (office && r.deleted)
              Padding(
                padding: const EdgeInsets.fromLTRB(AppSpace.m, 8, AppSpace.m, 0),
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Pill(
                    key: const Key('req-deleted-office'),
                    text: t.reqDeletedByClient,
                    bg: AppColors.errorSoft,
                    fg: AppColors.error,
                    icon: Icons.delete_outline,
                  ),
                ),
              ),
            Expanded(
              child: ListView(
                reverse: true,
                padding: const EdgeInsets.all(AppSpace.m),
                children: items.reversed.toList(),
              ),
            ),
            if (!(office == false && r.deleted)) _ReplyBar(request: r, office: office),
          ]);
        },
      ),
    );
  }
}

/// Gold head icon: switch the test "office view" on/off (no server yet).
class OfficeModeButton extends ConsumerWidget {
  const OfficeModeButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final on = ref.watch(officeTestModeProvider);
    return IconButton(
      key: const Key('office-mode'),
      tooltip: AppLocalizations.of(context).officeMode,
      onPressed: () => ref.read(officeTestModeProvider.notifier).toggle(),
      icon: Icon(on ? Icons.support_agent : Icons.support_agent_outlined,
          color: on ? AppColors.primary : null),
    );
  }
}

/// Clear bar while the office view is on: "you are in as Hulul office",
/// with one tap back to the client view.
class OfficeModeStrip extends ConsumerWidget {
  const OfficeModeStrip({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    return Container(
      key: const Key('office-strip'),
      width: double.infinity,
      color: AppColors.primaryStrong,
      padding: const EdgeInsetsDirectional.fromSTEB(14, 4, 6, 4),
      child: Row(children: [
        const Icon(Icons.admin_panel_settings, color: AppColors.ice, size: 20),
        const SizedBox(width: 8),
        Expanded(
          child: Text(t.officeModeOn,
              style: const TextStyle(
                  fontSize: AppText.s, color: Colors.white, fontWeight: FontWeight.w600)),
        ),
        if (!isAdminApp) Flexible(
          child: TextButton(
            key: const Key('office-strip-client'),
            style: TextButton.styleFrom(foregroundColor: AppColors.ice),
            onPressed: () => ref.read(officeTestModeProvider.notifier).set(false),
            child: Text(t.officeSeeAsClient,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: AppText.s)),
          ),
        ),
      ]),
    );
  }
}

Widget threadEntry(AppLocalizations t, RequestEntry e,
        {ServiceRequest? request, bool office = false, RequestEntry? quoted}) =>
    switch (e.by) {
      EntryBy.client => ThreadLine(
          mine: !office,
          at: e.at,
          text: e.text,
          files: e.files,
          quoted: quoted,
          tick: request != null && !office ? tickFor(request, e.at, office: office) : null),
      EntryBy.office => ThreadLine(
          mine: office,
          at: e.at,
          text: e.text,
          files: e.files,
          name: office ? null : t.officeName,
          quoted: quoted,
          tick: request != null && office ? tickFor(request, e.at, office: office) : null),
      // Owner 2026-11-24: no steps; the chat says it. Only "done" / "open
      // again" show as a short line.
      EntryBy.status => e.status == RequestStatus.done
          ? _StatusLine(text: t.reqDoneLine)
          : _StatusLine(text: t.reqReopenLine),
      EntryBy.note => NoteLine(entry: e),
      EntryBy.offer => request == null
          ? _StatusLine(text: '${t.offerTitle}: ${euroText(e.amountCents ?? 0)}')
          : OfferCard(request: request, offer: e, office: office),
      EntryBy.answer => _StatusLine(
          text: [
            answerText(t, e.answer ?? OfferAnswer.no),
            if (office && e.text.isNotEmpty) e.text,
          ].join('\n')),
    };

class _Header extends StatelessWidget {
  const _Header({required this.request, this.office = false});

  final ServiceRequest request;
  final bool office;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final r = request;
    final ink = office ? HululDesign.officeInk : HululDesign.clientInk;
    final muted = office ? HululDesign.officeMuted : HululDesign.clientMuted;
    final primary = office ? HululDesign.officePrimary : HululDesign.clientPrimary;
    final surface = office ? HululDesign.officeSurface : HululDesign.clientSurface;
    final line = office ? HululDesign.officeLine : HululDesign.clientLine;

    return Padding(
      padding: const EdgeInsets.only(bottom: 15),
      child: HululPanel(
        padding: EdgeInsets.zero,
        color: surface,
        borderColor: line,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: office
                          ? HululDesign.officeRaised
                          : HululDesign.clientRaised,
                      borderRadius: BorderRadius.circular(13),
                    ),
                    alignment: Alignment.center,
                    child: Icon(
                      agencyIcon(r.agency),
                      color: primary,
                      size: 23,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            HululStatusTag(
                              label: agencyLabel(t, r.agency),
                              foreground: primary,
                              background: office
                                  ? HululDesign.officeRaised
                                  : HululDesign.clientRaised,
                            ),
                            HululStatusTag(
                              label: kindLabel(t, r.kind),
                              foreground: muted,
                              background: office
                                  ? HululDesign.officeRaised
                                  : HululDesign.clientRaised,
                            ),
                          ],
                        ),
                        const SizedBox(height: 9),
                        Text(
                          r.title,
                          style: TextStyle(
                            color: ink,
                            fontSize: 18,
                            height: 1.3,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          '#${ltrIsolate(r.id)}',
                          textDirection: TextDirection.ltr,
                          style: TextStyle(
                            color: muted,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(16, 0, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (office && r.clientName.isNotEmpty) ...[
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(11),
                      decoration: BoxDecoration(
                        color: HululDesign.officeRaised,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.person_outline_rounded,
                            size: 19,
                            color: HululDesign.officePrimary,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              [
                                r.clientName,
                                if (r.clientPhone.isNotEmpty)
                                  ltrIsolate(r.clientPhone),
                              ].join(' · '),
                              key: const Key('req-client'),
                              style: const TextStyle(
                                color: HululDesign.officeInk,
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  if (r.urgent || r.deadline != null)
                    Wrap(
                      spacing: 7,
                      runSpacing: 7,
                      children: [
                        if (r.urgent)
                          HululStatusTag(
                            label: t.urgentTag,
                            foreground: office
                                ? HululDesign.officeWarning
                                : HululDesign.clientWarning,
                            background: office
                                ? HululDesign.officeWarningBg
                                : HululDesign.clientWarningBg,
                          ),
                        if (r.deadline != null)
                          HululStatusTag(
                            label: t.deadlineLabel(
                              formatDate(context, r.deadline!),
                            ),
                            foreground: office
                                ? HululDesign.officeWarning
                                : HululDesign.clientWarning,
                            background: office
                                ? HululDesign.officeWarningBg
                                : HululDesign.clientWarningBg,
                          ),
                      ],
                    ),
                  const SizedBox(height: 17),
                  Divider(height: 1, color: line),
                  const SizedBox(height: 14),
                  StatusTracker(status: r.status),
                  if (r.status != RequestStatus.done &&
                      r.clientEntries.every((entry) => entry.by != EntryBy.office)) ...[
                    const SizedBox(height: 13),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: office
                            ? HululDesign.officeRaised
                            : HululDesign.clientRaised,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.schedule_outlined,
                            size: 18,
                            color: muted,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              t.replyBy(
                                formatDate(
                                  context,
                                  replyPromise(r.createdAt, urgent: r.urgent),
                                  time: true,
                                ),
                              ),
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 12,
                                color: ink,
                                height: 1.4,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Round 18: WhatsApp ticks on own lines: ✓ on this phone only (test
/// version), ✓✓ grey = at the other side, ✓✓ blue = they opened it.
enum LineTick { sent, delivered, read }

LineTick tickFor(ServiceRequest r, DateTime at, {required bool office}) {
  if (!serverConfigured) {
    final other = office ? r.clientSeenAt : r.officeSeenAt;
    return other != null && !other.isBefore(at) ? LineTick.read : LineTick.sent;
  }
  final other = office ? r.clientSeenAt : r.officeSeenAt;
  return other != null && !other.isBefore(at) ? LineTick.read : LineTick.delivered;
}

/// A chat bubble: client on the end side (navy), office on the start side.
/// Round 18 (owner "متل واتساب"): smaller bubble, time + ticks inside,
/// the answered line quoted on top.
class ThreadLine extends StatelessWidget {
  const ThreadLine({
    super.key,
    required this.mine,
    required this.at,
    required this.text,
    this.files = const [],
    this.name,
    this.quoted,
    this.tick,
  });

  final bool mine;
  final DateTime at;
  final String text;
  final List<Attachment> files;
  final String? name;
  final RequestEntry? quoted;
  final LineTick? tick;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final shown = shownLineText(t, text);
    final bold = text.startsWith(papersMark) ||
        text.startsWith(vollmachtMark) ||
        text.startsWith(rejectMark);
    final voices = [for (final file in files) if (isVoiceFile(file.name)) file];
    final attachments = [for (final file in files) if (!isVoiceFile(file.name)) file];

    final fill = mine ? HululDesign.clientPrimaryDeep : HululDesign.clientSurface;
    final foreground = mine ? Colors.white : HululDesign.clientInk;
    final muted = mine ? const Color(0xFFD7E5DD) : HululDesign.clientMuted;

    final meta = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          formatTime(context, at),
          style: TextStyle(fontSize: 10, color: muted),
        ),
        if (tick != null) ...[
          const SizedBox(width: 4),
          _Tick(tick: tick!),
        ],
      ],
    );

    return Align(
      alignment: mine
          ? AlignmentDirectional.centerEnd
          : AlignmentDirectional.centerStart,
      child: Container(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * .82,
        ),
        margin: const EdgeInsets.only(bottom: 9),
        padding: const EdgeInsets.fromLTRB(13, 10, 13, 8),
        decoration: BoxDecoration(
          color: fill,
          border: Border.all(
            color: mine
                ? HululDesign.clientPrimaryDeep
                : HululDesign.clientLine,
          ),
          borderRadius: BorderRadiusDirectional.only(
            topStart: const Radius.circular(17),
            topEnd: const Radius.circular(17),
            bottomStart: mine
                ? const Radius.circular(17)
                : const Radius.circular(5),
            bottomEnd: mine
                ? const Radius.circular(5)
                : const Radius.circular(17),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (name != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 3),
                child: Text(
                  name!,
                  style: TextStyle(
                    color: mine ? const Color(0xFFD7E5DD) : HululDesign.clientPrimary,
                    fontWeight: FontWeight.w700,
                    fontSize: 11,
                  ),
                ),
              ),
            if (quoted != null) LineQuote(entry: quoted!, onDark: mine),
            if (attachments.isNotEmpty) AttachmentsList(files: attachments),
            if (voices.isNotEmpty) VoiceFilesList(files: voices, mine: mine),
            if (shown.isNotEmpty)
              Text(
                shown,
                style: TextStyle(
                  height: 1.45,
                  color: foreground,
                  fontSize: 14,
                  fontWeight: bold ? FontWeight.w600 : FontWeight.w400,
                ),
              ),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: Padding(
                padding: const EdgeInsets.only(top: 3),
                child: meta,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A line as people read it (the app's marks turned into words).
String shownLineText(AppLocalizations t, String raw) {
  if (raw.startsWith(papersMark)) {
    return [t.papersAskTitle, for (final p in papersOfText(raw)) '• $p'].join('\n');
  }
  if (raw.startsWith(vollmachtMark) || raw.startsWith(rejectMark)) return withoutMarks(raw);
  return raw.replaceAll(lawConsentMark, '✓');
}

class _Tick extends StatelessWidget {
  const _Tick({required this.tick});
  final LineTick tick;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return switch (tick) {
      LineTick.sent => Icon(Icons.done,
          key: const Key('rtick-sent'), size: 14, color: const Color(0xB3FFFFFF), semanticLabel: t.chatTickSent),
      LineTick.delivered => Icon(Icons.done_all,
          key: const Key('rtick-delivered'),
          size: 15,
          color: const Color(0xB3FFFFFF),
          semanticLabel: t.chatTickDelivered),
      LineTick.read => Icon(Icons.done_all,
          key: const Key('rtick-read'), size: 15, color: const Color(0xFF53BDEB), semanticLabel: t.chatTickRead),
    };
  }
}

/// The answered line inside a bubble / above the writing box.
class LineQuote extends StatelessWidget {
  const LineQuote({
    super.key,
    required this.entry,
    required this.onDark,
  });

  final RequestEntry entry;
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final hasVoice = entry.files.any((file) => isVoiceFile(file.name));
    final shown = shownLineText(t, entry.text);
    final summary = shown.isNotEmpty
        ? shown
        : (hasVoice
            ? t.chatVoiceMsg
            : (entry.files.isNotEmpty ? entry.files.first.name : ''));
    final foreground = onDark ? Colors.white : HululDesign.clientInk;

    return Container(
      key: const Key('line-quote'),
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 5),
      padding: const EdgeInsets.fromLTRB(9, 6, 9, 6),
      decoration: BoxDecoration(
        color: onDark
            ? const Color(0x24FFFFFF)
            : HululDesign.clientRaised,
        borderRadius: BorderRadius.circular(9),
        border: BorderDirectional(
          start: BorderSide(
            color: onDark
                ? const Color(0xFFD7E5DD)
                : HululDesign.clientPrimary,
            width: 3,
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            entry.by == EntryBy.client ? t.reqClientName : t.officeName,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w800,
              color: onDark
                  ? const Color(0xFFD7E5DD)
                  : HululDesign.clientPrimary,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            summary,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11,
              color: foreground.withValues(alpha: .82),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusLine extends StatelessWidget {
  const _StatusLine({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 9),
        child: Center(
          child: HululStatusTag(
            label: text,
            foreground: HululDesign.clientSuccess,
            background: HululDesign.clientSuccessBg,
          ),
        ),
      );
}

/// Internal staff note (yellow): only in the office view, never for clients.
class NoteLine extends StatelessWidget {
  const NoteLine({super.key, required this.entry, this.title});

  final RequestEntry entry;
  final String? title;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Container(
      margin: const EdgeInsets.only(bottom: 9),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: HululDesign.officeWarningBg,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: const Color(0xFFEAD8B9)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.sticky_note_2_outlined,
                size: 17,
                color: HululDesign.officeWarning,
              ),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  title ?? t.noteTag,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: HululDesign.officeInk,
                  ),
                ),
              ),
              Text(
                formatDate(context, entry.at, time: true),
                style: const TextStyle(
                  fontSize: 10,
                  color: HululDesign.officeMuted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 7),
          if (entry.files.any((file) => !isVoiceFile(file.name)))
            AttachmentsList(
              files: [
                for (final file in entry.files)
                  if (!isVoiceFile(file.name)) file,
              ],
            ),
          if (entry.files.any((file) => isVoiceFile(file.name)))
            VoiceFilesList(
              files: [
                for (final file in entry.files)
                  if (isVoiceFile(file.name)) file,
              ],
              mine: false,
            ),
          if (entry.text.isNotEmpty)
            Text(
              entry.text,
              style: const TextStyle(
                color: HululDesign.officeInk,
                fontSize: 13,
                height: 1.45,
              ),
            ),
        ],
      ),
    );
  }
}

class _ReplyBar extends ConsumerStatefulWidget {
  const _ReplyBar({required this.request, required this.office});

  final ServiceRequest request;
  final bool office;

  @override
  ConsumerState<_ReplyBar> createState() => _ReplyBarState();
}

class _ReplyBarState extends ConsumerState<_ReplyBar> {
  bool _note = false;

  EntryBy get _by => !widget.office ? EntryBy.client : (_note ? EntryBy.note : EntryBy.office);

  Future<void> _add({String text = '', List<PickedFile> files = const []}) async {
    final reply = ref.read(threadReplyProvider);
    final to = reply != null && reply.$1 == widget.request.id ? reply.$2.id : null;
    ref.read(threadReplyProvider.notifier).clear();
    await ref
        .read(requestsProvider.notifier)
        .addLine(widget.request.id, by: _by, text: text, files: files, replyTo: to);
  }

  /// One button: done, or open again (owner 2026-11-24: no 4 steps).
  Future<void> _toggleDone() async {
    final step = widget.request.status == RequestStatus.done
        ? RequestStatus.working
        : RequestStatus.done;
    await ref
        .read(requestsProvider.notifier)
        .addLine(widget.request.id, by: EntryBy.status, status: step);
  }

  /// Round 16: decline the request with a reason; the client reads it in the
  /// request and the request is closed.
  Future<void> _reject() async {
    final t = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final reasons = [t.rejectR1, t.rejectR2, t.rejectR3];
    var picked = 0;
    final note = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) => AlertDialog(
          title: Text(t.rejectTitle),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              for (var i = 0; i < reasons.length; i++)
                ListTile(
                    key: Key('reject-r$i'),
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(picked == i ? Icons.radio_button_checked : Icons.radio_button_off,
                        color: AppColors.primary),
                    title: Text(reasons[i]),
                    onTap: () => set(() => picked = i)),
              TextField(
                  key: const Key('reject-note'),
                  controller: note,
                  maxLines: 2,
                  decoration: InputDecoration(hintText: t.rejectNote)),
            ]),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(t.cancel)),
            FilledButton(
                key: const Key('reject-send'),
                onPressed: () => Navigator.pop(ctx, true),
                child: Text(t.rejectSend)),
          ],
        ),
      ),
    );
    final extra = note.text.trim();
    note.dispose();
    if (ok != true) return;
    final n = ref.read(requestsProvider.notifier);
    await n.addLine(widget.request.id,
        by: EntryBy.office,
        text: '$rejectMark\n${t.rejectedLine}\n${reasons[picked]}${extra.isEmpty ? '' : '\n$extra'}');
    await n.addLine(widget.request.id, by: EntryBy.status, status: RequestStatus.done);
    messenger.showSnackBar(SnackBar(content: Text(t.rejectedDone)));
  }

  /// Round 13: ask this client for the power of attorney, inside the request.
  Future<void> _askVollmacht() async {
    final t = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    if (!vollmachtPending(widget.request)) {
      await ref.read(requestsProvider.notifier).addLine(widget.request.id,
          by: EntryBy.office, text: '$vollmachtMark\n${t.vmNeededText}');
    }
    messenger.showSnackBar(SnackBar(content: Text(t.vmAsked)));
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final done = widget.request.status == RequestStatus.done;
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.card,
        border: Border(top: BorderSide(color: AppColors.line)),
      ),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        if (widget.office)
          Container(
            color: Colors.white,
            padding: const EdgeInsets.fromLTRB(8, 6, 8, 2),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              SizedBox(
                width: double.infinity,
                child: SegmentedButton<bool>(
                  segments: [
                    ButtonSegment(value: false, label: Text(t.asOffice)),
                    ButtonSegment(value: true, label: Text(t.asNote, key: const Key('as-note'))),
                  ],
                  selected: {_note},
                  showSelectedIcon: false,
                  onSelectionChanged: (v) => setState(() => _note = v.first),
                ),
              ),
              Row(children: [
                // Round 16 (owner): ONE "إجراء" button, the choices in a menu.
                PopupMenuButton<String>(
                  key: const Key('act-menu'),
                  tooltip: t.actMenu,
                  onSelected: (v) {
                    switch (v) {
                      case 'papers':
                        askForPapers(context, ref, widget.request);
                      case 'vm':
                        _askVollmacht();
                      case 'offer':
                        sendOffer(context, ref, widget.request);
                      case 'reject':
                        _reject();
                    }
                  },
                  itemBuilder: (_) => [
                    PopupMenuItem(
                        key: const Key('papers-ask'),
                        value: 'papers',
                        child: ListTile(leading: const Icon(Icons.post_add), title: Text(t.papersAsk))),
                    PopupMenuItem(
                        key: const Key('offer-new'),
                        value: 'offer',
                        child: ListTile(leading: const Icon(Icons.sell_outlined), title: Text(t.offerSend))),
                    PopupMenuItem(
                        key: const Key('vm-ask'),
                        value: 'vm',
                        child: ListTile(leading: const Icon(Icons.draw_outlined), title: Text(t.vmAsk))),
                    // Round 18/19 (owner): no "حوّلها لقضية مع محامي" and no
                    // "سجّل أوراق انبعتت للمحامي" in the office menu.
                    PopupMenuItem(
                        key: const Key('reject-act'),
                        value: 'reject',
                        child: ListTile(
                            leading: const Icon(Icons.block, color: AppColors.error),
                            title: Text(t.rejectAct, style: const TextStyle(color: AppColors.error)))),
                  ],
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      const Icon(Icons.tune, color: AppColors.primary),
                      const SizedBox(width: 6),
                      Text(t.actMenu,
                          style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w700)),
                    ]),
                  ),
                ),
                Expanded(
                  child: Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: TextButton.icon(
                      key: const Key('move-step'),
                      onPressed: _toggleDone,
                      icon: Icon(done ? Icons.replay : Icons.check_circle_outline),
                      label: Text(done ? t.reqReopen : t.reqMarkDone,
                          maxLines: 1, overflow: TextOverflow.ellipsis),
                    ),
                  ),
                ),
              ]),
            ]),
          ),
        // Round 18: the line being answered, above the writing box.
        if (ref.watch(threadReplyProvider) case (final rid, final quoted) when rid == widget.request.id)
          Container(
            key: const Key('reply-preview'),
            padding: const EdgeInsets.fromLTRB(12, 10, 4, 2),
            decoration: const BoxDecoration(
              color: AppColors.card,
              border: Border(top: BorderSide(color: AppColors.line)),
            ),
            child: Row(children: [
              Expanded(child: LineQuote(entry: quoted, onDark: false)),
              IconButton(
                key: const Key('reply-cancel'),
                onPressed: () => ref.read(threadReplyProvider.notifier).clear(),
                icon: const Icon(Icons.close, color: AppColors.muted),
              ),
            ]),
          ),
        // The same writing and voice bar as the chat (round 13).
        ThreadComposer(
          office: widget.office,
          draftName: 'reply_${widget.request.id}',
          hint: widget.office ? (_note ? t.asNote : t.asOffice) : t.threadHint,
          onSend: (text, files) => _add(text: text, files: files),
          onVoice: (file, seconds, wave) => _add(files: [file]),
        ),
      ]),
    );
  }
}

/// Lines this person removed from their own phone (owner 2026-11-24:
/// "حذف الرسائل"). Only hidden here; the office keeps its copy.
final threadHiddenProvider = NotifierProvider<ThreadHidden, Set<String>>(ThreadHidden.new);

class ThreadHidden extends Notifier<Set<String>> {
  static const key = 'thread_hidden_v1';

  @override
  Set<String> build() => {...?ref.watch(sharedPreferencesProvider).getStringList(key)};

  Future<void> hide(String id) async {
    final next = {...state, id};
    await ref.read(sharedPreferencesProvider).setStringList(key, next.toList());
    state = next;
  }
}

/// Round 18 (owner "متل واتساب"): swipe = answer; long press = answer,
/// copy, delete from my phone (the other side keeps its copy).
class _LineActions extends ConsumerWidget {
  const _LineActions({required this.request, required this.entry, required this.office, required this.child});

  final ServiceRequest request;
  final RequestEntry entry;
  final bool office;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    void reply() => ref.read(threadReplyProvider.notifier).set(request.id, entry);
    return SwipeToReply(
      key: ValueKey('swipe-${entry.id}'),
      onReply: reply,
      child: GestureDetector(
        onLongPress: () async {
          final t = AppLocalizations.of(context);
          final messenger = ScaffoldMessenger.of(context);
          final text = shownLineText(t, entry.text);
          final pick = await showModalBottomSheet<String>(
            context: context,
            useRootNavigator: true,
            showDragHandle: true,
            builder: (c) => SafeArea(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                ListTile(
                  key: const Key('line-reply'),
                  leading: const Icon(Icons.reply, color: AppColors.primary),
                  title: Text(t.chatReply),
                  onTap: () => Navigator.pop(c, 'reply'),
                ),
                if (text.isNotEmpty)
                  ListTile(
                    key: const Key('line-copy'),
                    leading: const Icon(Icons.copy, color: AppColors.primary),
                    title: Text(t.chatCopy),
                    onTap: () => Navigator.pop(c, 'copy'),
                  ),
                ListTile(
                  key: const Key('line-delete'),
                  leading: const Icon(Icons.delete_outline, color: AppColors.error),
                  title: Text(t.chatDelete, style: const TextStyle(color: AppColors.error)),
                  onTap: () => Navigator.pop(c, 'delete'),
                ),
              ]),
            ),
          );
          switch (pick) {
            case 'reply':
              reply();
            case 'copy':
              await Clipboard.setData(ClipboardData(text: text));
              messenger.showSnackBar(SnackBar(content: Text(t.chatCopied)));
            case 'delete':
              await ref.read(threadHiddenProvider.notifier).hide(entry.id);
          }
        },
        child: child,
      ),
    );
  }
}

/// The line being answered in the open request (one request at a time).
final threadReplyProvider = NotifierProvider<ThreadReply, (String, RequestEntry)?>(ThreadReply.new);

class ThreadReply extends Notifier<(String, RequestEntry)?> {
  @override
  (String, RequestEntry)? build() => null;

  void set(String requestId, RequestEntry e) => state = (requestId, e);
  void clear() => state = null;
}

/// Marks the request as seen when it opens and whenever a new line from the
/// other side arrives while it is open.
class _SeenMark extends ConsumerStatefulWidget {
  const _SeenMark({required this.request, required this.office});

  final ServiceRequest request;
  final bool office;

  @override
  ConsumerState<_SeenMark> createState() => _SeenMarkState();
}

class _SeenMarkState extends ConsumerState<_SeenMark> {
  DateTime? _marked;

  void _mark() {
    final last = lastFromOther(widget.request, office: widget.office) ?? widget.request.createdAt;
    if (_marked != null && !last.isAfter(_marked!)) return;
    _marked = last;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(requestsProvider.notifier).markSeen(widget.request.id, office: widget.office);
    });
  }

  @override
  void initState() {
    super.initState();
    _mark();
  }

  @override
  void didUpdateWidget(covariant _SeenMark old) {
    super.didUpdateWidget(old);
    _mark();
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

/// Round 18 (owner): delete my request (before the office starts, or the
/// price did not suit me). Soft on the server; the office sees "الزبون حذفه".
Future<void> _deleteRequest(BuildContext context, WidgetRef ref, ServiceRequest r) async {
  final t = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.of(context);
  final router = GoRouter.of(context);
  final yes = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(t.reqDeleteAsk),
      content: Text(t.reqDeleteSub),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c, false), child: Text(t.cancel)),
        FilledButton(
          key: const Key('req-delete-yes'),
          style: FilledButton.styleFrom(backgroundColor: AppColors.error),
          onPressed: () => Navigator.pop(c, true),
          child: Text(t.reqDelete),
        ),
      ],
    ),
  );
  if (yes != true) return;
  try {
    await ref.read(requestsProvider.notifier).delete(r.id);
    messenger.showSnackBar(SnackBar(content: Text(t.reqDeleted)));
    if (router.canPop()) {
      router.pop();
    } else {
      router.go('/requests');
    }
  } on RequestDeleteException catch (e) {
    messenger.showSnackBar(SnackBar(content: Text(e.notReady ? t.reqDeleteNotReady : t.reqDeleteRefused)));
  }
}

/// One tap after "خلص ✓" (owner 2026-11-24). The office sees the answer.
class _Rating extends ConsumerWidget {
  const _Rating({required this.request, required this.office});

  final ServiceRequest request;
  final bool office;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final r = request.rating;
    if (office) {
      if (r == null) return const SizedBox.shrink();
      return Padding(
        padding: const EdgeInsets.only(top: 10),
        child: Text(r > 0 ? t.rateGotUp : t.rateGotDown,
            key: const Key('rating-office'), style: const TextStyle(fontWeight: FontWeight.w700)),
      );
    }
    Widget thumb(int v, IconData on, IconData off) => IconButton.filledTonal(
          key: ValueKey('rate-$v'),
          iconSize: 30,
          onPressed: r != null ? null : () => ref.read(requestsProvider.notifier).rate(request.id, v),
          icon: Icon(r == v ? on : off, color: v > 0 ? AppColors.ok : AppColors.error),
        );
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: AppCard(
        child: Row(children: [
          Expanded(
            child: Text(r == null ? t.rateAsk : t.rateThanks,
                style: const TextStyle(fontWeight: FontWeight.w700)),
          ),
          if (r == null || r > 0) thumb(1, Icons.thumb_up, Icons.thumb_up_outlined),
          const SizedBox(width: 6),
          if (r == null || r < 0) thumb(-1, Icons.thumb_down, Icons.thumb_down_outlined),
        ]),
      ),
    );
  }
}
