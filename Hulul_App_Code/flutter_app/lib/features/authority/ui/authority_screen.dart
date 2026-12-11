import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/format.dart';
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
      appBar: AppBar(title: Text(t.authTile)),
      body: ListView(padding: const EdgeInsets.all(AppSpace.m), children: [
        Container(
          padding: const EdgeInsets.all(13),
          decoration: BoxDecoration(
            color: AppColors.softBlue,
            borderRadius: BorderRadius.circular(AppRadius.tile),
            border: Border.all(color: AppColors.line),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.account_balance_outlined, color: AppColors.primary, size: 21),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  t.authIntro,
                  style: const TextStyle(height: 1.5, color: AppColors.ink, fontSize: AppText.s),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          key: const Key('auth-search'),
          decoration: InputDecoration(prefixIcon: const Icon(Icons.search), hintText: t.authSearch),
          onChanged: (v) => setState(() => _q = v),
        ),
        const SizedBox(height: 8),
        if (found.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 24),
            child: Text(t.authNone, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.muted)),
          ),
        for (final g in AuthorityGroup.values)
          if (found.any((s) => s.group == g)) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 14, 4, 6),
              child: Row(children: [
                Icon(_groupIcon(g), color: AppColors.primary, size: 20),
                const SizedBox(width: 8),
                Text(authorityGroupLabel(t, g),
                    style: const TextStyle(fontSize: AppText.l, fontWeight: FontWeight.w800)),
              ]),
            ),
            AppCard(
              padding: EdgeInsets.zero,
              child: Column(children: [
                for (final s in found.where((s) => s.group == g))
                  ListTile(
                    key: ValueKey('auth-${s.id}'),
                    title: Text(s.name(lang), style: const TextStyle(fontWeight: FontWeight.w700)),
                    trailing: Icon(
                      Directionality.of(context) == TextDirection.rtl ? Icons.chevron_left : Icons.chevron_right,
                    ),
                    onTap: () => context.push('/authority/${s.id}'),
                  ),
              ]),
            ),
          ],
      ]),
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
    final s = authorityById(widget.id);
    if (s == null) return Scaffold(appBar: AppBar(), body: Center(child: Text(t.authNone)));
    final lang = _lang(context);
    final open = ref.watch(walletOpenProvider);
    final docs = open ? (ref.watch(walletProvider).value ?? const <WalletDoc>[]) : const <WalletDoc>[];
    final m = matchService(s, docs, DateTime.now());
    final typed = m.where((x) => x.paper.type != null).length;
    final have = m.where((x) => x.state == PaperState.have).length;
    return Scaffold(
      appBar: AppBar(title: Text(s.name(lang))),
      body: ListView(padding: const EdgeInsets.all(AppSpace.m), children: [
        Container(
          padding: const EdgeInsets.all(13),
          decoration: BoxDecoration(
            color: AppColors.softBlue,
            borderRadius: BorderRadius.circular(AppRadius.tile),
            border: Border.all(color: AppColors.line),
          ),
          child: Text(
            s.about(lang),
            style: const TextStyle(
              height: 1.55,
              fontSize: AppText.s,
              color: AppColors.ink,
            ),
          ),
        ),
        const SizedBox(height: 10),
        Row(children: [
          const Icon(Icons.account_balance_outlined, size: 18, color: AppColors.primary),
          const SizedBox(width: 6),
          Expanded(
            child: Text(t.authOffice(s.office(lang)),
                style: const TextStyle(fontWeight: FontWeight.w700)),
          ),
        ]),
        const SizedBox(height: 16),
        Row(children: [
          Expanded(
            child: Text(t.authPapers,
                style: const TextStyle(fontSize: AppText.l, fontWeight: FontWeight.w800)),
          ),
          if (open && typed > 0)
            Text(t.authCount(westernDigits('$have'), westernDigits('$typed')),
                key: const Key('auth-count'),
                style: const TextStyle(color: AppColors.primaryStrong, fontWeight: FontWeight.w700)),
        ]),
        const SizedBox(height: 8),
        if (!open)
          Container(
            key: const Key('auth-locked'),
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
                color: AppColors.softBlue,
                borderRadius: BorderRadius.circular(AppRadius.button),
                border: Border.all(color: AppColors.line)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Text(t.authLocked, style: const TextStyle(height: 1.5)),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                key: const Key('auth-unlock'),
                onPressed: _openWallet,
                icon: const Icon(Icons.lock_open),
                label: Text(t.authUnlock),
              ),
            ]),
          ),
        AppCard(
          padding: EdgeInsets.zero,
          child: Column(children: [
            for (final (i, x) in m.indexed) _PaperRow(key: ValueKey('auth-paper-$i'), x: x, open: open, lang: lang),
          ]),
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(AppRadius.button),
              border: Border.all(color: AppColors.line)),
          child: Text(
            t.authNote.replaceAll(RegExp(r'[()]'), ''),
            style: const TextStyle(fontSize: AppText.s, color: AppColors.muted, height: 1.5),
          ),
        ),
        const SizedBox(height: AppSpace.l),
        if (_sentId == null)
          FilledButton.icon(
            key: const Key('auth-send'),
            onPressed: _busy ? null : () => _send(s, m),
            icon: _busy
                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.send),
            label: Text(t.authSend),
          )
        else
          FilledButton.icon(
            key: const Key('auth-open-request'),
            onPressed: () => context.push('/request/$_sentId'),
            icon: const Icon(Icons.folder_open),
            label: Text(t.authOpenRequest),
          ),
      ]),
    );
  }
}

class _PaperRow extends ConsumerWidget {
  const _PaperRow({super.key, required this.x, required this.open, required this.lang});

  final PaperMatch x;
  final bool open;
  final String lang;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final type = x.paper.type;
    final (label, color, soft, icon) = !open && type != null
        ? (null, AppColors.muted, AppColors.surface, Icons.description_outlined)
        : switch (x.state) {
            PaperState.have => (t.authHave, AppColors.okInk, AppColors.okSoft, Icons.check_circle),
            PaperState.missing => (t.authMissing, AppColors.error, AppColors.errorSoft, Icons.error_outline),
            PaperState.expired => (t.authExpired, AppColors.error, AppColors.errorSoft, Icons.event_busy),
            PaperState.check => (t.authCheck, AppColors.warning, AppColors.warningSoft, Icons.help_outline),
          };
    final canAdd = open && type != null && (x.state == PaperState.missing || x.state == PaperState.expired);
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(type == null ? icon : docTypeIcon(type), color: color),
        const SizedBox(width: 10),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(x.paper.name(lang), style: const TextStyle(fontWeight: FontWeight.w700)),
            if (label != null) ...[
              const SizedBox(height: 4),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(color: soft, borderRadius: BorderRadius.circular(AppRadius.pill)),
                child: Text(label, style: TextStyle(fontSize: AppText.xs, color: color, fontWeight: FontWeight.w700)),
              ),
            ],
            if (canAdd)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton.icon(
                  key: ValueKey('auth-add-${type.name}'),
                  style: TextButton.styleFrom(padding: EdgeInsets.zero),
                  // The normal wallet form; back here when saved, the list
                  // updates by itself (walletProvider).
                  onPressed: () => openDocEditor(context, type: type, memberId: ''),
                  icon: const Icon(Icons.add_a_photo_outlined, size: 18),
                  label: Text(t.authAddMissing),
                ),
              ),
          ]),
        ),
      ]),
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
