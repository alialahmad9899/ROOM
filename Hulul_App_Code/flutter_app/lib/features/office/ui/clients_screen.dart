import '../../../core/widgets/hulul_mark.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/berlin_time.dart' show berlinNow;
import '../../../core/design/hulul_design.dart';
import '../../../core/format.dart';
import '../../../core/router/app_router.dart' show SettingsIconButton;
import '../../../core/server_config.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/state_views.dart';
import '../../../l10n/app_localizations.dart';
import '../../arrange/data/appointment_request.dart';
import '../../arrange/data/arrange_repository.dart';
import '../../arrange/ui/arrange_labels.dart';
import '../../call/data/call_providers.dart';
import '../../chat/data/chat_repository.dart';
import '../../chat/data/client_thread.dart';
import '../../chat/data/supabase_chat_repository.dart' show OfficeConversation;
import 'office_profile.dart';
import '../../chat/ui/chat_screen.dart' show officeConversationsProvider;
import 'office_message.dart';
import 'office_numbers.dart';
import '../../consult/data/booking.dart';
import '../../consult/data/bookings_repository.dart';
import '../../consult/ui/bookings_screen.dart' show BookingCard, bookingUpcoming, bookingWaitsPayment;
import '../../consult/ui/consult_labels.dart';
import '../../documents/data/attachment.dart';
import '../../documents/ui/attachments_widgets.dart';
import '../../interpret/data/interpret_request.dart';
import '../../interpret/ui/interpret_screen.dart' show InterpretCard;
import '../../requests/data/requests_repository.dart';
import '../../requests/data/service_request.dart';
import '../../requests/domain/request_rules.dart';
import '../../requests/ui/request_widgets.dart' show agencyLabel;
import '../../requests/ui/requests_screen.dart' show ArrangeCard, RequestCard;
import '../../subscription/data/subscription_state.dart';
import '../../subscription/domain/plan_rules.dart';

/// Owner 2026-12-01 + round 13: ONE file per client (requests, appointments,
/// chat, papers), and a "today" page that shows only what needs the office.

/// One client as the office sees them.
class ClientSummary {
  ClientSummary(this.id, this.name);
  final String id;
  String name;
  String phone = '';
  final requests = <ServiceRequest>[];
  final bookings = <Booking>[];
  bool waiting = false; // client wrote last
  DateTime last = DateTime(2000);

  int get open => requests.where((r) => r.status != RequestStatus.done).length;

  /// The office has to do something for this client.
  bool get needsOffice =>
      waiting ||
      bookings.any((b) => b.status == BookingStatus.awaitingPayment && bookingUpcoming(b, berlinNow())) ||
      requests.any((r) => turnOf(r) == Turn.fresh);
}

/// One short line: what comes next with this client.
String clientNextLine(BuildContext context, ClientSummary c) {
  final t = AppLocalizations.of(context);
  if (c.waiting) return t.nextWaitReply;
  final now = berlinNow();
  final next = [for (final b in c.bookings) if (bookingUpcoming(b, now)) b]
    ..sort((a, b) => a.start.compareTo(b.start));
  if (next.isNotEmpty) {
    return t.nextAppt(westernDigits('${dayLabel(context, next.first.start)} ${hm(context, next.first.start)}'));
  }
  if (c.requests.any((r) => turnOf(r) == Turn.fresh)) return t.nextNewRequest;
  if (c.requests.any((r) => turnOf(r, onFile: vollmachtOnFile(c.requests, r)) == Turn.client)) {
    return t.nextWaitClient;
  }
  return t.nextNothing;
}

final officeClientsProvider = Provider.autoDispose<List<ClientSummary>>((ref) {
  final map = <String, ClientSummary>{};
  ClientSummary of(String id, [String name = '', String phone = '']) {
    final s = map.putIfAbsent(id, () => ClientSummary(id, name));
    if (s.name.isEmpty) s.name = name;
    if (s.phone.isEmpty) s.phone = phone;
    return s;
  }

  for (final c in ref.watch(officeConversationsProvider).value ?? const <OfficeConversation>[]) {
    final s = of(c.clientId, c.name)..waiting = c.fromClient;
    if (c.at.isAfter(s.last)) s.last = c.at;
  }
  for (final r in ref.watch(requestsProvider).value ?? const <ServiceRequest>[]) {
    final id = r.clientId;
    if (id == null) continue;
    final s = of(id, r.clientName, r.clientPhone)..requests.add(r);
    if (r.createdAt.isAfter(s.last)) s.last = r.createdAt;
  }
  for (final b in ref.watch(bookingsProvider).value ?? const <Booking>[]) {
    final id = b.userId;
    if (id == null) continue;
    // A client who only booked a consultation has a file too.
    final s = of(id, b.clientName, b.clientPhone)..bookings.add(b);
    if (b.createdAt.isAfter(s.last)) s.last = b.createdAt;
  }
  final list = map.values.toList()
    ..sort((a, b) {
      if (a.needsOffice != b.needsOffice) return a.needsOffice ? -1 : 1;
      return b.last.compareTo(a.last);
    });
  return list;
});

/// Admin app "اليوم": only what needs action now, each line opens the item.
/// The administration home is a live work queue, not a client-style home.
class OfficeDashboard extends ConsumerWidget {
  const OfficeDashboard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final clients = ref.watch(officeClientsProvider);
    final reqs = ref.watch(requestsProvider).value ?? const <ServiceRequest>[];
    final books = [...ref.watch(bookingsProvider).value ?? const <Booking>[]]
      ..sort((a, b) => a.start.compareTo(b.start));
    final arranged = ref.watch(arrangeProvider).value ?? const <AppointmentRequest>[];
    final interpret = ref.watch(interpretProvider);
    final now = berlinNow();

    bool today(DateTime date) =>
        date.year == now.year && date.month == now.month && date.day == now.day;

    String who(Booking booking) {
      final name =
          clients.where((client) => client.id == booking.userId).firstOrNull?.name ??
              booking.clientName;
      return name.isEmpty ? t.callClient : name;
    }

    Widget bookingLine(Booking booking, IconData icon) => _Line(
          key: ValueKey('today-booking-${booking.id}'),
          icon: icon,
          title: who(booking),
          sub: westernDigits(
            '${dayLabel(context, booking.start)} ${hm(context, booking.start)} · ${modeLabel(t, booking.mode)}',
          ),
          onTap: () => context.push('/booking/${booking.id}'),
        );

    final paymentWait = books.where((booking) =>
        (booking.status == BookingStatus.awaitingPayment ||
            bookingWaitsPayment(booking)) &&
        bookingUpcoming(booking, now)).toList();

    final todayBookings = books.where((booking) =>
        booking.status == BookingStatus.confirmed &&
        today(booking.start) &&
        bookingUpcoming(booking, now)).toList();

    final waitingClients = clients.where((client) => client.waiting).toList();
    final freshRequests = reqs.where((request) => turnOf(request) == Turn.fresh).toList();

    final sections = <(String, List<Widget>)>[
      (
        t.todayConfirm,
        [
          for (final booking in paymentWait)
            bookingLine(booking, Icons.event_available_outlined),
        ],
      ),
      (
        t.todayCalls,
        [
          for (final booking in todayBookings)
            bookingLine(
              booking,
              booking.mode == ConsultMode.call
                  ? Icons.call_outlined
                  : Icons.storefront_outlined,
            ),
        ],
      ),
      (
        t.todayReply,
        [
          for (final client in waitingClients)
            _Line(
              key: ValueKey('today-chat-${client.id}'),
              icon: Icons.mark_chat_unread_outlined,
              title: client.name.isEmpty ? t.callClient : client.name,
              sub: t.nextWaitReply,
              onTap: () => context.push('/client/${client.id}?tab=appointments'),
            ),
        ],
      ),
      (
        t.todayRequests,
        [
          for (final request in freshRequests)
            _Line(
              key: ValueKey('today-request-${request.id}'),
              icon: Icons.assignment_outlined,
              title: request.clientName.isEmpty ? request.title : request.clientName,
              sub: '${agencyLabel(t, request.agency)} · ${request.title}',
              onTap: () => context.push('/request/${request.id}'),
            ),
        ],
      ),
      (
        t.todayArrange,
        [
          for (final item in arranged)
            if (item.status == ArrangeStatus.searching)
              _Line(
                key: ValueKey('today-arrange-${item.id}'),
                icon: Icons.event_note_outlined,
                title: categoryLabel(t, item.category),
                sub: item.reason,
                onTap: () => context.push('/arranged/${item.id}'),
              ),
        ],
      ),
      (
        t.todayInterpret,
        [
          for (final request in interpret)
            if (request.status == InterpretStatus.searching)
              InterpretCard(request: request),
        ],
      ),
    ];

    final hasWork = sections.any((section) => section.$2.isNotEmpty);
    final localeDate = MaterialLocalizations.of(context).formatMediumDate(now);

    return Scaffold(
      backgroundColor: HululDesign.officeCanvas,
      appBar: AppBar(
        backgroundColor: HululDesign.officeCanvas,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const HululMark(key: Key('admin-logo'), height: 27),
            const SizedBox(width: 10),
            Flexible(
              child: Text(
                t.officeDashTitle,
                style: const TextStyle(
                  color: HululDesign.officeInk,
                  fontWeight: FontWeight.w800,
                  fontSize: 18,
                ),
              ),
            ),
          ],
        ),
        actions: const [SettingsIconButton(), SizedBox(width: 8)],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref
            ..invalidate(requestsProvider)
            ..invalidate(bookingsProvider)
            ..invalidate(arrangeProvider)
            ..invalidate(officeConversationsProvider);
        },
        child: ListView(
          padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 28),
          children: [
            Text(
              localeDate,
              style: const TextStyle(
                color: HululDesign.officeMuted,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              t.officeDashTitle,
              style: const TextStyle(
                color: HululDesign.officeInk,
                fontSize: 25,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 15),
            Row(
              children: [
                Expanded(
                  child: HululDashboardMetric(
                    label: t.todayRequests,
                    value: westernDigits('${freshRequests.length}'),
                    note: t.nextNewRequest,
                    accent: HululDesign.officePrimary,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: HululDashboardMetric(
                    label: t.todayReply,
                    value: westernDigits('${waitingClients.length}'),
                    note: t.nextWaitReply,
                    accent: HululDesign.officeWarning,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: HululDashboardMetric(
                    label: t.todayCalls,
                    value: westernDigits('${todayBookings.length}'),
                    note: t.todayCalls,
                    accent: HululDesign.officeAccent,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Existing office statistics and directory checks remain connected.
            const OfficeNumbersPanel(),
            const SizedBox(height: 20),

            HululSectionHeading(
              title: t.todayRequests,
              description: hasWork ? t.officeDashTitle : t.todayNothing,
              color: HululDesign.officeInk,
              mutedColor: HululDesign.officeMuted,
            ),

            if (!hasWork)
              HululPanel(
                key: const Key('today-nothing'),
                color: HululDesign.officeSurface,
                borderColor: HululDesign.officeLine,
                child: Row(
                  children: [
                    const Icon(
                      Icons.task_alt_rounded,
                      color: HululDesign.officeSuccess,
                      size: 25,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        t.todayNothing,
                        style: const TextStyle(
                          color: HululDesign.officeInk,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

            for (final section in sections)
              if (section.$2.isNotEmpty) ...[
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        section.$1,
                        style: const TextStyle(
                          color: HululDesign.officeInk,
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    HululStatusTag(
                      label: westernDigits('${section.$2.length}'),
                      foreground: HululDesign.officePrimary,
                      background: const Color(0xFFE1EAF1),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                if (section.$2.every((widget) => widget is _Line))
                  HululPanel(
                    padding: EdgeInsets.zero,
                    color: HululDesign.officeSurface,
                    borderColor: HululDesign.officeLine,
                    child: Column(
                      children: [
                        for (var i = 0; i < section.$2.length; i++) ...[
                          section.$2[i],
                          if (i < section.$2.length - 1)
                            const Padding(
                              padding: EdgeInsetsDirectional.only(start: 64, end: 14),
                              child: Divider(
                                height: 1,
                                color: HululDesign.officeLine,
                              ),
                            ),
                        ],
                      ],
                    ),
                  )
                else
                  for (final widget in section.$2) ...[
                    widget,
                    const SizedBox(height: 8),
                  ],
              ],
          ],
        ),
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line({
    super.key,
    required this.icon,
    required this.title,
    required this.sub,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String sub;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => HululActionRow(
        icon: icon,
        title: title,
        detail: sub,
        onTap: onTap,
        accent: HululDesign.officePrimary,
        iconBackground: HululDesign.officeRaised,
        titleColor: HululDesign.officeInk,
        detailColor: HululDesign.officeMuted,
        padding: const EdgeInsetsDirectional.fromSTEB(13, 12, 13, 12),
      );
}

class ClientsScreen extends ConsumerStatefulWidget {
  const ClientsScreen({super.key});

  @override
  ConsumerState<ClientsScreen> createState() => _ClientsScreenState();
}

class _ClientsScreenState extends ConsumerState<ClientsScreen> {
  String _q = '';

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final query = _q.trim().toLowerCase();
    final all = ref.watch(officeClientsProvider);
    final list = [
      for (final client in all)
        if (query.isEmpty ||
            client.name.toLowerCase().contains(query) ||
            client.phone.toLowerCase().contains(query))
          client,
    ];
    final waiting = all.where((client) => client.needsOffice).length;

    return Scaffold(
      backgroundColor: HululDesign.officeCanvas,
      appBar: AppBar(
        backgroundColor: HululDesign.officeCanvas,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: Text(
          t.officeClients,
          style: const TextStyle(
            color: HululDesign.officeInk,
            fontWeight: FontWeight.w800,
          ),
        ),
        actions: const [SettingsIconButton(), SizedBox(width: 8)],
      ),
      body: ListView(
        padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 26),
        children: [
          Row(
            children: [
              Expanded(
                child: HululDashboardMetric(
                  label: t.officeClients,
                  value: westernDigits('${all.length}'),
                  note: t.officeDashTitle,
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: HululDashboardMetric(
                  label: t.todayReply,
                  value: westernDigits('$waiting'),
                  note: t.nextWaitReply,
                  accent: HululDesign.officeWarning,
                ),
              ),
            ],
          ),
          const SizedBox(height: 15),
          HululPanel(
            padding: const EdgeInsetsDirectional.fromSTEB(12, 1, 12, 1),
            color: HululDesign.officeSurface,
            borderColor: HululDesign.officeLine,
            child: TextField(
              key: const Key('clients-search'),
              onChanged: (value) => setState(() => _q = value),
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                prefixIcon: const Icon(
                  Icons.search,
                  color: HululDesign.officeMuted,
                ),
                hintText: t.officeClientsSearch,
                hintStyle: const TextStyle(
                  color: HululDesign.officeMuted,
                  fontSize: 13,
                ),
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
              ),
            ),
          ),
          const SizedBox(height: 18),
          HululSectionHeading(
            title: t.officeClients,
            description: query.isEmpty ? t.officeDashTitle : t.officeClientsSearch,
            color: HululDesign.officeInk,
            trailing: HululStatusTag(
              label: westernDigits('${list.length}'),
              foreground: HululDesign.officePrimary,
              background: HululDesign.officeRaised,
            ),
          ),
          if (list.isEmpty)
            HululPanel(
              color: HululDesign.officeSurface,
              borderColor: HululDesign.officeLine,
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  const Icon(
                    Icons.person_search_outlined,
                    color: HululDesign.officeMuted,
                    size: 30,
                  ),
                  const SizedBox(height: 9),
                  Text(
                    t.clientFileNone,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: HululDesign.officeMuted,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
          for (final client in list) ...[
            const SizedBox(height: 8),
            HululPanel(
              key: ValueKey('client-${client.id}'),
              padding: const EdgeInsets.all(13),
              color: HululDesign.officeSurface,
              borderColor: client.needsOffice
                  ? const Color(0xFFC9D7E2)
                  : HululDesign.officeLine,
              onTap: () => context.push('/client/${client.id}'),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 23,
                    backgroundColor: HululDesign.officeRaised,
                    child: Text(
                      client.name.isEmpty ? '?' : client.name.characters.first,
                      style: const TextStyle(
                        color: HululDesign.officePrimary,
                        fontWeight: FontWeight.w800,
                        fontSize: 17,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          client.name.isEmpty ? t.callClient : client.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: HululDesign.officeInk,
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        if (client.phone.isNotEmpty) ...[
                          const SizedBox(height: 3),
                          Text(
                            ltrIsolate(client.phone),
                            textDirection: TextDirection.ltr,
                            style: const TextStyle(
                              color: HululDesign.officeMuted,
                              fontSize: 11,
                            ),
                          ),
                        ],
                        const SizedBox(height: 5),
                        Text(
                          clientNextLine(context, client),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: client.needsOffice
                                ? HululDesign.officeWarning
                                : HululDesign.officeMuted,
                            fontSize: 11,
                            height: 1.35,
                            fontWeight: client.needsOffice
                                ? FontWeight.w800
                                : FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(
                    Directionality.of(context) == TextDirection.rtl
                        ? Icons.chevron_left
                        : Icons.chevron_right,
                    color: HululDesign.officeMuted,
                    size: 21,
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// One client's file: everything about one person in four tabs. Pages opened
/// from here lie on top, so "back" returns to the file (owner 2026-12-03).
class ClientFileScreen extends ConsumerWidget {
  const ClientFileScreen({super.key, required this.clientId, this.tab});

  final String clientId;
  final String? tab;

  // Keep the current tab destinations and compatibility behavior.
  static const tabs = ['requests', 'appointments', 'papers'];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final found = ref.watch(officeClientsProvider).where((client) => client.id == clientId);
    if (found.isEmpty) {
      final loading = ref.watch(requestsProvider).isLoading ||
          ref.watch(bookingsProvider).isLoading ||
          ref.watch(officeConversationsProvider).isLoading;
      if (loading) {
        return Scaffold(
          backgroundColor: HululDesign.officeCanvas,
          appBar: AppBar(backgroundColor: HululDesign.officeCanvas),
          body: const LoadingView(),
        );
      }
      return Scaffold(
        backgroundColor: HululDesign.officeCanvas,
        appBar: AppBar(backgroundColor: HululDesign.officeCanvas),
        body: EmptyView(message: t.clientFileNone),
      );
    }

    final client = found.firstOrNull ?? ClientSummary(clientId, '');
    final name = client.name.isEmpty ? t.callClient : client.name;
    final canCall = serverConfigured &&
        (ref.watch(officeCallNowProvider(client.id)).value ?? false);
    final start = tabs.indexOf(
      tab == 'chat' ? 'appointments' : (tab ?? 'requests'),
    );

    return DefaultTabController(
      length: tabs.length,
      initialIndex: start < 0 ? 0 : start,
      child: Scaffold(
        backgroundColor: HululDesign.officeCanvas,
        appBar: AppBar(
          backgroundColor: HululDesign.officeCanvas,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          titleSpacing: 16,
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: HululDesign.officeInk,
                  fontWeight: FontWeight.w800,
                  fontSize: 16,
                ),
              ),
              Text(
                [
                  if (client.phone.isNotEmpty) ltrIsolate(client.phone),
                  clientNextLine(context, client),
                ].join(' · '),
                key: const Key('client-next'),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: client.needsOffice
                      ? HululDesign.officeWarning
                      : HululDesign.officeMuted,
                  fontSize: 10,
                  fontWeight:
                      client.needsOffice ? FontWeight.w800 : FontWeight.w500,
                ),
              ),
            ],
          ),
          actions: [
            if (canCall)
              IconButton(
                key: const Key('client-call'),
                tooltip: t.callButton,
                icon: const Icon(
                  Icons.call,
                  color: HululDesign.officeSuccess,
                ),
                onPressed: () =>
                    context.push('/call-out/${client.id}', extra: client.name),
              )
            else if (client.phone.isNotEmpty)
              IconButton(
                key: const Key('client-phone'),
                tooltip: t.call,
                icon: const Icon(
                  Icons.phone_outlined,
                  color: HululDesign.officePrimary,
                ),
                onPressed: () => launchUrl(
                  Uri(scheme: 'tel', path: client.phone),
                ),
              ),
            const SizedBox(width: 4),
          ],
          bottom: TabBar(
            labelPadding: EdgeInsets.zero,
            indicatorColor: HululDesign.officePrimary,
            indicatorWeight: 3,
            labelColor: HululDesign.officePrimary,
            unselectedLabelColor: HululDesign.officeMuted,
            tabs: [
              Tab(key: const Key('ct-requests'), text: t.clientFileRequests),
              Tab(key: const Key('ct-appointments'), text: t.clientFileBookings),
              Tab(key: const Key('client-papers'), text: t.clientFilePapers),
            ],
          ),
        ),
        body: TabBarView(
          physics: const NeverScrollableScrollPhysics(),
          children: [
            _RequestsTab(client: client),
            _AppointmentsTab(client: client),
            _PapersTab(client: client),
          ],
        ),
      ),
    );
  }
}

Widget _none(AppLocalizations t) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: HululPanel(
        color: HululDesign.officeSurface,
        borderColor: HululDesign.officeLine,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 22),
        child: Column(
          children: [
            const Icon(
              Icons.inbox_outlined,
              size: 27,
              color: HululDesign.officeMuted,
            ),
            const SizedBox(height: 8),
            Text(
              t.clientFileNone,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: HululDesign.officeMuted,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );

class _RequestsTab extends ConsumerWidget {
  const _RequestsTab({required this.client});
  final ClientSummary client;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final interpret = [
      for (final request in ref.watch(interpretProvider))
        if (request.userId == client.id) request,
    ];

    return ListView(
      padding: const EdgeInsetsDirectional.fromSTEB(14, 14, 14, 22),
      children: [
        if (serverConfigured) ...[
          _SubscriptionCard(clientId: client.id),
          const SizedBox(height: 11),
        ],
        HululPanel(
          padding: EdgeInsets.zero,
          color: HululDesign.officeSurface,
          borderColor: HululDesign.officeLine,
          child: Column(
            children: [
              HululActionRow(
                key: const Key('client-all-papers'),
                icon: Icons.folder_copy_outlined,
                title: t.clientAllPapers,
                detail: t.clientFilePapers,
                accent: HululDesign.officePrimary,
                iconBackground: HululDesign.officeRaised,
                titleColor: HululDesign.officeInk,
                detailColor: HululDesign.officeMuted,
                onTap: () => DefaultTabController.of(context).animateTo(
                  ClientFileScreen.tabs.indexOf('papers'),
                ),
              ),
              const Padding(
                padding: EdgeInsetsDirectional.only(start: 68, end: 14),
                child: Divider(height: 1, color: HululDesign.officeLine),
              ),
              HululActionRow(
                key: const Key('client-new-message'),
                icon: Icons.outgoing_mail,
                title: t.officeMsgTitle,
                detail: t.clientFileRequests,
                accent: HululDesign.officePrimary,
                iconBackground: HululDesign.officeRaised,
                titleColor: HululDesign.officeInk,
                detailColor: HululDesign.officeMuted,
                onTap: () => officeMessageClient(context, ref, client.id),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        HululSectionHeading(
          title: t.clientFileRequests,
          color: HululDesign.officeInk,
          trailing: HululStatusTag(
            label: westernDigits('${client.requests.length + interpret.length}'),
            foreground: HululDesign.officePrimary,
            background: HululDesign.officeRaised,
          ),
        ),
        if (client.requests.isEmpty && interpret.isEmpty) _none(t),
        for (final request in sortRequests(client.requests)) ...[
          RequestCard(request: request),
          const SizedBox(height: 9),
        ],
        if (interpret.isNotEmpty) ...[
          const SizedBox(height: 12),
          HululSectionHeading(
            title: t.myInterpret,
            color: HululDesign.officeInk,
          ),
          for (final request in interpret) ...[
            InterpretCard(request: request),
            const SizedBox(height: 9),
          ],
        ],
      ],
    );
  }
}

class _AppointmentsTab extends ConsumerWidget {
  const _AppointmentsTab({required this.client});
  final ClientSummary client;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final arranged = [
      for (final item in ref.watch(arrangeProvider).value ?? const <AppointmentRequest>[])
        if (item.userId == client.id) item,
    ];
    final now = berlinNow();
    final sorted = [...client.bookings]
      ..sort((a, b) => a.start.compareTo(b.start));
    final ordered = [
      for (final booking in sorted)
        if (bookingUpcoming(booking, now)) booking,
      for (final booking in sorted.reversed)
        if (!bookingUpcoming(booking, now)) booking,
    ];

    return ListView(
      padding: const EdgeInsetsDirectional.fromSTEB(14, 14, 14, 22),
      children: [
        HululSectionHeading(
          title: t.clientFileBookings,
          color: HululDesign.officeInk,
          trailing: HululStatusTag(
            label: westernDigits('${ordered.length + arranged.length}'),
            foreground: HululDesign.officePrimary,
            background: HululDesign.officeRaised,
          ),
        ),
        if (ordered.isEmpty && arranged.isEmpty) _none(t),
        for (final booking in ordered) ...[
          BookingCard(booking: booking, office: true),
          const SizedBox(height: 9),
        ],
        if (arranged.isNotEmpty) ...[
          const SizedBox(height: 13),
          HululSectionHeading(
            title: t.officeArrange,
            color: HululDesign.officeInk,
          ),
          for (final item in arranged) ...[
            HululPanel(
              key: ValueKey('arranged-${item.id}'),
              padding: EdgeInsets.zero,
              color: HululDesign.officeSurface,
              borderColor: HululDesign.officeLine,
              onTap: () => context.push('/arranged/${item.id}'),
              child: ArrangeCard(request: item, office: true),
            ),
            const SizedBox(height: 9),
          ],
        ],
      ],
    );
  }
}

/// Everything the client sent, grouped by where it was sent. Wallet papers
/// stay on the client's phone (PIN) and never show here.
class _PapersTab extends ConsumerWidget {
  const _PapersTab({required this.client});
  final ClientSummary client;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final messages =
        ref.watch(clientThreadProvider(client.id)).value ?? const <ChatMessage>[];
    final groups = <String, (List<Attachment>, String?)>{};

    for (final request in sortRequests(client.requests)) {
      final files = [
        ...request.attachments,
        for (final entry in request.entries)
          if (entry.by == EntryBy.client) ...entry.files,
      ];
      if (files.isNotEmpty) {
        final seen = <String>{};
        groups[t.papersFromRequest(request.title)] = (
          [for (final file in files) if (seen.add(file.id)) file],
          '/request/${request.id}',
        );
      }
    }

    // Shared wallet details remain lines; private wallet content stays locked
    // on the client's device and is never fetched as part of this tab.
    final sharedLines = <(String, String)>[
      for (final message in messages)
        if (message.fromClient && _sharedLine.hasMatch(message.shown))
          (message.id, message.shown),
      for (final request in client.requests)
        for (final entry in request.entries)
          if (entry.by == EntryBy.client && _sharedLine.hasMatch(entry.text))
            (entry.id, entry.text),
    ];

    for (final message in messages) {
      if (!message.fromClient || message.files.isEmpty) continue;
      final booking = client.bookings
          .where((item) => item.id == message.appointmentId)
          .firstOrNull;
      final title = booking == null
          ? t.papersFromChat
          : t.papersFromAppt(
              westernDigits('${booking.start.day}/${booking.start.month}'),
            );
      final existing = groups[title]?.$1 ?? const <Attachment>[];
      groups[title] = (
        [...existing, ...message.files],
        booking == null ? null : '/booking/${booking.id}',
      );
    }

    final allFiles = <Attachment>[];
    final seenFiles = <String>{};
    for (final group in groups.values) {
      for (final file in group.$1) {
        if (seenFiles.add(file.id)) allFiles.add(file);
      }
    }

    return ListView(
      padding: const EdgeInsetsDirectional.fromSTEB(14, 14, 14, 22),
      children: [
        HululPanel(
          color: HululDesign.officeSurface,
          borderColor: HululDesign.officeLine,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              HululSectionHeading(
                title: t.clientFilePapers,
                color: HululDesign.officeInk,
              ),
              OfficeProfileButton(clientId: client.id),
              const SizedBox(height: 5),
              Text(
                t.clientPapersNote,
                style: const TextStyle(
                  color: HululDesign.officeMuted,
                  fontSize: 11,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
        if (sharedLines.isNotEmpty) ...[
          const SizedBox(height: 17),
          HululSectionHeading(
            title: t.clientSharedLines,
            color: HululDesign.officeInk,
            trailing: HululStatusTag(
              label: westernDigits('${sharedLines.length}'),
              foreground: HululDesign.officePrimary,
              background: HululDesign.officeRaised,
            ),
          ),
          for (final item in sharedLines.reversed) ...[
            const SizedBox(height: 7),
            HululPanel(
              key: ValueKey('shared-lines-${item.$1}'),
              color: HululDesign.officeSurface,
              borderColor: HululDesign.officeLine,
              padding: const EdgeInsets.all(13),
              child: SelectableText(
                item.$2,
                style: const TextStyle(
                  color: HululDesign.officeInk,
                  height: 1.5,
                  fontSize: 12,
                ),
              ),
            ),
          ],
        ],
        if (allFiles.isEmpty && sharedLines.isEmpty) ...[
          const SizedBox(height: 15),
          HululPanel(
            color: HululDesign.officeSurface,
            borderColor: HululDesign.officeLine,
            padding: const EdgeInsets.all(22),
            child: Column(
              children: [
                const Icon(
                  Icons.folder_open_outlined,
                  size: 30,
                  color: HululDesign.officeMuted,
                ),
                const SizedBox(height: 9),
                Text(
                  t.papersEmpty,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: HululDesign.officeMuted,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
        if (allFiles.isNotEmpty) ...[
          const SizedBox(height: 18),
          HululSectionHeading(
            title: t.clientAllPapers,
            color: HululDesign.officeInk,
            trailing: HululStatusTag(
              label: westernDigits('${allFiles.length}'),
              foreground: HululDesign.officePrimary,
              background: HululDesign.officeRaised,
            ),
          ),
          HululPanel(
            color: HululDesign.officeSurface,
            borderColor: HululDesign.officeLine,
            child: AttachmentsList(files: allFiles),
          ),
        ],
      ],
    );
  }
}

/// Office (owner round 14): the client's plan, and switching it on after he
/// paid at the office or by transfer (payments are not live yet).
class _SubscriptionCard extends ConsumerWidget {
  const _SubscriptionCard({required this.clientId});
  final String clientId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final sub = ref.watch(clientSubscriptionProvider(clientId)).value;
    final active = sub?.activeOn(DateTime.now()) ?? false;
    final until = sub?.paidUntil;
    final endDate = until == null
        ? '–'
        : westernDigits('${until.day}/${until.month}/${until.year}');

    return HululPanel(
      key: const Key('client-sub'),
      color: HululDesign.officeSurface,
      borderColor: HululDesign.officeLine,
      padding: const EdgeInsets.all(14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 43,
            height: 43,
            decoration: BoxDecoration(
              color: active
                  ? HululDesign.officeSuccessBg
                  : HululDesign.officeRaised,
              borderRadius: BorderRadius.circular(12),
            ),
            alignment: Alignment.center,
            child: Icon(
              Icons.workspace_premium_outlined,
              color: active
                  ? HululDesign.officeSuccess
                  : HululDesign.officePrimary,
              size: 23,
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  t.officeSubTitle,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    color: HululDesign.officeInk,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 7),
                HululStatusTag(
                  label: active
                      ? t.officeSubActive(endDate)
                      : t.officeSubNone,
                  foreground: active
                      ? HululDesign.officeSuccess
                      : HululDesign.officeMuted,
                  background: active
                      ? HululDesign.officeSuccessBg
                      : HululDesign.officeRaised,
                ),
                if (sub?.cancelled ?? false) ...[
                  const SizedBox(height: 7),
                  Text(
                    t.officeSubCancelled(westernDigits(
                      '${(sub!.cancelEffective ?? sub.cancelRequestedAt!).day}/'
                      '${(sub.cancelEffective ?? sub.cancelRequestedAt!).month}/'
                      '${(sub.cancelEffective ?? sub.cancelRequestedAt!).year}',
                    )),
                    key: const Key('client-sub-cancelled'),
                    style: const TextStyle(
                      fontSize: 11,
                      color: HululDesign.officeWarning,
                      fontWeight: FontWeight.w700,
                      height: 1.4,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 5),
          TextButton(
            key: const Key('client-sub-toggle'),
            style: TextButton.styleFrom(
              foregroundColor: active
                  ? HululDesign.officeWarning
                  : HululDesign.officePrimary,
              textStyle: const TextStyle(fontWeight: FontWeight.w800),
            ),
            onPressed: () => active ? _off(context, ref) : _on(context, ref),
            child: Text(active ? t.officeSubOff : t.officeSubOn),
          ),
        ],
      ),
    );
  }

  Future<void> _off(BuildContext context, WidgetRef ref) async {
    final t = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await officeSetSubscription(clientId: clientId, active: false);
      ref.invalidate(clientSubscriptionProvider(clientId));
      messenger.showSnackBar(SnackBar(content: Text(t.officeSubDone)));
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(t.bkFailed)));
    }
  }

  Future<void> _on(BuildContext context, WidgetRef ref) async {
    final t = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    var people = 1;
    var billing = Billing.monthly;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          title: Text(t.officeSubOn),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            Row(children: [
              Expanded(child: Text(t.planPeopleCount(people, people - 1))),
              IconButton(
                  onPressed: people > 1 ? () => setD(() => people--) : null,
                  icon: const Icon(Icons.remove_circle_outline)),
              IconButton(
                  key: const Key('client-sub-plus'),
                  onPressed: people < maxPeople ? () => setD(() => people++) : null,
                  icon: const Icon(Icons.add_circle_outline)),
            ]),
            SegmentedButton<Billing>(
              segments: [
                ButtonSegment(value: Billing.monthly, label: Text(t.planMonthly)),
                ButtonSegment(value: Billing.yearly, label: Text(t.planYearly)),
              ],
              selected: {billing},
              onSelectionChanged: (v) => setD(() => billing = v.first),
            ),
          ]),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(t.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(t.ok),
            ),
          ],
        ),
      ),
    );
    if (ok != true || !context.mounted) return;
    try {
      await officeSetSubscription(
        clientId: clientId,
        active: true,
        people: people,
        billing: billing,
      );
      ref.invalidate(clientSubscriptionProvider(clientId));
      messenger.showSnackBar(SnackBar(content: Text(t.officeSubDone)));
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(t.bkFailed)));
    }
  }
}

class _SubscriptionCard extends ConsumerWidget {
  const _SubscriptionCard({required this.clientId});
  final String clientId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final sub = ref.watch(clientSubscriptionProvider(clientId)).value;
    final active = sub?.activeOn(DateTime.now()) ?? false;
    final until = sub?.paidUntil;
    return AppCard(
      key: const Key('client-sub'),
      padding: const EdgeInsets.all(14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: active ? AppColors.okSoft : AppColors.softBlue,
              borderRadius: BorderRadius.circular(AppRadius.button),
            ),
            alignment: Alignment.center,
            child: Icon(
              Icons.workspace_premium_outlined,
              color: active ? AppColors.ok : AppColors.primary,
              size: 22,
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  t.officeSubTitle,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 4),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(
                    color: active ? AppColors.okSoft : AppColors.surface,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                  child: Text(
                    active
                        ? t.officeSubActive(
                            until == null
                                ? '–'
                                : westernDigits('${until.day}/${until.month}/${until.year}'),
                          )
                        : t.officeSubNone,
                    style: TextStyle(
                      fontSize: AppText.xs,
                      color: active ? AppColors.okInk : AppColors.muted,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                // §312k cancel button (0041): the client pressed "Jetzt kündigen".
                if (sub?.cancelled ?? false) ...[
                  const SizedBox(height: 6),
                  Text(
                    t.officeSubCancelled(westernDigits(
                        '${(sub!.cancelEffective ?? sub.cancelRequestedAt!).day}/'
                        '${(sub.cancelEffective ?? sub.cancelRequestedAt!).month}/'
                        '${(sub.cancelEffective ?? sub.cancelRequestedAt!).year}')),
                    key: const Key('client-sub-cancelled'),
                    style: const TextStyle(
                      fontSize: AppText.s,
                      color: AppColors.error,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 4),
          TextButton(
            key: const Key('client-sub-toggle'),
            onPressed: () => active ? _off(context, ref) : _on(context, ref),
            child: Text(active ? t.officeSubOff : t.officeSubOn),
          ),
        ],
      ),
    );
  }

  Future<void> _off(BuildContext context, WidgetRef ref) async {
    final t = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await officeSetSubscription(clientId: clientId, active: false);
      ref.invalidate(clientSubscriptionProvider(clientId));
      messenger.showSnackBar(SnackBar(content: Text(t.officeSubDone)));
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(t.bkFailed)));
    }
  }

  Future<void> _on(BuildContext context, WidgetRef ref) async {
    final t = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    var people = 1;
    var billing = Billing.monthly;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          title: Text(t.officeSubOn),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            Row(children: [
              Expanded(child: Text(t.planPeopleCount(people, people - 1))),
              IconButton(
                  onPressed: people > 1 ? () => setD(() => people--) : null,
                  icon: const Icon(Icons.remove_circle_outline)),
              IconButton(
                  key: const Key('client-sub-plus'),
                  onPressed: people < maxPeople ? () => setD(() => people++) : null,
                  icon: const Icon(Icons.add_circle_outline)),
            ]),
            SegmentedButton<Billing>(
              segments: [
                ButtonSegment(value: Billing.monthly, label: Text(t.planMonthly)),
                ButtonSegment(value: Billing.yearly, label: Text(t.planYearly)),
              ],
              selected: {billing},
              onSelectionChanged: (v) => setD(() => billing = v.first),
            ),
            const SizedBox(height: 10),
            Text('${t.planFirstPay}: ${euro(ctx, firstPayment(people, billing))}',
                style: const TextStyle(fontWeight: FontWeight.w700)),
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(t.cancel)),
            FilledButton(
                key: const Key('client-sub-confirm'),
                onPressed: () => Navigator.pop(ctx, true),
                child: Text(t.officeSubOn)),
          ],
        ),
      ),
    );
    if (ok != true) return;
    try {
      await officeSetSubscription(clientId: clientId, active: true, people: people, billing: billing);
      ref.invalidate(clientSubscriptionProvider(clientId));
      messenger.showSnackBar(SnackBar(content: Text(t.officeSubDone)));
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(t.bkFailed)));
    }
  }
}

/// A line shared from أوراقي starts with "• " (docShareLine).
final _sharedLine = RegExp(r'(^|\n)• ');
