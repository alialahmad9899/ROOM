import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/choice_pill.dart';
import '../../requests/ui/request_widgets.dart' show formatDate;
import '../../../core/vault.dart';
import '../../../l10n/app_localizations.dart';
import '../../documents/data/attachment.dart';
import '../../documents/data/attachments_repository.dart';
import '../../documents/ui/attachments_widgets.dart';
import '../../documents/ui/scan_screen.dart';
import '../data/wallet_doc.dart';
import '../data/wallet_repository.dart';
import 'wallet_labels.dart';

/// Where the new file comes from: the scanner (one PDF) or the phone.
typedef PaperSource = Future<PickedFile?> Function(BuildContext context, bool camera);

final paperSourceProvider = Provider<PaperSource>((ref) => (context, camera) async {
      if (camera) return openScanner(context);
      return (await pickAttachments(context, alreadyPicked: 0, single: true)).firstOrNull;
    });

/// Names offered with one tap.
const _quickTypes = [
  WalletDocType.passport,
  WalletDocType.residence,
  WalletDocType.healthCard,
  WalletDocType.anmeldung,
  WalletDocType.rentContract,
  WalletDocType.bescheid,
];

/// Round 13 (owner: "تصوير ثم PDF والشخص بيسميه"): get the file, ask only for
/// its name, save. The end date is optional (it drives the reminders).
Future<void> addPaper(BuildContext context, WidgetRef ref,
    {required String memberId, required bool camera}) async {
  final file = await ref.read(paperSourceProvider)(context, camera);
  if (file == null || !context.mounted) return;
  ref.read(vaultKeyProvider.notifier).touch();
  await showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    showDragHandle: true,
    // A tap beside the sheet must not throw the scan away.
    isDismissible: false,
    enableDrag: false,
    builder: (_) => _NamePaper(file: file, memberId: memberId),
  );
}

class _NamePaper extends ConsumerStatefulWidget {
  const _NamePaper({required this.file, required this.memberId});

  final PickedFile file;
  final String memberId;

  @override
  ConsumerState<_NamePaper> createState() => _NamePaperState();
}

class _NamePaperState extends ConsumerState<_NamePaper> {
  final _name = TextEditingController();
  WalletDocType? _type;
  DateTime? _expiry;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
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
    if (d != null && mounted) setState(() => _expiry = d);
  }

  Future<void> _save() async {
    final t = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final nav = Navigator.of(context);
    final name = _name.text.trim();
    // A tapped name keeps its kind (icon, section); an own name is "other".
    final type = _type != null && name == docTypeLabel(t, _type!) ? _type! : WalletDocType.other;
    setState(() => _saving = true);
    try {
      await ref.read(walletProvider.notifier).save(
        type: type,
        memberId: widget.memberId,
        number: '',
        expiry: _expiry,
        note: '',
        title: name,
        keptFiles: const [],
        newFiles: [widget.file],
      );
      nav.pop();
      messenger.showSnackBar(SnackBar(content: Text(t.walletSaved)));
    } on StorageFullException {
      messenger.showSnackBar(SnackBar(content: Text(t.attStorageFull)));
      if (mounted) setState(() => _saving = false);
    } on StateError {
      // Locked meanwhile: nothing was saved.
      nav.pop();
      messenger.showSnackBar(SnackBar(content: Text(t.walletOpenNote)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Listener(
      onPointerDown: (_) => ref.read(vaultKeyProvider.notifier).touch(),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(16, 0, 16, 12 + MediaQuery.viewInsetsOf(context).bottom),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(t.paperName,
                style: const TextStyle(fontSize: AppText.l, fontWeight: FontWeight.w800)),
            const SizedBox(height: 10),
            TextField(
              key: const Key('wallet-name'),
              controller: _name,
              autofocus: true,
              maxLength: 60,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(hintText: t.paperNameHint, counterText: ''),
            ),
            const SizedBox(height: 8),
            Wrap(spacing: 8, runSpacing: 6, children: [
              for (final d in _quickTypes)
                ChoicePill(
                  key: ValueKey('name-${d.name}'),
                  label: docTypeLabel(t, d),
                  selected: _type == d,
                  onTap: () => setState(() {
                    _type = d;
                    _name.text = docTypeLabel(t, d);
                  }),
                ),
            ]),
            TextButton.icon(
              key: const Key('wallet-expiry'),
              onPressed: _pickExpiry,
              icon: const Icon(Icons.event_outlined),
              label: Text(_expiry == null
                  ? t.paperExpiry
                  : t.deadlineLabel(formatDate(context, _expiry!))),
            ),
            const SizedBox(height: 4),
            FilledButton.icon(
              key: const Key('wallet-name-save'),
              onPressed: _saving || _name.text.trim().isEmpty ? null : _save,
              icon: const Icon(Icons.check),
              label: Text(t.paperSave),
            ),
            TextButton(
              onPressed: _saving ? null : () => Navigator.pop(context),
              child: Text(t.cancel),
            ),
          ]),
        ),
      ),
    );
  }
}
