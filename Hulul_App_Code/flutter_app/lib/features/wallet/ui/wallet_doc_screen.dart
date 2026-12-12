import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/widgets/missing_fields.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/drafts.dart';
import '../../../core/form_draft.dart';
import '../../../core/format.dart';
import '../../../core/design/hulul_design.dart';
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
        backgroundColor: HululDesign.clientCanvas,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: Text(t.walletDeleteQ, style: const TextStyle(color: HululDesign.clientInk, fontWeight: FontWeight.w800)),
        content: Text(t.walletDeleteNote),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(t.cancel)),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: const Color(0xFFB64F50), foregroundColor: Colors.white),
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
    final family = ref.watch(familyProvider).value ?? const <FamilyMember>[];
    final owner = _ownerOf(family);
    final numberLabel = docNumberLabel(t, _type);
    final expiryLabel = docExpiryLabel(t, _type);

    Widget head(String title) => HululSectionHeading(
          title: title,
          color: HululDesign.clientInk,
          mutedColor: HululDesign.clientMuted,
        );

    Widget choiceChip({
      required Key key,
      required String label,
      required bool selected,
      required VoidCallback onTap,
      IconData? icon,
    }) =>
        ChoiceChip(
          key: key,
          label: Text(label),
          avatar: icon == null
              ? null
              : Icon(
                  icon,
                  size: 17,
                  color: selected ? HululDesign.clientPrimary : HululDesign.clientMuted,
                ),
          selected: selected,
          onSelected: (_) => onTap(),
          showCheckmark: true,
          checkmarkColor: HululDesign.clientPrimary,
          selectedColor: HululDesign.clientRaised,
          backgroundColor: HululDesign.clientSurface,
          side: BorderSide(
            color: selected ? HululDesign.clientPrimary : HululDesign.clientLine,
          ),
          labelStyle: TextStyle(
            color: selected ? HululDesign.clientPrimaryDeep : HululDesign.clientInk,
            fontSize: 12,
            fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
          ),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        );

    return Scaffold(
      backgroundColor: HululDesign.clientCanvas,
      appBar: AppBar(
        title: Text(widget.doc == null ? t.walletAdd : t.walletEdit),
        backgroundColor: HululDesign.clientCanvas,
        foregroundColor: HululDesign.clientInk,
        elevation: 0,
        scrolledUnderElevation: 0,
        actions: [
          if (widget.doc != null)
            IconButton(
              tooltip: t.delete,
              color: const Color(0xFFB64F50),
              onPressed: _delete,
              icon: const Icon(Icons.delete_outline_rounded),
            ),
          const SizedBox(width: 4),
        ],
      ),
      body: ListView(
        padding: const EdgeInsetsDirectional.fromSTEB(20, 8, 20, 30),
        children: [
          Text(
            widget.doc == null ? t.walletAdd : t.walletEdit,
            style: const TextStyle(
              color: HululDesign.clientInk,
              fontSize: 24,
              height: 1.2,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 7),
          Text(
            t.wdFiles,
            style: const TextStyle(
              color: HululDesign.clientMuted,
              fontSize: 13,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 18),
          head(t.wdFiles),
          HululPanel(
            color: HululDesign.clientSurface,
            borderColor: HululDesign.clientLine,
            padding: const EdgeInsets.all(13),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final attachment in _kept)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 9),
                    child: Row(
                      children: [
                        Expanded(child: AttachmentsList(files: [attachment])),
                        IconButton(
                          tooltip: t.attRemove,
                          color: HululDesign.clientMuted,
                          onPressed: () => setState(
                            () => _kept = [..._kept]..remove(attachment),
                          ),
                          icon: const Icon(Icons.close_rounded),
                        ),
                      ],
                    ),
                  ),
                AttachmentsPicker(
                  files: _new,
                  onChanged: (files) => setState(() => _new = files),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          head(t.wdType),
          OutlinedButton(
            key: const Key('wd-type'),
            style: OutlinedButton.styleFrom(
              foregroundColor: HululDesign.clientInk,
              backgroundColor: HululDesign.clientSurface,
              side: const BorderSide(color: HululDesign.clientLine),
              padding: const EdgeInsetsDirectional.fromSTEB(14, 15, 14, 15),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
            onPressed: () async {
              final selected = await showPickSheet<WalletDocType>(
                context,
                title: t.wdType,
                items: [
                  for (final item in [
                    ...walletPickOrder,
                    if (_type == WalletDocType.idCard) WalletDocType.idCard,
                    WalletDocType.other,
                  ])
                    PickItem(item, docTypeLabel(t, item), icon: docTypeIcon(item)),
                ],
              );
              if (selected != null) setState(() => _type = selected);
            },
            child: Row(
              children: [
                Icon(docTypeIcon(_type), color: HululDesign.clientPrimary),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    docTypeLabel(t, _type),
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
                const Icon(Icons.unfold_more_rounded, color: HululDesign.clientMuted),
              ],
            ),
          ),
          if (_type == WalletDocType.other) ...[
            const SizedBox(height: 17),
            KeyedSubtree(key: _titleKey, child: head(t.wdTitle)),
            TextField(
              key: const Key('wd-title'),
              controller: _title,
              onChanged: (_) {
                if (_titleMissing) setState(() => _titleMissing = false);
              },
              decoration: InputDecoration(
                labelText: t.wdTitle,
                hintText: t.wdTitleHint,
                errorText: _titleMissing ? t.wdTitleNeeded : null,
                filled: true,
                fillColor: HululDesign.clientSurface,
                labelStyle: const TextStyle(color: HululDesign.clientMuted),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(13),
                  borderSide: const BorderSide(color: HululDesign.clientLine),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(13),
                  borderSide: const BorderSide(color: HululDesign.clientPrimary, width: 1.5),
                ),
                errorBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(13),
                  borderSide: const BorderSide(color: Color(0xFFB64F50)),
                ),
              ),
            ),
          ],
          const SizedBox(height: 19),
          head(t.wdPerson),
          HululPanel(
            color: HululDesign.clientSurface,
            borderColor: HululDesign.clientLine,
            padding: const EdgeInsets.all(13),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                choiceChip(
                  key: const ValueKey('wd-owner-me'),
                  label: t.walletMe,
                  selected: owner == '',
                  icon: Icons.person_outline_rounded,
                  onTap: () => setState(() => _memberId = ''),
                ),
                for (final member in family)
                  choiceChip(
                    key: ValueKey('wd-owner-${member.id}'),
                    label: member.name,
                    selected: owner == member.id,
                    icon: Icons.person_outline_rounded,
                    onTap: () => setState(() => _memberId = member.id),
                  ),
                choiceChip(
                  key: const ValueKey('wd-owner-new'),
                  label: t.famAdd,
                  selected: false,
                  icon: Icons.group_add_outlined,
                  onTap: () async {
                    final member = await openMemberEditor(context);
                    if (member != null) setState(() => _memberId = member.id);
                  },
                ),
              ],
            ),
          ),
          if (numberLabel case final label?) ...[
            const SizedBox(height: 18),
            head(label),
            TextField(
              key: const Key('wd-number'),
              controller: _number,
              textDirection: TextDirection.ltr,
              decoration: InputDecoration(
                labelText: label,
                hintText: docNumberHint(_type) ?? t.wdNumberHint,
                filled: true,
                fillColor: HululDesign.clientSurface,
                labelStyle: const TextStyle(color: HululDesign.clientMuted),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(13),
                  borderSide: const BorderSide(color: HululDesign.clientLine),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(13),
                  borderSide: const BorderSide(color: HululDesign.clientPrimary, width: 1.5),
                ),
              ),
            ),
          ],
          if (expiryLabel case final label?) ...[
            const SizedBox(height: 18),
            head(label),
            HululPanel(
              color: HululDesign.clientSurface,
              borderColor: HululDesign.clientLine,
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          key: const Key('wd-expiry'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: HululDesign.clientPrimary,
                            side: const BorderSide(color: HululDesign.clientLine),
                            padding: const EdgeInsets.symmetric(vertical: 13),
                          ),
                          onPressed: _pickExpiry,
                          icon: const Icon(Icons.event_outlined),
                          label: Text(
                            _expiry == null
                                ? t.wdExpiryPick
                                : fmtDate(context, numericDate, _expiry!),
                          ),
                        ),
                      ),
                      if (_expiry != null)
                        IconButton(
                          tooltip: t.attRemove,
                          color: HululDesign.clientMuted,
                          onPressed: () => setState(() => _expiry = null),
                          icon: const Icon(Icons.close_rounded),
                        ),
                    ],
                  ),
                  const SizedBox(height: 7),
                  Text(
                    t.wdExpiryNote,
                    style: const TextStyle(
                      fontSize: 12,
                      color: HululDesign.clientMuted,
                      height: 1.45,
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 22),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              key: const Key('wd-save'),
              style: FilledButton.styleFrom(
                backgroundColor: HululDesign.clientPrimary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 15),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              onPressed: _saving ? null : _save,
              child: _saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : Text(t.save),
            ),
          ),
        ],
      ),
    );
  }
  }
}
