import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/drafts.dart';
import '../../../core/form_draft.dart';
import '../../../core/format.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/choice_pill.dart';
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
        title: Text(t.famDeleteQ(widget.member!.name)),
        content: Text(t.famDeleteNote),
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
    await ref.read(familyProvider.notifier).delete(widget.member!);
    nav.pop();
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

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.member == null ? t.famAdd : t.famEdit),
        actions: [
          if (widget.member != null)
            IconButton(tooltip: t.delete, onPressed: _delete, icon: const Icon(Icons.delete_outline)),
        ],
      ),
      body: ListView(padding: const EdgeInsets.all(AppSpace.m), children: [
        head(t.famName),
        TextField(
          key: const Key('fam-name'),
          controller: _name,
          decoration: InputDecoration(hintText: t.famNameHint, errorText: _error),
          onChanged: (_) => setState(() => _error = null),
        ),
        head(t.famRelation),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final r in Relation.values)
            ChoicePill(
              key: ValueKey('rel-${r.name}'),
              label: relationLabel(t, r),
              selected: _relation == r,
              onTap: () => setState(() => _relation = r),
            ),
        ]),
        head(t.famBirth),
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppRadius.tile),
            border: Border.all(color: AppColors.line),
          ),
          child: OutlinedButton.icon(
            onPressed: _pickBirth,
            icon: const Icon(Icons.cake_outlined),
            label: Text(_birth == null ? t.wdExpiryPick : fmtDate(context, numericDate, _birth!)),
          ),
        ),
        // Round 18 (owner, GDPR): an adult's papers reach the office (via
        // "خلّي المكتب يشوف ملفي") only with his own OK; children are
        // covered by the parent's consent.
        if (!_minor) ...[
          const SizedBox(height: AppSpace.m),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.softBlue,
              borderRadius: BorderRadius.circular(AppRadius.tile),
              border: Border.all(color: AppColors.line),
            ),
            child: CheckboxListTile(
              key: const Key('fam-office-ok'),
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              value: _officeOk,
              onChanged: (v) => setState(() => _officeOk = v ?? false),
              title: Text(t.famOfficeOk, style: const TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text(
                t.famOfficeOkSub,
                style: const TextStyle(fontSize: AppText.s, color: AppColors.muted, height: 1.4),
              ),
            ),
          ),
        ],
        const SizedBox(height: AppSpace.l),
        FilledButton(key: const Key('fam-save'), onPressed: _save, child: Text(t.save)),
      ]),
    );
  }
}
