import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/widgets/missing_fields.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/drafts.dart';
import '../../../core/form_draft.dart';
import '../../../core/format.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/choice_pill.dart';
import '../../../core/widgets/pick_field.dart';
import '../../../l10n/app_localizations.dart';
import '../../documents/data/attachment.dart';
import '../../documents/data/attachments_repository.dart';
import '../../documents/ui/attachments_widgets.dart';
import '../data/family.dart';
import '../data/wallet_doc.dart';
import 'member_screen.dart';
import '../data/wallet_repository.dart';
import 'wallet_labels.dart';

Future<void> openDocEditor(BuildContext context,
        {WalletDoc? doc, String? memberId, WalletDocType? type}) =>
    Navigator.of(context).push(MaterialPageRoute<void>(
        builder: (_) => WalletDocScreen(doc: doc, memberId: memberId, type: type)));

/// Add or change one paper.
class WalletDocScreen extends ConsumerStatefulWidget {
  const WalletDocScreen({super.key, this.doc, this.memberId, this.type});

  final WalletDoc? doc;

  /// Type for a new paper (from a "missing paper" tile).
  final WalletDocType? type;

  /// Owner for a new paper ('' = me), e.g. when added from a member's file.
  final String? memberId;

  @override
  ConsumerState<WalletDocScreen> createState() => _WalletDocScreenState();
}

class _WalletDocScreenState extends ConsumerState<WalletDocScreen> {
  late WalletDocType _type = widget.doc?.type ?? widget.type ?? WalletDocType.residence;
  String? _memberId;
  late final _number = TextEditingController(text: widget.doc?.number ?? '');
  late final _title = TextEditingController(text: widget.doc?.title ?? '');
  final _titleKey = GlobalKey();
  bool _titleMissing = false;
  late DateTime? _expiry = widget.doc?.expiry;
  late List<Attachment> _kept = [...?widget.doc?.files];
  List<PickedFile> _new = [];
  bool _saving = false;

  // Round 19: leaving the form keeps what was typed (not the photos).
  late final FormDraft _draft = FormDraft(
    store: ref.read(draftStoreProvider),
    name: 'doc_${widget.doc?.id ?? 'new_${widget.type?.name ?? ''}'}',
    fields: {'number': _number, 'title': _title},
    extra: () => {'type': _type.name, if (_expiry != null) 'expiry': _expiry!.toIso8601String()},
    applyExtra: (x) {
      if (!mounted) return;
      setState(() {
        _type = WalletDocType.values.asNameMap()[x['type']] ?? _type;
        _expiry = DateTime.tryParse('${x['expiry'] ?? ''}') ?? _expiry;
      });
    },
  );

  @override
  void initState() {
    super.initState();
    _draft.start(onRestored: () => showDraftRestored(context, _draft));
  }

  @override
  void dispose() {
    _draft.dispose();
    _number.dispose();
    _title.dispose();
    super.dispose();
  }

  Future<void> _pickExpiry() async {
    final now = DateTime.now();
    final d = await showDatePicker(
      context: context,
      firstDate: DateTime(now.year - 10),
      lastDate: DateTime(now.year + 30),
      initialDate: _expiry ?? DateTime(now.year + 1, now.month, now.day),
    );
    if (d != null) setState(() => _expiry = d);
  }

  Future<void> _save() async {
    final t = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final nav = Navigator.of(context);
    if (_type == WalletDocType.other && _title.text.trim().isEmpty) {
      // Round 18: the empty name turns red and the screen goes to it.
      setState(() => _titleMissing = true);
      showMissing(_titleKey);
      messenger.showSnackBar(SnackBar(content: Text(t.wdTitleNeeded)));
      return;
    }
    setState(() => _saving = true);
    try {
      await ref.read(walletProvider.notifier).save(
            id: widget.doc?.id,
            type: _type,
            memberId: _ownerOf(ref.read(familyProvider).value ?? const <FamilyMember>[]),
            number: _number.text,
            expiry: _expiry,
            // Owner 2026-11-24: no note field any more; an old note stays.
            note: widget.doc?.note ?? '',
            title: _title.text,
            keptFiles: _kept,
            newFiles: _new,
          );
      await _draft.done();
      messenger.showSnackBar(SnackBar(content: Text(t.walletSaved)));
      nav.pop();
    } on StorageFullException {
      setState(() => _saving = false);
      messenger.showSnackBar(SnackBar(content: Text(t.attStorageFull)));
    }
  }

  Future<void> _delete() async {
    final t = AppLocalizations.of(context);
    final nav = Navigator.of(context);
    final yes = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(t.walletDeleteQ),
        content: Text(t.walletDeleteNote),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(t.cancel)),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () => Navigator.pop(c, true),
            child: Text(t.delete),
          ),
        ],
      ),
    );
    if (yes != true) return;
    await ref.read(walletProvider.notifier).delete(widget.doc!.id);
    nav.pop();
  }

  /// Chosen owner, else the paper's own, else the screen's ('' = me).
  String _ownerOf(List<FamilyMember> family) {
    if (_memberId != null) return _memberId!;
    final d = widget.doc;
    if (d == null) return widget.memberId ?? '';
    if (d.memberId.isNotEmpty) return d.memberId;
    if (d.person.isEmpty) return '';
    return family.where((m) => m.name == d.person).firstOrNull?.id ?? '';
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final label = Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700);
    Widget head(String s) => Padding(
          padding: const EdgeInsets.only(top: 18, bottom: 9),
          child: Row(
            children: [
              Container(
                width: 4,
                height: 21,
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  s,
                  style: label?.copyWith(fontSize: AppText.m, color: AppColors.ink),
                ),
              ),
            ],
          ),
        );
    final family = ref.watch(familyProvider).value ?? const <FamilyMember>[];
    final owner = _ownerOf(family);

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.doc == null ? t.walletAdd : t.walletEdit),
        actions: [
          if (widget.doc != null)
            IconButton(
              tooltip: t.delete,
              onPressed: _delete,
              icon: const Icon(Icons.delete_outline),
            ),
        ],
      ),
      body: ListView(padding: const EdgeInsets.all(AppSpace.m), children: [
        // Owner round 14: photo / file first, then the name (preset or own).
        head(t.wdFiles),
        AppCard(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final a in _kept)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    children: [
                      Expanded(child: AttachmentsList(files: [a])),
                      IconButton(
                        tooltip: t.attRemove,
                        onPressed: () => setState(() => _kept = [..._kept]..remove(a)),
                        icon: const Icon(Icons.close, color: AppColors.muted),
                      ),
                    ],
                  ),
                ),
              AttachmentsPicker(files: _new, onChanged: (f) => setState(() => _new = f)),
            ],
          ),
        ),
        head(t.wdType),
        PickField<WalletDocType>(
          key: const Key('wd-type'),
          title: t.wdType,
          value: _type,
          items: [
            for (final d in [
              ...walletPickOrder,
              if (_type == WalletDocType.idCard) WalletDocType.idCard,
              WalletDocType.other,
            ])
              PickItem(d, docTypeLabel(t, d), icon: docTypeIcon(d)),
          ],
          onChanged: (d) => setState(() => _type = d),
        ),
        if (_type == WalletDocType.other) ...[
          KeyedSubtree(key: _titleKey, child: head(t.wdTitle)),
          TextField(
            key: const Key('wd-title'),
            controller: _title,
            onChanged: (_) {
              if (_titleMissing) setState(() => _titleMissing = false);
            },
            decoration: InputDecoration(
                hintText: t.wdTitleHint, errorText: _titleMissing ? t.wdTitleNeeded : null),
          ),
        ],
        head(t.wdPerson),
        Wrap(spacing: 8, runSpacing: 8, children: [
          ChoicePill(
            key: const ValueKey('wd-owner-me'),
            icon: Icons.person,
            label: t.walletMe,
            selected: owner == '',
            onTap: () => setState(() => _memberId = ''),
          ),
          for (final m in family)
            ChoicePill(
              key: ValueKey('wd-owner-${m.id}'),
              icon: Icons.person_outline,
              label: m.name,
              selected: owner == m.id,
              onTap: () => setState(() => _memberId = m.id),
            ),
          // ChoicePill like the people (an ActionChip here drew its label
          // tiny and unreadable, walk 2026-11-26; same fix as wallet_screen).
          ChoicePill(
            key: const ValueKey('wd-owner-new'),
            icon: Icons.add,
            label: t.famAdd,
            selected: false,
            onTap: () async {
              final m = await openMemberEditor(context);
              if (m != null) setState(() => _memberId = m.id);
            },
          ),
        ]),
        // Owner round 9: each paper asks for its own number and date.
        if (docNumberLabel(t, _type) case final numberLabel?) ...[
          head(numberLabel),
          TextField(
            key: const Key('wd-number'),
            controller: _number,
            textDirection: TextDirection.ltr,
            decoration: InputDecoration(hintText: docNumberHint(_type) ?? t.wdNumberHint),
          ),
        ],
        if (docExpiryLabel(t, _type) case final expiryLabel?) ...[
        head(expiryLabel),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppRadius.tile),
            border: Border.all(color: AppColors.line),
          ),
          child: Row(children: [
            Expanded(
              child: OutlinedButton.icon(
                key: const Key('wd-expiry'),
                onPressed: _pickExpiry,
                icon: const Icon(Icons.event_outlined),
                label: Text(_expiry == null ? t.wdExpiryPick : fmtDate(context, numericDate, _expiry!)),
              ),
            ),
            if (_expiry != null)
              IconButton(
                tooltip: t.attRemove,
                onPressed: () => setState(() => _expiry = null),
                icon: const Icon(Icons.close, color: AppColors.muted),
              ),
          ]),
        ),
        const SizedBox(height: 7),
        Text(
          t.wdExpiryNote,
          style: const TextStyle(fontSize: AppText.s, color: AppColors.muted, height: 1.4),
        ),
        ],
        const SizedBox(height: AppSpace.l),
        FilledButton(
          key: const Key('wd-save'),
          onPressed: _saving ? null : _save,
          child: Text(t.save),
        ),
      ]),
    );
  }
}
