import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:material_ui/material_ui.dart';

import '../../../core/share_link.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/vault.dart';
import '../../../l10n/app_localizations.dart';
import '../../documents/data/attachment.dart';
import '../../documents/data/attachments_repository.dart';
import '../data/backup.dart';
import '../data/family.dart';
import '../data/my_card_repository.dart';
import '../data/wallet_repository.dart';
import '../domain/card_fields.dart';

/// "نسخة احتياطية" in أوراقي (owner 2026-11-24): the client saves a locked
/// file himself (Drive, WhatsApp ...) and brings it back on a new phone.
class BackupCard extends ConsumerWidget {
  const BackupCard({super.key});

  Future<void> _save(BuildContext context, WidgetRef ref) async {
    final t = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final pw = await showDialog<String>(
        context: context, builder: (_) => const _PasswordDialog(twice: true));
    if (pw == null) return;
    messenger.showSnackBar(SnackBar(content: Text(t.bkWorking)));
    try {
      final key = ref.read(vaultKeyProvider);
      final store = ref.read(deviceAttachmentStoreProvider);
      final docs = await ref.read(walletProvider.future);
      final family = await ref.read(familyProvider.future);
      final repo = ref.read(myCardRepositoryProvider);
      final cards = <String, Map<CardField, String>>{
        for (final id in ['', ...family.map((m) => m.id)]) id: await repo.read(id),
      };
      final files = <String, Uint8List>{};
      for (final d in docs) {
        for (final a in d.files) {
          var b = await store.read(a.id);
          if (b == null) continue;
          if (a.encrypted && key != null) b = await decryptBytes(b, key);
          files[a.id] = b;
        }
      }
      final bytes = await makeBackup(
          BackupData(docs: docs, family: family, cards: cards, files: files), pw);
      await shareFile('hulul_awraqi_${DateFormat('yyyy-MM-dd').format(DateTime.now())}.hulul', bytes);
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(t.bkFailed)));
    }
  }

  Future<void> _restore(BuildContext context, WidgetRef ref) async {
    final t = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final picked = await FilePicker.pickFiles(type: FileType.any);
    if (picked.isEmpty || !context.mounted) return;
    final bytes = await picked.first.readAsBytes();
    if (!context.mounted) return;
    final pw = await showDialog<String>(
        context: context, builder: (_) => const _PasswordDialog(twice: false));
    if (pw == null) return;
    messenger.showSnackBar(SnackBar(content: Text(t.bkWorking)));
    try {
      final data = await openBackup(bytes, pw);
      final famRepo = ref.read(familyRepositoryProvider);
      for (final m in data.family) {
        await famRepo.save(m);
      }
      final cardRepo = ref.read(myCardRepositoryProvider);
      for (final e in data.cards.entries) {
        if (e.value.isNotEmpty) await cardRepo.write(e.value, e.key);
      }
      // Same paper id = replaced, so a second restore makes no copies.
      for (final d in data.docs) {
        await ref.read(walletProvider.notifier).save(
              id: d.id,
              type: d.type,
              memberId: d.memberId,
              number: d.number,
              expiry: d.expiry,
              note: d.note,
              title: d.title,
              keptFiles: const [],
              newFiles: [
                for (final a in d.files)
                  if (data.files[a.id] case final b?) PickedFile(a.name, b),
              ],
            );
      }
      ref
        ..invalidate(familyProvider)
        ..invalidate(cardOfProvider);
      messenger.showSnackBar(SnackBar(content: Text(t.bkRestored(data.docs.length))));
    } on WrongBackupPassword {
      messenger.showSnackBar(SnackBar(content: Text(t.bkWrongPassword)));
    } on NotABackup {
      messenger.showSnackBar(SnackBar(content: Text(t.bkNotBackup)));
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(t.bkFailed)));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: AppCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: AppColors.softBlue,
                  borderRadius: BorderRadius.circular(AppRadius.tile),
                  border: Border.all(color: AppColors.line),
                ),
                child: const Icon(Icons.shield_outlined, color: AppColors.primary, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  t.bkTitle,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: AppText.m,
                    color: AppColors.ink,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(11),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(AppRadius.button),
            ),
            child: Text(
              t.bkNote,
              style: const TextStyle(
                fontSize: AppText.s,
                color: AppColors.muted,
                height: 1.5,
              ),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              key: const Key('backup-save'),
              onPressed: () => _save(context, ref),
              icon: const Icon(Icons.save_alt, size: 20),
              label: Text(t.bkSave),
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              key: const Key('backup-restore'),
              onPressed: () => _restore(context, ref),
              icon: const Icon(Icons.restore, size: 20),
              label: Text(t.bkRestore),
            ),
          ),
        ]),
      ),
    );
  }
}

class _PasswordDialog extends StatefulWidget {
  const _PasswordDialog({required this.twice});

  /// Saving asks twice (a typo would lock the file for ever).
  final bool twice;

  @override
  State<_PasswordDialog> createState() => _PasswordDialogState();
}

class _PasswordDialogState extends State<_PasswordDialog> {
  final _a = TextEditingController();
  final _b = TextEditingController();
  final _form = GlobalKey<FormState>();

  @override
  void dispose() {
    _a.dispose();
    _b.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(widget.twice ? t.bkSave : t.bkRestore),
      content: Form(
        key: _form,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          if (widget.twice) ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.errorSoft,
                borderRadius: BorderRadius.circular(AppRadius.button),
              ),
              child: Text(
                t.bkPwWarn,
                style: const TextStyle(
                  height: 1.5,
                  color: AppColors.error,
                  fontSize: AppText.s,
                ),
              ),
            ),
            const SizedBox(height: 10),
          ],
          TextFormField(
            key: const Key('bk-pw'),
            controller: _a,
            obscureText: true,
            textDirection: TextDirection.ltr,
            decoration: InputDecoration(labelText: t.bkPw),
            validator: (v) => widget.twice && (v ?? '').length < 8 ? t.accountPasswordShort : null,
          ),
          if (widget.twice) ...[
            const SizedBox(height: 10),
            TextFormField(
              key: const Key('bk-pw2'),
              controller: _b,
              obscureText: true,
              textDirection: TextDirection.ltr,
              decoration: InputDecoration(labelText: t.accountPasswordAgain),
              validator: (v) => v != _a.text ? t.accountPasswordMismatch : null,
            ),
          ],
        ]),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(t.cancel)),
        FilledButton(
          key: const Key('bk-ok'),
          onPressed: () {
            if (_form.currentState!.validate() && _a.text.isNotEmpty) {
              Navigator.pop(context, _a.text);
            }
          },
          child: Text(t.save),
        ),
      ],
    );
  }
}
