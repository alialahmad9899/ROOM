import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:material_ui/material_ui.dart';

import '../../../core/biometric_unlock.dart';
import '../../../core/vault.dart';
import '../../../core/widgets/pick_field.dart';
import '../../consents/consent_store.dart';
import '../../../core/format.dart';
import '../../../core/design/hulul_design.dart';
import '../../../core/design/hulul_design.dart';
import '../../../l10n/app_localizations.dart';
import 'package:go_router/go_router.dart';

import '../../requests/ui/new_request_screen.dart';
import '../data/wallet_doc.dart';
import '../data/family.dart';
import '../data/my_card_repository.dart';
import '../data/profile_share.dart';
import '../data/reminder_scheduler.dart';
import '../data/wallet_repository.dart';
import '../domain/wallet_rules.dart';
import '../domain/wallet_sections.dart';
import 'member_screen.dart';
import 'quick_add.dart';
import 'backup_card.dart';
import 'my_card_screen.dart';
import 'profile_share_card.dart';
import 'renew_screen.dart';
import 'wallet_doc_screen.dart';
import 'wallet_labels.dart';

/// "أوراقي": the client's important papers, closed with a 6-digit PIN.
/// Closes again after 2 minutes without touching and when the app goes to
/// the background.
class WalletScreen extends ConsumerStatefulWidget {
  const WalletScreen({super.key, this.initialTab = 0});

  /// 1 opens "أرقامي المهمة" (link from معلوماتي).
  final int initialTab;

  @override
  ConsumerState<WalletScreen> createState() => _WalletScreenState();
}

class _WalletScreenState extends ConsumerState<WalletScreen> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Lock when the app really leaves the screen. Not on "inactive": a
    // permission dialog, the share sheet or the notification shade cause
    // it and locked the wallet in the middle of saving.
    if (pickingNow) return; // our own camera or file chooser
    // Round 18 (owner): no lock at once when the app leaves the screen;
    // it locks after 5 minutes without use (VaultKey.idle), checked again
    // on coming back.
    if (state == AppLifecycleState.resumed) ref.read(vaultKeyProvider.notifier).checkIdle();
  }

  void _close() => ref.read(vaultKeyProvider.notifier).close();

  void _touch() => ref.read(vaultKeyProvider.notifier).touch();

  /// Numbers exist for me and real members only (old typed names: none).
  String _knownMember(String id) =>
      (ref.read(familyProvider).value ?? const <FamilyMember>[]).any((m) => m.id == id) ? id : '';

  /// 0 = my papers list, 1 = my important numbers (owner 2026-11-24: two
  /// clear parts instead of one long page).
  late int _tab = widget.initialTab;

  /// Whose file is open: '' = me, else a member id (owner 2026-11-24).
  String _person = '';

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final open = ref.watch(walletOpenProvider);
    final pins = ref.watch(pinStoreProvider);
    // A deleted member: back to my own file.
    final fam = ref.watch(familyProvider).value;
    if (_person.isNotEmpty && fam != null && !fam.any((m) => m.id == _person) &&
        !(ref.watch(walletProvider).value ?? const <WalletDoc>[]).any((d) => d.person == _person)) {
      _person = '';
    }
    // Keep the phone reminders in step with the papers.
    ref.listen(walletProvider, (_, next) {
      final docs = next.value;
      if (docs != null && ref.read(remindersOnProvider)) {
        ref.read(reminderSchedulerProvider).reschedule(docs, reminderTexts(t));
      }
    });
    // "خلّي المكتب يشوف ملفي" on: the office copy follows every change.
    void syncCopy() => ref.read(profileShareProvider.notifier).refresh(t);
    ref.listen(walletProvider, (_, _) => syncCopy());
    ref.listen(familyProvider, (_, _) => syncCopy());
    ref.listen(cardOfProvider(_knownMember(_person)), (_, _) => syncCopy());

    return Listener(
      onPointerDown: (_) => _touch(),
      child: Scaffold(
        backgroundColor: HululDesign.clientCanvas,
        appBar: AppBar(
          backgroundColor: HululDesign.clientCanvas,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          title: Text(
            t.walletTitle,
            style: const TextStyle(color: HululDesign.clientInk, fontWeight: FontWeight.w800),
          ),
          actions: [
            if (open)
              TextButton.icon(
                key: const Key('wallet-lock'),
                style: TextButton.styleFrom(
                  foregroundColor: HululDesign.clientPrimary,
                  backgroundColor: HululDesign.clientRaised,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(HululDesign.radiusMedium),
                  ),
                ),
                onPressed: _close,
                icon: const Icon(Icons.lock_outline),
                label: Text(t.walletLock),
              ),
          ],
        ),
        body: !pins.hasPin
            ? _PinSetup(onDone: () => setState(() {}))
            : open
                ? Column(children: [
                    Padding(
                      padding: const EdgeInsetsDirectional.fromSTEB(16, 12, 16, 0),
                      child: Row(
                        children: [
                          Expanded(
                            child: _WalletTabButton(
                              key: const Key('wtab-papers'),
                              icon: Icons.folder_copy_outlined,
                              label: t.wTabPapers,
                              selected: _tab == 0,
                              onTap: () => setState(() => _tab = 0),
                            ),
                          ),
                          const SizedBox(width: 9),
                          Expanded(
                            child: _WalletTabButton(
                              key: const Key('wtab-numbers'),
                              icon: Icons.pin_outlined,
                              label: t.wTabNumbers,
                              selected: _tab == 1,
                              onTap: () => setState(() => _tab = 1),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (ref.watch(profileShareAvailableProvider))
                      const Padding(
                        padding: EdgeInsets.fromLTRB(16, 10, 16, 0),
                        child: ProfileShareCard(),
                      ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                      child: _PeopleBar(
                        selected: _person,
                        onSelect: (id) => setState(() => _person = id),
                      ),
                    ),
                    Expanded(
                      child: _tab == 0
                          ? _DocList(key: ValueKey('docs-$_person'), person: _person)
                          : MyCardScreen(
                              key: ValueKey('card-$_person'),
                              embedded: true,
                              memberId: _knownMember(_person)),
                    ),
                  ])
                : const _Unlock(),
      ),
    );
  }
}
class _WalletTabButton extends StatelessWidget {
  const _WalletTabButton({
    super.key,
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
        color: selected
            ? HululDesign.clientPrimaryDeep
            : HululDesign.clientSurface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(13),
          side: BorderSide(
            color: selected
                ? HululDesign.clientPrimaryDeep
                : HululDesign.clientLine,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, color: selected ? Colors.white : HululDesign.clientPrimary, size: 19),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: selected ? Colors.white : HululDesign.clientInk,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
}

class _Intro extends StatelessWidget {
  const _Intro();

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return HululPanel(
      color: HululDesign.clientPrimaryDeep,
      borderColor: HululDesign.clientPrimaryDeep,
      padding: const EdgeInsets.all(19),
      child: Column(
        children: [
          Container(
            width: 66,
            height: 66,
            decoration: BoxDecoration(
              color: const Color(0x26FFFFFF),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0x35FFFFFF)),
            ),
            alignment: Alignment.center,
            child: const Icon(Icons.shield_outlined, color: Color(0xFFE3EEE6), size: 34),
          ),
          const SizedBox(height: 13),
          Text(
            t.walletTitle,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 7),
          Text(
            t.walletNote,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Color(0xFFE3EEE6), fontSize: 13, height: 1.55),
          ),
        ],
      ),
    );
  }
}



Widget _pinField(TextEditingController c, String label, {Key? key, VoidCallback? onDone}) =>
    TextField(
      key: key,
      controller: c,
      obscureText: true,
      keyboardType: TextInputType.number,
      textDirection: TextDirection.ltr,
      textAlign: TextAlign.center,
      maxLength: 6,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      style: const TextStyle(
        fontSize: 26,
        letterSpacing: 10,
        color: HululDesign.clientInk,
        fontWeight: FontWeight.w700,
      ),
      decoration: InputDecoration(
        labelText: label,
        counterText: '',
        filled: true,
        fillColor: HululDesign.clientSurface,
        labelStyle: const TextStyle(color: HululDesign.clientMuted),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: HululDesign.clientLine),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: HululDesign.clientPrimary, width: 1.5),
        ),
      ),
      onSubmitted: (_) => onDone?.call(),
    );

class _PinSetup extends ConsumerStatefulWidget {
  const _PinSetup({required this.onDone});

  final VoidCallback onDone;

  @override
  ConsumerState<_PinSetup> createState() => _PinSetupState();
}

class _PinSetupState extends ConsumerState<_PinSetup> {
  final _a = TextEditingController();
  final _b = TextEditingController();
  late bool _consent = ref.read(consentProvider) != null;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _a.dispose();
    _b.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final t = AppLocalizations.of(context);
    if (!pinValid(_a.text)) return setState(() => _error = t.pinSixDigits);
    if (_a.text != _b.text) return setState(() => _error = t.pinNotSame);
    if (!_consent) return setState(() => _error = t.walletConsentNeeded);
    setState(() => _busy = true);
    final key = await ref.read(pinStoreProvider).setPin(_a.text);
    await ref.read(biometricUnlockProvider).disable();
    if (ref.read(consentProvider) == null) await ref.read(consentProvider.notifier).give();
    ref.read(vaultKeyProvider.notifier).open(key);
    widget.onDone();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return ListView(
      padding: const EdgeInsetsDirectional.fromSTEB(20, 18, 20, 32),
      children: [
        const _Intro(),
        const SizedBox(height: 20),
        HululSectionHeading(
          title: t.pinPick,
          color: HululDesign.clientInk,
          mutedColor: HululDesign.clientMuted,
        ),
        HululPanel(
          padding: const EdgeInsets.all(15),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _pinField(_a, t.pinNew, key: const Key('pin-new')),
              const SizedBox(height: 11),
              _pinField(_b, t.pinAgain, key: const Key('pin-again')),
            ],
          ),
        ),
        const SizedBox(height: 14),
        HululPanel(
          padding: const EdgeInsetsDirectional.fromSTEB(12, 5, 12, 5),
          child: CheckboxListTile(
            key: const Key('wallet-consent'),
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            activeColor: HululDesign.clientPrimary,
            value: _consent,
            onChanged: (value) => setState(() => _consent = value ?? false),
            title: Text(
              t.walletConsent,
              style: const TextStyle(
                fontSize: 13,
                height: 1.5,
                color: HululDesign.clientInk,
              ),
            ),
          ),
        ),
        if (_error != null) ...[
          const SizedBox(height: 10),
          HululPanel(
            color: const Color(0xFFF8E6E5),
            borderColor: const Color(0xFFE4B9B7),
            child: Row(
              children: [
                const Icon(Icons.error_outline_rounded, color: Color(0xFFB64F50)),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _error!,
                    style: const TextStyle(color: Color(0xFFB64F50), fontSize: 12),
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 15),
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            key: const Key('pin-save'),
            style: FilledButton.styleFrom(
              backgroundColor: HululDesign.clientPrimary,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 15),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
            onPressed: _busy ? null : _save,
            child: _busy
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                  )
                : Text(t.pinSave),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          t.pinForgetNote,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 12,
            color: HululDesign.clientMuted,
            height: 1.5,
          ),
        ),
      ],
    );
  }
}
class _Unlock extends ConsumerStatefulWidget {
  const _Unlock();

  @override
  ConsumerState<_Unlock> createState() => _UnlockState();
}

class _UnlockState extends ConsumerState<_Unlock> {
  final _pin = TextEditingController();
  bool _busy = false;
  String? _error;
  bool _bio = false;

  @override
  void initState() {
    super.initState();
    Future.microtask(() async {
      final on = await ref.read(biometricUnlockProvider).enabled();
      if (!mounted || !on) return;
      setState(() => _bio = true);
      await _openBio();
    });
  }

  Future<void> _openBio() async {
    final t = AppLocalizations.of(context);
    final key = await ref.read(biometricUnlockProvider).unlock(t.bioReason);
    if (key != null && mounted) ref.read(vaultKeyProvider.notifier).open(key);
  }

  @override
  void dispose() {
    _pin.dispose();
    super.dispose();
  }

  Future<void> _open() async {
    final t = AppLocalizations.of(context);
    final pins = ref.read(pinStoreProvider);
    if (_busy || _pin.text.isEmpty) return;
    setState(() => _busy = true);
    final key = await pins.unlock(_pin.text);
    if (!mounted) return;
    _pin.clear();
    if (key != null) {
      ref.read(vaultKeyProvider.notifier).open(key);
      return;
    }
    setState(() {
      _busy = false;
      _error = pins.waitUntil != null ? null : t.pinWrong(pins.triesLeft);
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final wait = ref.read(pinStoreProvider).waitUntil;
    return ListView(
      padding: const EdgeInsetsDirectional.fromSTEB(18, 22, 18, 28),
      children: [
        const _Intro(),
        const SizedBox(height: 25),
        HululSectionHeading(title: t.pinAsk, color: HululDesign.clientInk),
        HululPanel(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (wait != null) ...[
                Text(
                  t.pinWait(fmtDate(context, DateFormat.Hm, wait)),
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: HululDesign.clientWarning, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 12),
                OutlinedButton(onPressed: () => setState(() {}), child: Text(t.retry)),
              ] else ...[
                _pinField(_pin, t.pinAsk, key: const Key('pin-open'), onDone: _open),
                if (_error != null) ...[
                  const SizedBox(height: 8),
                  Text(_error!, style: const TextStyle(color: HululDesign.clientWarning, fontSize: 12)),
                ],
                const SizedBox(height: 14),
                FilledButton.icon(
                  key: const Key('pin-open-btn'),
                  style: FilledButton.styleFrom(
                    backgroundColor: HululDesign.clientPrimary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: _busy ? null : _open,
                  icon: _busy
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : const Icon(Icons.lock_open),
                  label: Text(t.walletOpen, style: const TextStyle(fontWeight: FontWeight.w800)),
                ),
                if (_bio) ...[
                  const SizedBox(height: 9),
                  OutlinedButton.icon(
                    key: const Key('bio-open'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: HululDesign.clientPrimary,
                      side: const BorderSide(color: HululDesign.clientLine),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    onPressed: _openBio,
                    icon: const Icon(Icons.fingerprint),
                    label: Text(t.bioOpen),
                  ),
                ],
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _DocList extends ConsumerStatefulWidget {
  const _DocList({super.key, required this.person});

  /// '' = me, a member id, or an old typed name without a member.
  final String person;

  @override
  ConsumerState<_DocList> createState() => _DocListState();
}

class _DocListState extends ConsumerState<_DocList> {
  /// Status board filter; null = all papers.
  ExpiryState? _filter;

  /// Owner 2026-11-24: "شو بدك تعبّي؟" list; filled papers leave it.
  Future<void> _pick(String memberId, List<WalletDoc> mine) async {
    final t = AppLocalizations.of(context);
    final type = await showPickSheet<WalletDocType>(
      context,
      title: t.walletPick,
      items: [
        for (final d in stillToFill(mine))
          if (d != WalletDocType.other)
            PickItem(d, docTypeLabel(t, d), icon: docTypeIcon(d)),
        PickItem(WalletDocType.other, t.walletPickOther, icon: Icons.edit_note),
      ],
    );
    if (type == null || !mounted) return;
    // A Vollmacht for the office is signed in the app (owner 2026-11-24).
    if (type == WalletDocType.vollmacht && memberId.isEmpty) {
      await context.push('/vollmacht');
      return;
    }
    await openDocEditor(context, memberId: memberId, type: type);
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final all = ref.watch(walletProvider).value ?? const <WalletDoc>[];
    final family = ref.watch(familyProvider).value ?? const <FamilyMember>[];
    final now = DateTime.now();
    final member = family.where((item) => item.id == widget.person).firstOrNull;
    final memberId = member?.id ?? '';
    final docs = docsOf(widget.person, all, family);
    final shown = _filter == null
        ? docs
        : [for (final document in docs) if (expiryOf(document.expiry, now) == _filter) document];
    final name = member?.name ?? (widget.person.isEmpty ? t.walletMe : widget.person);

    return ListView(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 12, 16, 38),
      children: [
        _PersonCard(
          id: widget.person,
          title: name,
          sub: member == null ? null : _memberSub(context, member, now),
          onEdit: member == null ? null : () => openMemberEditor(context, member: member),
          onShare: null,
        ),
        const SizedBox(height: 13),
        HululPanel(
          color: HululDesign.clientSurface,
          borderColor: HululDesign.clientLine,
          radius: HululDesign.radiusLarge,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              FilledButton(
                key: const Key('wallet-scan'),
                style: FilledButton.styleFrom(
                  backgroundColor: HululDesign.clientPrimary,
                  foregroundColor: Colors.white,
                  minimumSize: const Size.fromHeight(55),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
                ),
                onPressed: () => addPaper(context, ref, memberId: memberId, camera: true),
                child: Row(
                  children: [
                    const Icon(Icons.document_scanner_outlined),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        docs.isEmpty ? t.walletScan : t.walletAddNew,
                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
                      ),
                    ),
                    Icon(
                      Directionality.of(context) == TextDirection.rtl
                          ? Icons.arrow_back_rounded
                          : Icons.arrow_forward_rounded,
                      size: 19,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Text(
                t.walletScanSub,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 12,
                  color: HululDesign.clientMuted,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                key: const Key('wallet-file'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: HululDesign.clientPrimary,
                  side: const BorderSide(color: HululDesign.clientLine),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
                ),
                onPressed: () => addPaper(context, ref, memberId: memberId, camera: false),
                icon: const Icon(Icons.folder_open_outlined),
                label: Text(t.walletFromPhone),
              ),
              Align(
                alignment: AlignmentDirectional.center,
                child: TextButton.icon(
                  key: const Key('wallet-pick'),
                  style: TextButton.styleFrom(foregroundColor: HululDesign.clientPrimary),
                  onPressed: () => _pick(memberId, docs),
                  icon: const Icon(Icons.edit_note_rounded),
                  label: Text(t.walletPick),
                ),
              ),
            ],
          ),
        ),
        if (docs.any((document) => document.expiry != null)) ...[
          const SizedBox(height: 20),
          _StatusBoard(
            counts: statusCounts(docs, now),
            selected: _filter,
            onSelect: (state) => setState(() => _filter = state == _filter ? null : state),
          ),
        ],
        if (docs.isNotEmpty) ...[
          const SizedBox(height: 17),
          HululSectionHeading(
            title: t.walletFilled,
            color: HululDesign.clientInk,
            mutedColor: HululDesign.clientMuted,
            trailing: HululStatusTag(
              label: westernDigits('${docs.length}'),
              foreground: HululDesign.clientPrimaryDeep,
              background: HululDesign.clientRaised,
            ),
          ),
        ],
        if (docs.isEmpty)
          HululPanel(
            color: HululDesign.clientRaised,
            borderColor: HululDesign.clientLine,
            child: Column(
              children: [
                const Icon(Icons.folder_open_outlined,
                    size: 28, color: HululDesign.clientPrimary),
                const SizedBox(height: 8),
                Text(
                  t.walletNoneYet,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: HululDesign.clientMuted,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
        if (_filter != null && shown.isEmpty)
          HululPanel(
            color: HululDesign.clientRaised,
            borderColor: HululDesign.clientLine,
            child: Text(
              t.filterEmpty,
              style: const TextStyle(color: HululDesign.clientMuted),
            ),
          ),
        for (final (section, list) in bySection(shown)) ...[
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(3, 13, 3, 7),
            child: Text(
              _sectionLabel(t, section),
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: HululDesign.clientMuted,
              ),
            ),
          ),
          for (final document in list)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _DocCard(doc: document, now: now),
            ),
        ],
        const SizedBox(height: 22),
        HululSectionHeading(
          title: t.wSettings,
          color: HululDesign.clientInk,
          mutedColor: HululDesign.clientMuted,
        ),
        const BackupCard(),
        const _BiometricCard(),
        const _RemindersCard(),
        const SizedBox(height: 6),
        Text(
          t.walletOpenNote,
          style: const TextStyle(
            fontSize: 12,
            color: HululDesign.clientMuted,
            height: 1.5,
          ),
        ),
      ],
    );
  }
}

/// Owner 2026-11-24: delete right on the card, after one question.
Future<void> _confirmDeleteDoc(BuildContext context, WidgetRef ref, WalletDoc doc) async {
  final t = AppLocalizations.of(context);
  final yes = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      backgroundColor: HululDesign.clientCanvas,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      title: Text(t.walletDeleteQ, style: const TextStyle(color: HululDesign.clientInk, fontWeight: FontWeight.w800)),
      content: Text(t.walletDeleteNote),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c, false), child: Text(t.cancel)),
        FilledButton(
          key: const Key('doc-delete-yes'),
          style: FilledButton.styleFrom(backgroundColor: const Color(0xFFB64F50), foregroundColor: Colors.white),
          onPressed: () => Navigator.pop(c, true),
          child: Text(t.delete),
        ),
      ],
    ),
  );
  if (yes == true) await ref.read(walletProvider.notifier).delete(doc.id);
}

class _DocCard extends ConsumerWidget {
  const _DocCard({required this.doc, required this.now});

  final WalletDoc doc;
  final DateTime now;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final state = expiryOf(doc.expiry, now);

    final tile = HululPanel(
      padding: EdgeInsets.zero,
      color: HululDesign.clientSurface,
      borderColor: HululDesign.clientLine,
      radius: HululDesign.radiusMedium,
      child: InkWell(
        borderRadius: BorderRadius.circular(HululDesign.radiusMedium),
        onTap: () => openDocEditor(context, doc: doc),
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(13, 13, 5, 13),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    width: 43,
                    height: 43,
                    decoration: BoxDecoration(
                      color: HululDesign.clientRaised,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    alignment: Alignment.center,
                    child: Icon(
                      docTypeIcon(doc.type),
                      color: HululDesign.clientPrimary,
                      size: 22,
                    ),
                  ),
                  const PositionedDirectional(
                    end: -4,
                    bottom: -4,
                    child: CircleAvatar(
                      radius: 9,
                      backgroundColor: HululDesign.clientSurface,
                      child: Icon(
                        Icons.check_circle,
                        color: HululDesign.clientSuccess,
                        size: 17,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      docLabel(t, doc),
                      style: const TextStyle(
                        color: HululDesign.clientInk,
                        fontWeight: FontWeight.w800,
                        fontSize: 14,
                      ),
                    ),
                    if (doc.number.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              doc.number,
                              textDirection: TextDirection.ltr,
                              style: const TextStyle(
                                color: HululDesign.clientMuted,
                                fontFeatures: [FontFeature.tabularFigures()],
                                letterSpacing: .5,
                                fontSize: 12,
                              ),
                            ),
                          ),
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            tooltip: t.copy,
                            icon: const Icon(
                              Icons.copy,
                              size: 17,
                              color: HululDesign.clientMuted,
                            ),
                            onPressed: () {
                              Clipboard.setData(
                                ClipboardData(text: doc.number),
                              );
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text(t.copied)),
                              );
                            },
                          ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 5),
                    Wrap(
                      spacing: 8,
                      runSpacing: 5,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        if (doc.expiry != null)
                          _ExpiryPill(
                            state: state,
                            expiry: doc.expiry!,
                            now: now,
                          ),
                        if (doc.files.isNotEmpty)
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.attach_file,
                                size: 15,
                                color: HululDesign.clientMuted,
                              ),
                              Text(
                                westernDigits('${doc.files.length}'),
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: HululDesign.clientMuted,
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              IconButton(
                key: ValueKey('doc-del-${doc.id}'),
                tooltip: t.delete,
                onPressed: () => _confirmDeleteDoc(context, ref, doc),
                icon: const Icon(
                  Icons.delete_outline,
                  color: HululDesign.clientMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );

    if (state != ExpiryState.soon && state != ExpiryState.expired) {
      return tile;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        tile,
        const SizedBox(height: 6),
        FilledButton.icon(
          key: ValueKey('renew-${doc.id}'),
          style: FilledButton.styleFrom(
            backgroundColor: HululDesign.clientPrimary,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          onPressed: () {
            final who = doc.person.isEmpty ? '' : ' (${doc.person})';
            final title = t.renewTitle(docTypeLabel(t, doc.type)) + who;
            if (doc.type == WalletDocType.residence) {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => RenewScreen(
                    title: title,
                    expiry: doc.expiry!,
                  ),
                ),
              );
              return;
            }
            context.push(
              '/new-request',
              extra: RequestPrefill(
                title: title,
                details: t.renewDetails(
                  fmtDate(context, numericDate, doc.expiry!),
                ),
                deadline: doc.expiry!.isAfter(now) ? doc.expiry : null,
              ),
            );
          },
          icon: const Icon(Icons.autorenew),
          label: Text(
            t.renewHelp,
            style: const TextStyle(fontWeight: FontWeight.w800),
          ),
        ),
      ],
    );
  }
}

String _sectionLabel(AppLocalizations t, WalletSection s) => switch (s) {
      WalletSection.identity => t.secIdentity,
      WalletSection.health => t.secHealth,
      WalletSection.family => t.secFamily,
      WalletSection.work => t.secWork,
      WalletSection.school => t.secSchool,
      WalletSection.other => t.secOther,
    };

/// Four tiles on top: expired / ending soon / valid / no date. Tap = filter.
class _StatusBoard extends StatelessWidget {
  const _StatusBoard({required this.counts, required this.selected, required this.onSelect});

  final Map<ExpiryState, int> counts;
  final ExpiryState? selected;
  final ValueChanged<ExpiryState> onSelect;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final tiles = [
      (
        ExpiryState.expired,
        t.stExpired,
        const Color(0xFFB64F50),
        const Color(0xFFF8E6E5),
        Icons.error_outline_rounded,
      ),
      (
        ExpiryState.soon,
        t.stSoon,
        HululDesign.clientWarning,
        HululDesign.clientWarningBg,
        Icons.schedule_rounded,
      ),
      (
        ExpiryState.ok,
        t.stOk,
        HululDesign.clientSuccess,
        HululDesign.clientSuccessBg,
        Icons.check_circle_outline_rounded,
      ),
      (
        ExpiryState.none,
        t.stNone,
        HululDesign.clientMuted,
        HululDesign.clientRaised,
        Icons.remove_circle_outline_rounded,
      ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                t.boardTitle,
                style: const TextStyle(
                  color: HululDesign.clientInk,
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            if (selected != null)
              TextButton(
                onPressed: () => onSelect(selected!),
                style: TextButton.styleFrom(foregroundColor: HululDesign.clientPrimary),
                child: Text(t.showAll),
              ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            for (final (state, label, fg, bg, icon) in tiles) ...[
              Expanded(
                child: Material(
                  color: bg,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(13),
                    side: BorderSide(
                      color: selected == state ? fg : HululDesign.clientLine,
                      width: selected == state ? 1.5 : 1,
                    ),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    key: ValueKey('board-${state.name}'),
                    onTap: () => onSelect(state),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 3),
                      child: Column(
                        children: [
                          Icon(icon, color: fg, size: 17),
                          const SizedBox(height: 5),
                          Text(
                            westernDigits('${counts[state] ?? 0}'),
                            style: TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.w800,
                              color: fg,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            label,
                            textAlign: TextAlign.center,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: fg,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              if (state != ExpiryState.none) const SizedBox(width: 6),
            ],
          ],
        ),
      ],
    );
  }
}

class _ExpiryPill extends StatelessWidget {
  const _ExpiryPill({required this.state, required this.expiry, required this.now});

  final ExpiryState state;
  final DateTime expiry;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final date = fmtDate(context, numericDate, expiry);
    final (foreground, background, label) = switch (state) {
      ExpiryState.expired => (
          const Color(0xFFB64F50),
          const Color(0xFFF8E6E5),
          t.expExpired(date),
        ),
      ExpiryState.soon => (
          HululDesign.clientWarning,
          HululDesign.clientWarningBg,
          t.expSoon(daysLeft(expiry, now)),
        ),
      _ => (
          HululDesign.clientSuccess,
          HululDesign.clientSuccessBg,
          t.expUntil(date),
        ),
    };
    return HululStatusTag(
      label: label,
      foreground: foreground,
      background: background,
    );
  }
}
String _memberSub(BuildContext context, FamilyMember m, DateTime now) {
  final t = AppLocalizations.of(context);
  final rel = relationLabel(t, m.relation);
  return m.birthDate == null ? rel : '$rel · ${t.famAge(ageOn(m.birthDate!, now))}';
}

/// Owner 2026-11-24: one clear file per person. Top row = who, the card =
/// that person's name, edit and "ابعت للمكتب".
class _PeopleBar extends ConsumerWidget {
  const _PeopleBar({required this.selected, required this.onSelect});

  final String selected;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final family = ref.watch(familyProvider).value ?? const <FamilyMember>[];
    final docs = ref.watch(walletProvider).value ?? const <WalletDoc>[];
    final loose = {
      for (final document in docs)
        if (document.memberId.isEmpty &&
            document.person.isNotEmpty &&
            !family.any((member) => member.name == document.person))
          document.person,
    };
    final people = [
      ('', t.walletMe, Icons.person_outline_rounded),
      for (final member in family)
        (member.id, member.name, Icons.person_outline_rounded),
      for (final name in loose)
        (name, name, Icons.person_outline_rounded),
    ];

    Widget personChoice({
      required Key key,
      required String label,
      required IconData icon,
      required bool active,
      required VoidCallback onTap,
    }) =>
        Material(
          color: active ? HululDesign.clientPrimaryDeep : HululDesign.clientSurface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(13),
            side: BorderSide(
              color: active ? HululDesign.clientPrimaryDeep : HululDesign.clientLine,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            key: key,
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    icon,
                    color: active ? Colors.white : HululDesign.clientPrimary,
                    size: 18,
                  ),
                  const SizedBox(width: 7),
                  Text(
                    label,
                    style: TextStyle(
                      color: active ? Colors.white : HululDesign.clientInk,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );

    return SizedBox(
      height: 44,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          for (final (id, name, icon) in people) ...[
            personChoice(
              key: ValueKey('person-${id.isEmpty ? 'me' : id}'),
              label: name,
              icon: icon,
              active: selected == id,
              onTap: () => onSelect(id),
            ),
            const SizedBox(width: 8),
          ],
          personChoice(
            key: const Key('fam-add'),
            label: t.famAddShort,
            icon: Icons.group_add_outlined,
            active: false,
            onTap: () async {
              final member = await openMemberEditor(context);
              if (member != null) onSelect(member.id);
            },
          ),
        ],
      ),
    );
  }
}

class _PersonCard extends StatelessWidget {
  const _PersonCard({
    required this.id,
    required this.title,
    required this.sub,
    required this.onEdit,
    required this.onShare,
  });

  final String id;
  final String title;
  final String? sub;
  final VoidCallback? onEdit;
  final VoidCallback? onShare;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return HululPanel(
      color: HululDesign.clientSurface,
      borderColor: HululDesign.clientLine,
      radius: HululDesign.radiusLarge,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 43,
                height: 43,
                decoration: BoxDecoration(
                  color: HululDesign.clientRaised,
                  borderRadius: BorderRadius.circular(13),
                ),
                alignment: Alignment.center,
                child: Icon(
                  id.isEmpty ? Icons.person_rounded : Icons.person_outline_rounded,
                  color: HululDesign.clientPrimary,
                  size: 22,
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: HululDesign.clientInk,
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                      ),
                    ),
                    if (sub != null) ...[
                      const SizedBox(height: 3),
                      Text(
                        sub!,
                        style: const TextStyle(
                          fontSize: 12,
                          color: HululDesign.clientMuted,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (onEdit != null)
                IconButton(
                  key: ValueKey('fam-edit-$id'),
                  tooltip: t.famEditShort,
                  color: HululDesign.clientPrimary,
                  onPressed: onEdit,
                  icon: const Icon(Icons.edit_outlined),
                ),
            ],
          ),
          if (onShare != null) ...[
            const SizedBox(height: 12),
            OutlinedButton.icon(
              key: const Key('share-office'),
              style: OutlinedButton.styleFrom(
                foregroundColor: HululDesign.clientPrimary,
                side: const BorderSide(color: HululDesign.clientLine),
              ),
              onPressed: onShare,
              icon: const Icon(Icons.send_outlined, size: 19),
              label: Text(t.shareOffice),
            ),
          ],
        ],
      ),
    );
  }
}

ReminderTexts reminderTexts(AppLocalizations t) =>
    (title: t.notifTitle, body: (int days) => t.notifBody(days));

/// On/off for phone reminders (6 months, 3 months, 1 month, 1 week, the day).
class _RemindersCard extends ConsumerWidget {
  const _RemindersCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final scheduler = ref.watch(reminderSchedulerProvider);
    final on = ref.watch(remindersOnProvider);
    return HululPanel(
      color: HululDesign.clientSurface,
      borderColor: HululDesign.clientLine,
      radius: HululDesign.radiusLarge,
      padding: const EdgeInsetsDirectional.fromSTEB(14, 6, 10, 6),
      child: SwitchListTile(
        key: const Key('reminders-switch'),
        contentPadding: EdgeInsets.zero,
        activeTrackColor: HululDesign.clientPrimary,
        secondary: const Icon(
          Icons.notifications_active_outlined,
          color: HululDesign.clientPrimary,
        ),
        value: scheduler.supported && on,
        onChanged: !scheduler.supported
            ? null
            : (value) async {
                final messenger = ScaffoldMessenger.of(context);
                if (value && !await scheduler.askPermission()) {
                  messenger.showSnackBar(SnackBar(content: Text(t.remDenied)));
                  return;
                }
                await ref.read(remindersOnProvider.notifier).set(value);
                final docs = ref.read(walletProvider).value ?? const <WalletDoc>[];
                value
                    ? await scheduler.reschedule(docs, reminderTexts(t))
                    : await scheduler.clear();
              },
        title: Text(
          t.remTitle,
          style: const TextStyle(
            color: HululDesign.clientInk,
            fontWeight: FontWeight.w800,
            fontSize: 13,
          ),
        ),
        subtitle: Text(
          scheduler.supported ? t.remSub : t.remWeb,
          style: const TextStyle(
            fontSize: 12,
            color: HululDesign.clientMuted,
            height: 1.4,
          ),
        ),
      ),
    );
  }
}

/// On/off for opening with fingerprint/face (only on phones that can).
class _BiometricCard extends ConsumerStatefulWidget {
  const _BiometricCard();

  @override
  ConsumerState<_BiometricCard> createState() => _BiometricCardState();
}

class _BiometricCardState extends ConsumerState<_BiometricCard> {
  bool? _available;
  bool _on = false;

  @override
  void initState() {
    super.initState();
    Future.microtask(() async {
      final bio = ref.read(biometricUnlockProvider);
      final a = await bio.available();
      final on = await bio.enabled();
      if (mounted) {
        setState(() {
          _available = a;
          _on = on;
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_available != true) return const SizedBox.shrink();
    final t = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: HululPanel(
        color: HululDesign.clientSurface,
        borderColor: HululDesign.clientLine,
        radius: HululDesign.radiusLarge,
        padding: const EdgeInsetsDirectional.fromSTEB(14, 6, 10, 6),
        child: SwitchListTile(
          key: const Key('bio-switch'),
          contentPadding: EdgeInsets.zero,
          activeTrackColor: HululDesign.clientPrimary,
          secondary: const Icon(
            Icons.fingerprint_rounded,
            color: HululDesign.clientPrimary,
          ),
          value: _on,
          onChanged: (value) async {
            final bio = ref.read(biometricUnlockProvider);
            final key = ref.read(vaultKeyProvider);
            var ok = false;
            if (value && key != null) {
              ok = await bio.enable(key, t.bioReason);
            } else if (!value) {
              await bio.disable();
            }
            if (mounted) setState(() => _on = value && ok);
          },
          title: Text(
            t.bioTitle,
            style: const TextStyle(
              color: HululDesign.clientInk,
              fontWeight: FontWeight.w800,
              fontSize: 13,
            ),
          ),
          subtitle: Text(
            t.bioSub,
            style: const TextStyle(
              fontSize: 12,
              color: HululDesign.clientMuted,
              height: 1.4,
            ),
          ),
        ),
      ),
    );
  }
}
