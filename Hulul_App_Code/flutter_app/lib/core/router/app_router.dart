import '../../features/office/ui/office_numbers.dart' show DirectoryReviewScreen;
import '../theme/app_icons.dart';
import '../design/hulul_design.dart';
import '../../features/authority/ui/authority_screen.dart';
import '../../features/providers/ui/partner_profile_screen.dart';
import '../../features/letters/ui/letters_screen.dart';
import '../../features/office/ui/staff_screen.dart';
import '../../features/subscription/ui/cancel_screen.dart';
import '../../features/vollmacht/vollmacht_screen.dart';
import '../../features/interpret/ui/interpret_screen.dart';
import '../../features/interpret/ui/translators_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:hulul/core/app_flavor.dart';
import 'package:hulul/core/theme/app_theme.dart';
import 'package:flutter/services.dart' show SystemNavigator;
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../live_refresh.dart';
import '../../features/office/ui/clients_screen.dart';

import '../../features/arrange/ui/arrange_screen.dart';
import '../../features/call/ui/call_screen.dart';
import '../../features/call/ui/call_test_screen.dart';
import '../../features/chat/ui/chat_screen.dart';
import '../../features/directory/data/place.dart';
import '../../features/directory/ui/directory_screen.dart';
import '../../features/directory/ui/place_detail_screen.dart';
import '../../features/consult/ui/consult_screen.dart';
import '../../features/consult/ui/booking_page.dart';
import '../../features/consult/ui/bookings_screen.dart';
import '../../features/home/home_screen.dart';
import '../../features/profile/ui/profile_screen.dart';
import '../../features/requests/data/requests_repository.dart' show requestsProvider, requestSeenProvider, officeTestModeProvider;
import '../../features/requests/domain/request_rules.dart' show hasNewMessage, officeUnopened, newMessageArrivals;
import '../../features/requests/data/service_request.dart';
import '../../features/requests/ui/case_file_screen.dart';
import '../../features/requests/ui/new_request_screen.dart';
import '../../features/requests/ui/request_detail_screen.dart';
import '../../features/requests/ui/requests_screen.dart';
import '../../features/auth/login_screen.dart';
import '../../features/consents/consents_screen.dart';
import '../../features/help/help_screen.dart';
import '../../features/notifications/inbox.dart';
import '../../features/providers/ui/provider_screen.dart';
import '../../features/onboarding/welcome_screen.dart';
import '../../features/legal/legal_screen.dart';
import '../../features/legal/legal_texts.dart';
import '../../features/settings/settings_screen.dart';
import '../../features/subscription/ui/plans_screen.dart';
import '../../features/home/announcement_card.dart' show NewsScreen;
import '../../features/office/ui/office_reports_screens.dart';
import '../../features/wallet/ui/wallet_screen.dart';
import '../../l10n/app_localizations.dart';
import '../account_gate.dart';

GoRouter buildRouter({bool showWelcome = false, AccountGate? gate}) => GoRouter(
      // Unknown address (old link, old notification): Arabic page + home.
      errorBuilder: (_, _) => const _NotFound(),
      initialLocation: showWelcome ? '/welcome' : '/',
      // With a server: look freely, an account to act (owner 2026-11-24).
      refreshListenable: gate,
      redirect: (_, state) {
        // Owner 2026-12-07: no general conversation; everything is said
        // inside a request or a booking. Old links/notifications -> bookings
        // (booking messages and missed calls lived there).
        final p = state.uri.path;
        if (p == '/chat' || p == '/talk') return '/bookings';
        return gate?.redirect(state.uri);
      },
      routes: [
        // Full screen, opened from settings and from the arrange form.
        GoRoute(path: '/profile', builder: (_, _) => const ProfileScreen()),
        GoRoute(path: '/plans', builder: (_, _) => const PlansScreen()),
        GoRoute(path: '/cancel-subscription', builder: (_, _) => const CancelSubscriptionScreen()),
        GoRoute(path: '/consents', builder: (_, _) => const ConsentsScreen()),
        GoRoute(path: '/help', builder: (_, _) => const HelpScreen()),
        GoRoute(path: '/provider', builder: (_, _) => const ProviderScreen()),
        // The separate office board is gone (round 13): everything is on "اليوم".
        GoRoute(path: '/office', redirect: (_, _) => '/'),
        GoRoute(
            path: '/client/:id',
            builder: (_, s) => ClientFileScreen(
                clientId: s.pathParameters['id']!, tab: s.uri.queryParameters['tab'])),
        GoRoute(path: '/inbox', builder: (_, _) => const InboxScreen()),
        GoRoute(path: '/staff', builder: (_, _) => const StaffScreen()),
        // Round 18: directory checks (admin app only).
        // Round 19 (owner): admin dashboard - late work, money, announcements.
        GoRoute(path: '/office-late', redirect: (_, _) => isAdminApp ? null : '/', builder: (_, _) => const LateWorkScreen()),
        GoRoute(path: '/office-money', redirect: (_, _) => isAdminApp ? null : '/', builder: (_, _) => const MoneyScreen()),
        GoRoute(path: '/office-announce', redirect: (_, _) => isAdminApp ? null : '/', builder: (_, _) => const AnnounceScreen()),
        GoRoute(path: '/news', builder: (_, _) => const NewsScreen()),
        GoRoute(
            path: '/office-directory',
            redirect: (_, _) => isAdminApp ? null : '/',
            builder: (_, _) => const DirectoryReviewScreen()),
        GoRoute(
            path: '/interpret',
            builder: (_, state) => InterpretScreen(translator: (state.extra as String?) ?? '')),
        // Free to look (owner round 9): the list of approved translators.
        // The place travels as "extra": lost after a reload or from a link,
        // then the directory opens instead of a crash (check 2026-11-25).
        GoRoute(
            path: '/place',
            builder: (_, state) => switch (state.extra) {
                  final PlaceInfo info => PlaceDetailScreen(info: info),
                  _ => const DirectoryScreen(),
                }),
        GoRoute(path: '/translators', builder: (_, _) => const TranslatorsScreen()),
        GoRoute(path: '/partner', builder: (_, _) => const PartnerInboxScreen()),
        // Shared link https://hulul.de/t/<code> opens the profile.
        GoRoute(
            path: '/t/:code',
            builder: (_, state) => PartnerProfileScreen(code: state.pathParameters['code']!)),
        // A request opened from outside the tabs (office board, inbox,
        // chat list): pushing the tab route there doubled the tab shell
        // (duplicate page keys = white screen, owner round 9).
        GoRoute(
            path: '/request/:id',
            builder: (_, state) => RequestDetailScreen(id: state.pathParameters['id']!)),
        // In-app voice call (0023): client from the notification or live,
        // office from the client's chat.
        GoRoute(
            path: '/call/:id',
            builder: (_, state) => CallScreen.incoming(
                key: ValueKey('call-${state.pathParameters['id']}'),
                callId: state.pathParameters['id']!,
                // Answered on the phone's ring screen already.
                answer: state.uri.queryParameters['answer'] == '1')),
        GoRoute(path: '/call-office', builder: (_, _) => const CallScreen.toOffice()),
        GoRoute(path: '/call-test', builder: (_, _) => const CallTestScreen()),
        GoRoute(
            path: '/call-out/:client',
            builder: (_, state) => CallScreen.outgoing(
                clientId: state.pathParameters['client']!,
                bookingId: state.uri.queryParameters['booking'],
                clientName: state.extra is String ? state.extra as String : null)),
        GoRoute(path: '/letters', builder: (_, _) => const LettersScreen()),
        // Round 15 B: "مساعد الدوائر" (service list + papers check).
        GoRoute(path: '/authority', builder: (_, _) => const AuthorityScreen()),
        // Round 16: the client's one main conversation, full screen with a back arrow.
        GoRoute(path: '/talk', builder: (_, _) => const ChatScreen()),
        GoRoute(
            path: '/authority/:id',
            builder: (_, state) => AuthorityServiceScreen(id: state.pathParameters['id']!)),
        GoRoute(
            path: '/vollmacht',
            builder: (_, s) => VollmachtScreen(requestId: s.uri.queryParameters['req'])),
        GoRoute(
            path: '/login',
            builder: (_, state) => LoginScreen(from: state.uri.queryParameters['from'])),
        GoRoute(
            path: '/signup',
            builder: (_, state) =>
                ProfileScreen(signup: true, from: state.uri.queryParameters['from'])),
        GoRoute(path: '/welcome', builder: (_, _) => const WelcomeScreen()),
        GoRoute(
            path: '/legal/:doc',
            builder: (_, state) => LegalScreen(
                doc: LegalDoc.values.asNameMap()[state.pathParameters['doc']] ??
                    LegalDoc.impressum)),
        // Round 11 (owner 2026-12-02): every page that is not a tab lives
        // here, outside the tabs, under ONE address. Pushing a tab's child
        // from another tab doubled the shell (white screens, rounds 9+11).
        GoRoute(path: '/settings', builder: (_, _) => const SettingsScreen()),
        GoRoute(path: '/consult', builder: (_, _) => const ConsultScreen()),
        GoRoute(
            path: '/arrange',
            builder: (_, state) => ArrangeScreen(place: state.extra as Place?)),
        GoRoute(path: '/directory', builder: (_, _) => const DirectoryScreen()),
        GoRoute(
            path: '/new-request',
            builder: (_, state) => NewRequestScreen(
                prefill: state.extra as RequestPrefill?,
                start: state.uri.queryParameters['start'],
                kind: state.uri.queryParameters['kind'])),
        GoRoute(
            path: '/case/:agency',
            builder: (_, state) => CaseFileScreen(
                agency: Agency.values.asNameMap()[state.pathParameters['agency']] ?? Agency.other)),
        GoRoute(
            path: '/booking/:id',
            builder: (_, state) => BookingDetailScreen(id: state.pathParameters['id']!)),
        GoRoute(
            path: '/arranged/:id',
            builder: (_, state) => ArrangedDetailScreen(id: state.pathParameters['id']!)),
        // Old addresses (notifications, older builds) -> the new ones.
        GoRoute(
            path: '/requests/new',
            redirect: (_, s) => '/new-request${s.uri.hasQuery ? '?${s.uri.query}' : ''}'),
        GoRoute(path: '/requests/case/:agency', redirect: (_, s) => '/case/${s.pathParameters['agency']}'),
        GoRoute(path: '/requests/:id', redirect: (_, s) => '/request/${s.pathParameters['id']}'),
        StatefulShellRoute.indexedStack(
          builder: (context, state, shell) => _Shell(shell: shell, gate: gate),
          branches: [
            StatefulShellBranch(routes: [
              GoRoute(
                path: '/',
                // Admin app: the first tab is "اليوم" (office dashboard).
                builder: (_, _) => isAdminApp ? const OfficeDashboard() : const HomeScreen(),
              ),
            ]),
            StatefulShellBranch(routes: [
              GoRoute(
                path: '/requests',
                builder: (_, state) => RequestsScreen(
                    key: ValueKey('req-${state.uri.query}'),
                    filter: state.uri.queryParameters['f']),
              ),
            ]),
            StatefulShellBranch(routes: [
              GoRoute(
                path: '/bookings',
                builder: (_, state) => BookingsScreen(
                    key: ValueKey('book-${state.uri.query}'),
                    filter: state.uri.queryParameters['f']),
              ),
            ]),
            StatefulShellBranch(routes: [
              GoRoute(path: '/clients', builder: (_, _) => const ClientsScreen()),
            ]),
            StatefulShellBranch(routes: [
              GoRoute(path: '/chat', builder: (_, _) => const ChatScreen()),
            ]),
            StatefulShellBranch(routes: [
              GoRoute(
                  path: '/wallet',
                  builder: (_, state) => WalletScreen(
                      initialTab: state.uri.queryParameters['tab'] == 'numbers' ? 1 : 0)),
            ]),
          ],
        ),
      ],
    );

class _Shell extends ConsumerWidget {
  const _Shell({required this.shell, this.gate});

  final StatefulNavigationShell shell;
  final AccountGate? gate;

  static const _paths = ['/', '/requests', '/bookings', '/clients', '/chat', '/wallet'];
  // Keep the established branch indexes. The client and office have different
  // destinations while preserving their separate role-specific navigation.
  static List<int> get _tabs => isAdminApp ? const [0, 1, 2, 3] : const [0, 1, 2, 5];

  void _select(BuildContext context, int i) {
    final destination = gate?.redirect(Uri.parse(_paths[i]));
    if (destination != null) {
      context.push(destination);
      return;
    }
    shell.goBranch(i, initialLocation: i == shell.currentIndex);
  }

  String _label(AppLocalizations t, int index) => switch (index) {
        0 => isAdminApp ? t.navToday : t.navHome,
        1 => isAdminApp ? t.navRequestsOffice : t.navRequests,
        2 => isAdminApp ? t.navBookingsOffice : t.navBookings,
        3 => t.navClients,
        4 => t.navChat,
        _ => t.navWallet,
      };

  (IconData, IconData) _icons(int index) => switch (index) {
        0 => (Ph.house, Ph.houseFill),
        1 => (Ph.tray, Ph.trayFill),
        2 => (Icons.event_outlined, Icons.event),
        3 => (Icons.folder_shared_outlined, Icons.folder_shared),
        4 => (Ph.chatsCircle, Ph.chatsCircleFill),
        _ => (Ph.folderUser, Ph.folderUserFill),
      };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final office = isAdminApp;
    final canvas = office ? HululDesign.officeCanvas : HululDesign.clientCanvas;
    final surface = office ? HululDesign.officeSurface : HululDesign.clientSurface;
    final ink = office ? HululDesign.officeInk : HululDesign.clientInk;
    final muted = office ? HululDesign.officeMuted : HululDesign.clientMuted;
    final accent = office ? HululDesign.officePrimary : HululDesign.clientPrimary;
    final line = office ? HululDesign.officeLine : HululDesign.clientLine;

    final seen = ref.watch(requestSeenProvider);
    final all = ref.watch(requestsProvider).value ?? const <ServiceRequest>[];
    final reqN = isAdminApp
        ? all
            .where((request) =>
                officeUnopened(request, onPhone: seen[request.id]) ||
                hasNewMessage(
                  request,
                  office: true,
                  onPhone: seen[request.id],
                ))
            .length
        : all
                .where((request) => hasNewMessage(
                      request,
                      office: false,
                      onPhone: seen[request.id],
                    ))
                .length +
            unseenCount(
              [
                for (final item in ref.watch(inboxProvider))
                  if (item.kind == InboxKind.provider) item,
              ],
              ref.watch(inboxSeenProvider),
            );
    final chatN = ref.watch(chatBadgeProvider);

    ref.listen(requestsProvider, (previous, next) {
      final current = next.value;
      if (current == null) return;
      final isOfficeView = isAdminApp || ref.read(officeTestModeProvider);
      final arrived = newMessageArrivals(
        previous?.value,
        current,
        office: isOfficeView,
        seen: ref.read(requestSeenProvider),
      );
      if (arrived.isEmpty) return;
      final request = arrived.first;
      final router = GoRouter.of(context);
      final here = router.routerDelegate.currentConfiguration.uri.path;
      if (here == '/request/${request.id}') return;
      final sender = isOfficeView
          ? (request.clientName.isEmpty ? t.nmBannerClient : request.clientName)
          : t.nmBannerOffice;
      final messenger = ScaffoldMessenger.of(context);
      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(
        SnackBar(
          key: const Key('new-msg-banner'),
          behavior: SnackBarBehavior.floating,
          margin: EdgeInsets.fromLTRB(
            12,
            0,
            12,
            MediaQuery.sizeOf(context).height - 150,
          ),
          dismissDirection: DismissDirection.up,
          duration: const Duration(seconds: 4),
          content: Text(
            arrived.length > 1
                ? t.nmBannerMany(arrived.length)
                : t.nmBannerFrom(sender),
          ),
          action: SnackBarAction(
            label: t.nmBannerOpen,
            onPressed: () => router.push('/request/${request.id}'),
          ),
        ),
      );
    });

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        if (shell.currentIndex != 0) {
          shell.goBranch(0);
          return;
        }
        final leave = await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: Text(t.exitTitle),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: Text(t.exitNo),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(dialogContext, true),
                child: Text(t.exitYes),
              ),
            ],
          ),
        );
        if (leave == true) await SystemNavigator.pop();
      },
      child: LiveRefresh(
        child: Scaffold(
          backgroundColor: canvas,
          body: shell,
          bottomNavigationBar: DecoratedBox(
            decoration: BoxDecoration(
              color: surface,
              border: Border(top: BorderSide(color: line)),
            ),
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(8, 7, 8, 5),
                child: Row(
                  children: [
                    for (final index in _tabs)
                      Expanded(
                        child: _HululNavigationItem(
                          key: switch (index) {
                            0 => const Key('tab-home'),
                            1 => const Key('tab-requests'),
                            2 => const Key('tab-bookings'),
                            3 => const Key('tab-clients'),
                            4 => const Key('tab-chat'),
                            5 => const Key('tab-wallet'),
                            _ => null,
                          },
                          label: _label(t, index),
                          icons: _icons(index),
                          selected: shell.currentIndex == index,
                          badge: index == 1
                              ? reqN
                              : (index == 4 ? chatN : 0),
                          ink: ink,
                          muted: muted,
                          accent: accent,
                          selectedFill: office
                              ? const Color(0xFFE4EDF4)
                              : const Color(0xFFE6EEE7),
                          onTap: () => _select(context, index),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _HululNavigationItem extends StatelessWidget {
  const _HululNavigationItem({
    super.key,
    required this.label,
    required this.icons,
    required this.selected,
    required this.badge,
    required this.ink,
    required this.muted,
    required this.accent,
    required this.selectedFill,
    required this.onTap,
  });

  final String label;
  final (IconData, IconData) icons;
  final bool selected;
  final int badge;
  final Color ink;
  final Color muted;
  final Color accent;
  final Color selectedFill;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final icon = selected ? icons.$2 : icons.$1;
    final color = selected ? accent : muted;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(13),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 2),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                height: 34,
                child: Stack(
                  clipBehavior: Clip.none,
                  alignment: Alignment.center,
                  children: [
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      width: 49,
                      height: 32,
                      decoration: BoxDecoration(
                        color: selected ? selectedFill : Colors.transparent,
                        borderRadius: BorderRadius.circular(11),
                      ),
                      alignment: Alignment.center,
                      child: Icon(icon, size: 21, color: color),
                    ),
                    if (badge > 0)
                      PositionedDirectional(
                        top: -2,
                        end: -3,
                        child: Container(
                          constraints: const BoxConstraints(minWidth: 17),
                          height: 17,
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          decoration: BoxDecoration(
                            color: const Color(0xFFB94D43),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: Colors.white, width: 1.3),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            badge > 99 ? '99+' : '$badge',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 9,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 3),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: selected ? ink : muted,
                  fontSize: 10,
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Round icon on top of the first tab: "حسابي" / settings (round 11).
class SettingsIconButton extends StatelessWidget {
  const SettingsIconButton({super.key, this.color});
  final Color? color;

  @override
  Widget build(BuildContext context) => IconButton(
        key: const Key('open-settings'),
        tooltip: AppLocalizations.of(context).navSettings,
        onPressed: () => context.push('/settings'),
        icon: Icon(Ph.userCircle, color: color, size: 28),
      );
}

class _NotFound extends StatelessWidget {
  const _NotFound();

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.travel_explore, size: 56, color: AppColors.primary),
            const SizedBox(height: 14),
            Text(t.notFoundText,
                key: const Key('not-found'),
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: AppText.l, height: 1.5)),
            const SizedBox(height: 18),
            FilledButton(onPressed: () => context.go('/'), child: Text(t.notFoundHome)),
          ]),
        ),
      ),
    );
  }
}
