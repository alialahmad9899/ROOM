import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/drafts.dart';
import '../../../core/form_draft.dart';
import '../../../core/format.dart';
import '../../../core/design/hulul_design.dart';
import '../../../l10n/app_localizations.dart';
import '../data/family.dart';

String relationLabel(AppLocalizations t, Relation r) => switch (r) {
      Relation.spouse => t.relSpouse,
      Relation.child => t.relChild,
      Relation.parent => t.relParent,
      Relation.sibling => t.relSibling,
      Relation.other => t.relOther,
    };

/// Add or change a family member; returns the saved member.
Future<FamilyMember?> openMemberEditor(BuildContext context, {FamilyMember? member}) =>
    Navigator.of(context).push<FamilyMember>(
        MaterialPageRoute(builder: (_) => MemberScreen(member: member)));

class MemberScreen extends ConsumerStatefulWidget {
  const MemberScreen({super.key, this.member});

  final FamilyMember? member;

  @override
  ConsumerState<MemberScreen> createState() => _MemberScreenState();
}

class _MemberScreenState extends ConsumerState<MemberScreen> {
  late final _name = TextEditingController(text: widget.member?.name ?? '');
  late final _note = TextEditingController(text: widget.member?.note ?? '');
  late Relation _relation = widget.member?.relation ?? Relation.child;
  late DateTime? _birth = widget.member?.birthDate;
  late bool _officeOk = widget.member?.officeOk ?? false;
  String? _error;

  bool get _minor => _birth != null && ageOn(_birth!, DateTime.now()) < 18;

  // Round 19: leaving the form keeps what was typed.
  late final FormDraft _draft = FormDraft(
    store: ref.read(draftStoreProvider),
    name: 'member_${widget.member?.id ?? 'new'}',
    fields: {'name': _name},
    extra: () => {
      'relation': _relation.name,
      if (_birth != null) 'birth': _birth!.toIso8601String(),
      'officeOk': _officeOk,
    },
    applyExtra: (x) {
      if (!mounted) return;
      setState(() {
        _relation = Relation.values.asNameMap()[x['relation']] ?? _relation;
        _birth = DateTime.tryParse('${x['birth'] ?? ''}') ?? _birth;
        _officeOk = x['officeOk'] == true;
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
    _name.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _pickBirth() async {
    final now = DateTime.now();
    final d = await showDatePicker(
      context: context,
      firstDate: DateTime(now.year - 110),
      lastDate: now,
      initialDate: _birth ?? DateTime(now.year - 10),
      initialEntryMode: DatePickerEntryMode.calendarOnly,
    );
    if (d != null) setState(() => _birth = d);
  }

  Future<void> _save() async {
    final t = AppLocalizations.of(context);
    final nav = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    if (_name.text.trim().isEmpty) return setState(() => _error = t.required);
    try {
      final m = await ref.read(familyProvider.notifier).save(
            id: widget.member?.id,
            name: _name.text,
            relation: _relation,
            birthDate: _birth,
            note: _note.text, // field removed (owner 2026-11-24), old text kept
            officeOk: !_minor && _officeOk,
          );
      await _draft.done();
      nav.pop(m);
    } on StateError {
      // Wallet locked meanwhile: say so instead of doing nothing.
      messenger.showSnackBar(SnackBar(content: Text(t.walletLockedSave)));
      nav.pop();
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
        title: Text(t.famDeleteQ(widget.member!.name), style: const TextStyle(color: HululDesign.clientInk, fontWeight: FontWeight.w800)),
        content: Text(t.famDeleteNote),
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
    await ref.read(familyProvider.notifier).delete(widget.member!);
    nav.pop();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final editing = widget.member != null;
    final minor = _minor;

    InputDecoration decoration(String label, {String? hint, String? errorText}) => InputDecoration(
          labelText: label,
          hintText: hint,
          errorText: errorText,
          filled: true,
          fillColor: HululDesign.clientSurface,
          labelStyle: const TextStyle(color: HululDesign.clientMuted),
          hintStyle: const TextStyle(color: HululDesign.clientMuted),
          contentPadding: const EdgeInsetsDirectional.fromSTEB(14, 16, 14, 16),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: HululDesign.clientLine),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: HululDesign.clientPrimary, width: 1.5),
          ),
          errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: Color(0xFFB64F50)),
          ),
        );

    return Scaffold(
      backgroundColor: HululDesign.clientCanvas,
      appBar: AppBar(
        title: Text(editing ? t.famEdit : t.famAdd),
        backgroundColor: HululDesign.clientCanvas,
        foregroundColor: HululDesign.clientInk,
        elevation: 0,
        scrolledUnderElevation: 0,
        actions: [
          if (editing)
            IconButton(
              tooltip: t.delete,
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
            editing ? t.famEdit : t.famAdd,
            style: const TextStyle(
              color: HululDesign.clientInk,
              fontSize: 25,
              height: 1.2,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            t.famNameHint,
            style: const TextStyle(
              color: HululDesign.clientMuted,
              fontSize: 13,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 19),
          HululSectionHeading(
            title: t.famName,
            color: HululDesign.clientInk,
            mutedColor: HululDesign.clientMuted,
          ),
          HululPanel(
            padding: const EdgeInsets.all(13),
            child: TextField(
              key: const Key('fam-name'),
              controller: _name,
              textCapitalization: TextCapitalization.words,
              decoration: decoration(t.famName, errorText: _error),
              onChanged: (_) => setState(() => _error = null),
            ),
          ),
          const SizedBox(height: 19),
          HululSectionHeading(
            title: t.famRelation,
            color: HululDesign.clientInk,
            mutedColor: HululDesign.clientMuted,
          ),
          HululPanel(
            padding: const EdgeInsets.all(13),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final relation in Relation.values)
                  ChoiceChip(
                    key: ValueKey('rel-${relation.name}'),
                    label: Text(relationLabel(t, relation)),
                    selected: _relation == relation,
                    onSelected: (_) => setState(() => _relation = relation),
                    showCheckmark: true,
                    checkmarkColor: HululDesign.clientPrimary,
                    selectedColor: HululDesign.clientRaised,
                    backgroundColor: HululDesign.clientSurface,
                    side: BorderSide(
                      color: _relation == relation
                          ? HululDesign.clientPrimary
                          : HululDesign.clientLine,
                    ),
                    labelStyle: TextStyle(
                      color: _relation == relation
                          ? HululDesign.clientPrimaryDeep
                          : HululDesign.clientInk,
                      fontSize: 13,
                      fontWeight: _relation == relation ? FontWeight.w800 : FontWeight.w600,
                    ),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 19),
          HululSectionHeading(
            title: t.famBirth,
            color: HululDesign.clientInk,
            mutedColor: HululDesign.clientMuted,
          ),
          HululPanel(
            padding: const EdgeInsets.all(13),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                OutlinedButton.icon(
                  key: const Key('fam-birth'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: HululDesign.clientPrimary,
                    backgroundColor: HululDesign.clientSurface,
                    side: const BorderSide(color: HululDesign.clientLine),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
                  ),
                  onPressed: _pickBirth,
                  icon: const Icon(Icons.calendar_month_outlined),
                  label: Text(
                    _birth == null ? t.wdExpiryPick : fmtDate(context, numericDate, _birth!),
                  ),
                ),
                if (_birth != null) ...[
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      const Icon(Icons.cake_outlined,
                          size: 17, color: HululDesign.clientMuted),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          t.famBirth,
                          style: const TextStyle(
                            color: HululDesign.clientMuted,
                            fontSize: 12,
                          ),
                        ),
                      ),
                      HululStatusTag(
                        label: minor ? '<18' : '18+',
                        foreground: minor
                            ? HululDesign.clientWarning
                            : HululDesign.clientSuccess,
                        background: minor
                            ? HululDesign.clientWarningBg
                            : HululDesign.clientSuccessBg,
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          if (!minor) ...[
            const SizedBox(height: 19),
            HululPanel(
              color: _officeOk
                  ? HululDesign.clientSuccessBg
                  : HululDesign.clientSurface,
              borderColor: _officeOk
                  ? HululDesign.clientSuccess
                  : HululDesign.clientLine,
              padding: const EdgeInsetsDirectional.fromSTEB(13, 8, 13, 8),
              child: CheckboxListTile(
                key: const Key('fam-office-ok'),
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                activeColor: HululDesign.clientPrimary,
                value: _officeOk,
                onChanged: (value) => setState(() => _officeOk = value ?? false),
                title: Text(
                  t.famOfficeOk,
                  style: const TextStyle(
                    color: HululDesign.clientInk,
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                  ),
                ),
                subtitle: Text(
                  t.famOfficeOkSub,
                  style: const TextStyle(
                    color: HululDesign.clientMuted,
                    fontSize: 12,
                    height: 1.45,
                  ),
                ),
              ),
            ),
          ] else ...[
            const SizedBox(height: 12),
            HululPanel(
              color: HululDesign.clientRaised,
              borderColor: HululDesign.clientLine,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.family_restroom_rounded,
                    color: HululDesign.clientPrimary,
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      t.famOfficeOkSub,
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
          ],
          const SizedBox(height: 23),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              key: const Key('fam-save'),
              style: FilledButton.styleFrom(
                backgroundColor: HululDesign.clientPrimary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 15),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
              ),
              onPressed: _save,
              child: Text(t.save),
            ),
          ),
        ],
      ),
    );
  }}
