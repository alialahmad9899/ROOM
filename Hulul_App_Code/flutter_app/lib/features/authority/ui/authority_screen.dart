import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/format.dart';
import '../../../core/design/hulul_design.dart';
import '../../../core/server_config.dart';
import '../../../core/theme/app_theme.dart';
import '../../../l10n/app_localizations.dart';
import '../../auth/auth_repository.dart';
import '../../documents/data/attachment.dart';
import '../../requests/data/requests_repository.dart';
import '../../requests/data/service_request.dart';
import '../../wallet/data/wallet_doc.dart';
import '../../wallet/data/wallet_repository.dart';
import '../../wallet/ui/share_office.dart' show walletFiles;
import '../../wallet/ui/wallet_doc_screen.dart' show openDocEditor;
import '../../wallet/ui/wallet_labels.dart';
import '../../wallet/ui/wallet_screen.dart';
import '../domain/authority_services.dart';

/// Owner 2026-12-06: only the chosen language on screen (ar / de / en).
String _lang(BuildContext c) => Localizations.localeOf(c).languageCode;

String authorityGroupLabel(AppLocalizations t, AuthorityGroup g) => switch (g) {
      AuthorityGroup.money => t.authGroupMoney,
      AuthorityGroup.family => t.authGroupFamily,
      AuthorityGroup.housing => t.authGroupHousing,
      AuthorityGroup.residence => t.authGroupResidence,
    };

IconData _groupIcon(AuthorityGroup g) => switch (g) {
      AuthorityGroup.money => Icons.euro_outlined,
      AuthorityGroup.family => Icons.family_restroom,
      AuthorityGroup.housing => Icons.home_outlined,
      AuthorityGroup.residence => Icons.badge_outlined,
    };

/// "مساعد الدوائر": 4 groups of services with a search on top.
class AuthorityScreen extends StatefulWidget {
  const AuthorityScreen({super.key});

  @override
  State<AuthorityScreen> createState() => _AuthorityScreenState();
}

class _AuthorityScreenState extends State<AuthorityScreen> {
  String _q = '';

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final lang = _lang(context);
    final found = searchAuthority(_q);
    return Scaffold(
      backgroundColor: HululDesign.clientCanvas,
      appBar: AppBar(
        backgroundColor: HululDesign.clientCanvas,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: Text(
          t.authTile,
          style: const TextStyle(
            color: HululDesign.clientInk,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsetsDirectional.fromSTEB(18, 8, 18, 28),
        children: [
          HululPanel(
            color: HululDesign.clientPrimaryDeep,
            borderColor: HululDesign.clientPrimaryDeep,
            padding: const EdgeInsets.all(17),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.account_balance_outlined,
                  color: Color(0xFFD4E5D9),
                  size: 25,
                ),
                const SizedBox(height: 10),
                Text(
                  t.authTile,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  t.authIntro,
                  style: const TextStyle(
                    color: Color(0xFFE3ECE5),
                    fontSize: 13,
                    height: 1.55,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 15),
          HululPanel(
            padding: const EdgeInsetsDirectional.fromSTEB(13, 2, 13, 2),
            child: TextField(
              key: const Key('auth-search'),
              onChanged: (value) => setState(() => _q = value),
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                prefixIcon: const Icon(
                  Icons.search,
                  color: HululDesign.clientMuted,
                ),
                hintText: t.authSearch,
                hintStyle: const TextStyle(color: HululDesign.clientMuted),
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
              ),
            ),
          ),
          const SizedBox(height: 20),
          if (found.isEmpty)
            HululPanel(
              color: HululDesign.clientSurface,
              child: Column(
                children: [
                  const Icon(
                    Icons.search_off_rounded,
                    size: 30,
                    color: HululDesign.clientMuted,
                  ),
                  const SizedBox(height: 9),
                  Text(
                    t.authNone,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: HululDesign.clientMuted,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),
          for (final group in AuthorityGroup.values)
            if (found.any((service) => service.group == group)) ...[
              HululSectionHeading(
                title: authorityGroupLabel(t, group),
                color: HululDesign.clientInk,
                trailing: Icon(
                  _groupIcon(group),
                  color: HululDesign.clientPrimary,
                  size: 21,
                ),
              ),
              HululPanel(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    for (final (index, service)
                        in found.where((item) => item.group == group).indexed) ...[
                      if (index > 0)
                        const Padding(
                          padding: EdgeInsetsDirectional.only(start: 68, end: 14),
                          child: Divider(
                            height: 1,
                            color: HululDesign.clientLine,
                          ),
                        ),
                      HululActionRow(
                        key: ValueKey('auth-${service.id}'),
                        icon: _groupIcon(group),
                        title: service.name(lang),
                        detail: service.office(lang),
                        onTap: () => context.push('/authority/${service.id}'),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 19),
            ],
        ],
      ),
    );
  }
}

/// One service: short text, office, papers compared with "أوراقي", add the
/// missing paper, send with consent into a NEW request.
class AuthorityServiceScreen extends ConsumerStatefulWidget {
  const AuthorityServiceScreen({super.key, required this.id});

  final String id;

  @override
  ConsumerState<AuthorityServiceScreen> createState() => _AuthorityServiceScreenState();
}

class _AuthorityServiceScreenState extends ConsumerState<AuthorityServiceScreen> {
  bool _busy = false;

  /// Set once the server saved the request: no second send from this page.
  String? _sentId;

  Future<void> _openWallet() => Navigator.of(context)
      .push(MaterialPageRoute<void>(builder: (_) => const WalletScreen()));

  Future<void> _send(AuthorityService s, List<PaperMatch> m) async {
    if (_busy || _sentId != null) return;
    final t = AppLocalizations.of(context);
    final lang = _lang(context);
    final messenger = ScaffoldMessenger.of(context);
    if (serverConfigured && !ref.read(serverSignedInProvider)) {
      messenger.showSnackBar(SnackBar(content: Text(t.shareNeedsAccount)));
      return;
    }
    final docs = sendableDocs(m);
    final pick = await showModalBottomSheet<_Consent>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      builder: (_) => _ConsentSheet(docs: docs),
    );
    if (pick == null || !mounted) return;
    setState(() => _busy = true);
    try {
      final chosen = [for (final d in docs) if (pick.docs.contains(d.id)) d];
      final files = pick.photos ? await walletFiles(ref, chosen) : const <PickedFile>[];
      final text = authoritySummary(s, m,
          lang: lang,
          numberLabel: t.authNr,
          untilLabel: t.authUntil,
          chosen: pick.docs,
          head: t.authHead,
          haveTitle: t.authHaveTitle,
          missingTitle: t.authMissingTitle,
          expiredTitle: t.authExpiredTitle,
          checkTitle: t.authCheckTitle,
          note: t.authNote);
      // A NEW request in the existing system; success only after the
      // server (or the device in local mode) saved it.
      final r = await ref.read(requestsProvider.notifier).send(
          kind: RequestKind.other,
          title: s.name(lang),
          details: text,
          urgent: false,
          files: files,
          agency: s.agency);
      if (!mounted) return;
      setState(() => _sentId = r.id);
      messenger.showSnackBar(SnackBar(content: Text(t.authSent)));
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(t.authSendFailed)));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final service = authorityById(widget.id);
    if (service == null) {
      return Scaffold(
        backgroundColor: HululDesign.clientCanvas,
        appBar: AppBar(backgroundColor: HululDesign.clientCanvas),
        body: Center(
          child: Text(
            t.authNone,
            style: const TextStyle(color: HululDesign.clientMuted),
          ),
        ),
      );
    }

    final lang = _lang(context);
    final open = ref.watch(walletOpenProvider);
    final docs = open
        ? (ref.watch(walletProvider).value ?? const <WalletDoc>[])
        : const <WalletDoc>[];
    final matches = matchService(service, docs, DateTime.now());
    final typed = matches.where((match) => match.paper.type != null).length;
    final have = matches.where((match) => match.state == PaperState.have).length;

    return Scaffold(
      backgroundColor: HululDesign.clientCanvas,
      appBar: AppBar(
        backgroundColor: HululDesign.clientCanvas,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: Text(
          service.name(lang),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: HululDesign.clientInk,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsetsDirectional.fromSTEB(18, 8, 18, 28),
        children: [
          HululPanel(
            color: HululDesign.clientPrimaryDeep,
            borderColor: HululDesign.clientPrimaryDeep,
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.account_balance_outlined,
                  size: 25,
                  color: Color(0xFFD4E5D9),
                ),
                const SizedBox(height: 11),
                Text(
                  service.name(lang),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: 9),
                Text(
                  service.about(lang),
                  style: const TextStyle(
                    color: Color(0xFFE3ECE5),
                    fontSize: 13,
                    height: 1.55,
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.location_city_outlined,
                      color: Color(0xFFD4E5D9),
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        t.authOffice(service.office(lang)),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 23),
          HululSectionHeading(
            title: t.authPapers,
            description: open ? t.authCount(westernDigits('$have'), westernDigits('$typed')) : t.authLocked,
            color: HululDesign.clientInk,
            trailing: ifCountTag(typed, have, open),
          ),
          if (!open)
            HululPanel(
              key: const Key('auth-locked'),
              color: HululDesign.clientWarningBg,
              borderColor: HululDesign.clientWarningBg,
              padding: const EdgeInsets.all(15),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.lock_outline_rounded,
                        color: HululDesign.clientWarning,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          t.authLocked,
                          style: const TextStyle(
                            color: HululDesign.clientWarning,
                            fontSize: 13,
                            height: 1.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: OutlinedButton.icon(
                      key: const Key('auth-unlock'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: HululDesign.clientWarning,
                        side: const BorderSide(color: HululDesign.clientWarning),
                      ),
                      onPressed: _openWallet,
                      icon: const Icon(Icons.lock_open_rounded),
                      label: Text(t.authUnlock),
                    ),
                  ),
                ],
              ),
            ),
          if (matches.isNotEmpty) ...[
            const SizedBox(height: 10),
            HululPanel(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  for (final (index, match) in matches.indexed) ...[
                    if (index > 0)
                      const Padding(
                        padding: EdgeInsetsDirectional.only(start: 58, end: 14),
                        child: Divider(
                          height: 1,
                          color: HululDesign.clientLine,
                        ),
                      ),
                    _PaperRow(
                      key: ValueKey('auth-paper-$index'),
                      x: match,
                      open: open,
                      lang: lang,
                    ),
                  ],
                ],
              ),
            ),
          ],
          const SizedBox(height: 13),
          HululPanel(
            color: HululDesign.clientRaised,
            borderColor: HululDesign.clientRaised,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.verified_user_outlined,
                  color: HululDesign.clientPrimary,
                  size: 19,
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    t.authNote.replaceAll(RegExp(r'[()]'), ''),
                    style: const TextStyle(
                      color: HululDesign.clientMuted,
                      fontSize: 12,
                      height: 1.5,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 19),
          if (_sentId == null)
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                key: const Key('auth-send'),
                style: FilledButton.styleFrom(
                  backgroundColor: HululDesign.clientPrimary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(13),
                  ),
                ),
                onPressed: _busy ? null : () => _send(service, matches),
                icon: _busy
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.send_rounded),
                label: Text(t.authSend),
              ),
            )
          else
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                key: const Key('auth-open-request'),
                style: FilledButton.styleFrom(
                  backgroundColor: HululDesign.clientPrimary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(13),
                  ),
                ),
                onPressed: () => context.push('/request/$_sentId'),
                icon: const Icon(Icons.folder_open_rounded),
                label: Text(t.authOpenRequest),
              ),
            ),
        ],
      ),
    );
  }

  Widget? ifCountTag(int typed, int have, bool open) {
    if (!open || typed == 0) return null;
    return HululStatusTag(
      key: const Key('auth-count'),
      label: '$have / $typed',
      foreground: HululDesign.clientPrimary,
      background: HululDesign.clientRaised,
    );
  }
}

class _PaperRow extends ConsumerWidget {
  const _PaperRow({
    super.key,
    required this.x,
    required this.open,
    required this.lang,
  });

  final PaperMatch x;
  final bool open;
  final String lang;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final type = x.paper.type;

    final (label, color, background, icon) = !open && type != null
        ? (
            null,
            HululDesign.clientMuted,
            HululDesign.clientRaised,
            Icons.description_outlined,
          )
        : switch (x.state) {
            PaperState.have => (
                t.authHave,
                HululDesign.clientSuccess,
                HululDesign.clientSuccessBg,
                Icons.check_circle_outline_rounded,
              ),
            PaperState.missing => (
                t.authMissing,
                const Color(0xFFB64C43),
                const Color(0xFFF8E6E3),
                Icons.error_outline_rounded,
              ),
            PaperState.expired => (
                t.authExpired,
                const Color(0xFFB64C43),
                const Color(0xFFF8E6E3),
                Icons.event_busy_outlined,
              ),
            PaperState.check => (
                t.authCheck,
                HululDesign.clientWarning,
                HululDesign.clientWarningBg,
                Icons.help_outline_rounded,
              ),
          };

    final canAdd = open &&
        type != null &&
        (x.state == PaperState.missing || x.state == PaperState.expired);

    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(14, 13, 14, 13),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: background,
              borderRadius: BorderRadius.circular(11),
            ),
            alignment: Alignment.center,
            child: Icon(
              type == null ? icon : docTypeIcon(type),
              color: color,
              size: 20,
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  x.paper.name(lang),
                  style: const TextStyle(
                    color: HululDesign.clientInk,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (label != null) ...[
                  const SizedBox(height: 6),
                  HululStatusTag(
                    label: label,
                    foreground: color,
                    background: background,
                  ),
                ],
                if (canAdd) ...[
                  const SizedBox(height: 5),
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: TextButton.icon(
                      key: ValueKey('auth-add-${type.name}'),
                      style: TextButton.styleFrom(
                        foregroundColor: HululDesign.clientPrimary,
                        padding: EdgeInsets.zero,
                      ),
                      // Keep using the existing secure wallet editor.
                      onPressed: () =>
                          openDocEditor(context, type: type, memberId: ''),
                      icon: const Icon(Icons.add_a_photo_outlined, size: 17),
                      label: Text(t.authAddMissing),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
class _Consent {
  const _Consent(this.docs, this.photos);
  final Set<String> docs;
  final bool photos;
}

/// Explicit consent: nothing is ticked at the start; send only after the
/// "موافق" box.
class _ConsentSheet extends StatefulWidget {
  const _ConsentSheet({required this.docs});
  final List<WalletDoc> docs;

  @override
  State<_ConsentSheet> createState() => _ConsentSheetState();
}

class _ConsentSheetState extends State<_ConsentSheet> {
  final _docs = <String>{};
  bool _photos = true;
  bool _agree = false;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Column(mainAxisSize: MainAxisSize.min, children: [
      Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(20, 0, 8, 0),
        child: Row(children: [
          Expanded(
            child: Text(t.authConsentTitle,
                style: const TextStyle(fontSize: AppText.l, fontWeight: FontWeight.w800)),
          ),
          IconButton(
            tooltip: t.close,
            icon: const Icon(Icons.close, size: 26),
            onPressed: () => Navigator.pop(context),
          ),
        ]),
      ),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.softBlue,
            borderRadius: BorderRadius.circular(AppRadius.tile),
            border: Border.all(color: AppColors.line),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.shield_outlined, color: AppColors.primary, size: 19),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  widget.docs.isEmpty ? t.authConsentNone : t.authConsentNote,
                  style: const TextStyle(
                    color: AppColors.ink,
                    height: 1.5,
                    fontSize: AppText.s,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      Flexible(
        child: ListView(shrinkWrap: true, children: [
          for (final d in widget.docs)
            CheckboxListTile(
              key: ValueKey('auth-share-${d.id}'),
              value: _docs.contains(d.id),
              secondary: Icon(docTypeIcon(d.type), color: AppColors.primary),
              title: Text(docLabel(t, d)),
              subtitle: d.number.isEmpty ? null : Text(d.number, textDirection: TextDirection.ltr),
              onChanged: (v) => setState(() => v! ? _docs.add(d.id) : _docs.remove(d.id)),
            ),
          if (widget.docs.any((d) => d.files.isNotEmpty))
            SwitchListTile(
              key: const Key('auth-share-photos'),
              value: _photos,
              secondary: const Icon(Icons.photo_library_outlined, color: AppColors.primary),
              title: Text(t.sharePhotos),
              onChanged: (v) => setState(() => _photos = v),
            ),
          CheckboxListTile(
            key: const Key('auth-agree'),
            controlAffinity: ListTileControlAffinity.leading,
            value: _agree,
            title: Text(t.authConsentAgree, style: const TextStyle(fontWeight: FontWeight.w700)),
            onChanged: (v) => setState(() => _agree = v!),
          ),
        ]),
      ),
      Container(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
        decoration: const BoxDecoration(
          color: AppColors.card,
          border: Border(top: BorderSide(color: AppColors.line)),
        ),
        child: SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            key: const Key('auth-consent-send'),
            onPressed: _agree ? () => Navigator.pop(context, _Consent(_docs, _photos)) : null,
            icon: const Icon(Icons.send),
            label: Text(t.authSend),
          ),
        ),
      ),
    ]);
  }
}
