import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design/hulul_design.dart';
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
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    return Listener(
      onPointerDown: (_) => ref.read(vaultKeyProvider.notifier).touch(),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsetsDirectional.fromSTEB(20, 7, 20, 16 + bottomInset),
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
                    child: const Icon(
                      Icons.drive_file_rename_outline_rounded,
                      color: HululDesign.clientPrimary,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Text(
                      t.paperName,
                      style: const TextStyle(
                        color: HululDesign.clientInk,
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                t.paperNameHint,
                style: const TextStyle(
                  color: HululDesign.clientMuted,
                  fontSize: 13,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 17),
              TextField(
                key: const Key('wallet-name'),
                controller: _name,
                autofocus: true,
                maxLength: 60,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  labelText: t.paperName,
                  hintText: t.paperNameHint,
                  counterText: '',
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
                ),
              ),
              const SizedBox(height: 17),
              HululSectionHeading(
                title: t.wdType,
                color: HululDesign.clientInk,
                mutedColor: HululDesign.clientMuted,
              ),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final type in _quickTypes)
                    ChoiceChip(
                      key: ValueKey('name-${type.name}'),
                      label: Text(docTypeLabel(t, type)),
                      avatar: Icon(
                        docTypeIcon(type),
                        size: 17,
                        color: _type == type
                            ? HululDesign.clientPrimary
                            : HululDesign.clientMuted,
                      ),
                      selected: _type == type,
                      onSelected: (_) => setState(() {
                        _type = type;
                        _name.text = docTypeLabel(t, type);
                        _name.selection = TextSelection.collapsed(
                          offset: _name.text.length,
                        );
                      }),
                      showCheckmark: true,
                      checkmarkColor: HululDesign.clientPrimary,
                      selectedColor: HululDesign.clientRaised,
                      backgroundColor: HululDesign.clientSurface,
                      side: BorderSide(
                        color: _type == type
                            ? HululDesign.clientPrimary
                            : HululDesign.clientLine,
                      ),
                      labelStyle: TextStyle(
                        color: _type == type
                            ? HululDesign.clientPrimaryDeep
                            : HululDesign.clientInk,
                        fontSize: 12,
                        fontWeight: _type == type ? FontWeight.w800 : FontWeight.w600,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 17),
              OutlinedButton.icon(
                key: const Key('wallet-expiry'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: HululDesign.clientPrimary,
                  backgroundColor: HululDesign.clientSurface,
                  side: const BorderSide(color: HululDesign.clientLine),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                onPressed: _saving ? null : _pickExpiry,
                icon: const Icon(Icons.event_outlined),
                label: Text(
                  _expiry == null
                      ? t.paperExpiry
                      : t.deadlineLabel(formatDate(context, _expiry!)),
                ),
              ),
              if (_expiry != null) ...[
                const SizedBox(height: 7),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TextButton.icon(
                    style: TextButton.styleFrom(
                      foregroundColor: HululDesign.clientMuted,
                    ),
                    onPressed: _saving ? null : () => setState(() => _expiry = null),
                    icon: const Icon(Icons.close_rounded, size: 17),
                    label: Text(t.attRemove),
                  ),
                ),
              ],
              const SizedBox(height: 13),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  key: const Key('wallet-name-save'),
                  style: FilledButton.styleFrom(
                    backgroundColor: HululDesign.clientPrimary,
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: HululDesign.clientLine,
                    padding: const EdgeInsets.symmetric(vertical: 15),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  onPressed: _saving || _name.text.trim().isEmpty ? null : _save,
                  icon: _saving
                      ? const SizedBox(
                          width: 17,
                          height: 17,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.check_rounded),
                  label: Text(t.paperSave),
                ),
              ),
              const SizedBox(height: 5),
              TextButton(
                style: TextButton.styleFrom(foregroundColor: HululDesign.clientMuted),
                onPressed: _saving ? null : () => Navigator.pop(context),
                child: Text(t.cancel),
              ),
            ],
          ),
        ),
      ),
    );
   }
}
