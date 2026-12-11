import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:material_ui/material_ui.dart';

import '../../../core/server_config.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/vault.dart';
import '../../../l10n/app_localizations.dart';
import '../../auth/auth_repository.dart';
import '../../chat/ui/send_to_office.dart';
import '../../documents/data/attachment.dart';
import '../../documents/data/attachments_repository.dart';
import '../../profile/data/profile.dart';
import '../../profile/data/profile_repository.dart';
import '../data/family.dart';
import '../data/my_card_repository.dart';
import '../data/wallet_doc.dart';
import 'my_card_screen.dart';
import 'wallet_labels.dart';

/// One paper as a line for the office, only in the client's language
/// (owner 2026-12-06: no German under Arabic).
String docShareLine(AppLocalizations t, WalletDoc d) {
  return [
    '• ${docLabel(t, d)}',
    if (d.number.isNotEmpty) '${t.authNr} ${d.number}',
    if (d.expiry != null) '${t.authUntil} ${DateFormat('dd.MM.yyyy').format(d.expiry!)}',
  ].join(' – ');
}

/// Photos/PDFs of [docs], decrypted, ready to send. Wallet photos live on
/// the phone (encrypted), never in the server store (bug until 2026-12-06:
/// signed in, the photos were silently left out). Locked wallet = none.
Future<List<PickedFile>> walletFiles(WidgetRef ref, List<WalletDoc> docs) async {
  final key = ref.read(vaultKeyProvider);
  if (key == null) return [];
  final store = ref.read(deviceAttachmentStoreProvider);
  final files = <PickedFile>[];
  for (final d in docs) {
    for (final a in d.files) {
      var b = await store.read(a.id);
      if (b == null) continue;
      if (a.encrypted) b = await decryptBytes(b, key);
      files.add(PickedFile(a.name, b));
    }
  }
  return files;
}

/// "ابعت للمكتب" (owner 2026-11-24): the person picks papers and numbers of
/// one person; they go as ONE chat message (text + photos) to the Hulul
/// office only. Nothing leaves the phone without this tap.
Future<void> shareWithOffice(BuildContext context, WidgetRef ref,
    {required String personId, required String personName, required List<WalletDoc> docs}) async {
  final t = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.of(context);
  if (serverConfigured && !ref.read(serverSignedInProvider)) {
    messenger.showSnackBar(SnackBar(content: Text(t.shareNeedsAccount)));
    return;
  }
  final card = await ref.read(cardOfProvider(personId).future);
  final family = ref.read(familyProvider).value ?? const <FamilyMember>[];
  final member = family.where((m) => m.id == personId).firstOrNull;
  final Profile profile = member == null
      ? (ref.read(profileProvider).value ?? const Profile())
      : memberProfile(member, card);
  if (!context.mounted) return;
  final numbers = cardShareText(t, profile, card);
  final picked = await showModalBottomSheet<_Pick>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    useSafeArea: true,
    builder: (_) => _ShareSheet(docs: docs, hasNumbers: numbers.isNotEmpty),
  );
  if (picked == null) return;
  try {
    final chosen = [for (final d in docs) if (picked.docs.contains(d.id)) d];
    final files = picked.photos ? await walletFiles(ref, chosen) : <PickedFile>[];
    final text = [
      t.shareHead(personName),
      if (chosen.isNotEmpty) [for (final d in chosen) docShareLine(t, d)].join('\n'),
      if (picked.numbers) numbers,
    ].join('\n\n');
    // Round 14: chat for subscribers, else into a request or booking.
    if (!context.mounted) return;
    final sent = await sendToOffice(context, ref, text: text, files: files, newTitle: t.sendPapersTitle);
    if (sent) messenger.showSnackBar(SnackBar(content: Text(t.shareSent)));
  } catch (_) {
    messenger.showSnackBar(SnackBar(content: Text(t.shareFailed)));
  }
}

class _Pick {
  const _Pick(this.docs, this.numbers, this.photos);
  final Set<String> docs;
  final bool numbers;
  final bool photos;
}

class _ShareSheet extends StatefulWidget {
  const _ShareSheet({required this.docs, required this.hasNumbers});

  final List<WalletDoc> docs;
  final bool hasNumbers;

  @override
  State<_ShareSheet> createState() => _ShareSheetState();
}

class _ShareSheetState extends State<_ShareSheet> {
  late final Set<String> _docs = {for (final d in widget.docs) d.id};
  late bool _numbers = widget.hasNumbers;
  bool _photos = true;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final empty = _docs.isEmpty && !_numbers;
    return Column(mainAxisSize: MainAxisSize.min, children: [
      Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(20, 0, 8, 0),
        child: Row(children: [
          Expanded(
            child: Text(t.shareTitle,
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
                  t.shareNote,
                  style: const TextStyle(color: AppColors.ink, height: 1.5, fontSize: AppText.s),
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
              key: ValueKey('share-${d.id}'),
              value: _docs.contains(d.id),
              secondary: Icon(docTypeIcon(d.type), color: AppColors.primary),
              title: Text(docLabel(t, d)),
              subtitle: d.number.isEmpty ? null : Text(d.number, textDirection: TextDirection.ltr),
              onChanged: (v) => setState(() => v! ? _docs.add(d.id) : _docs.remove(d.id)),
            ),
          if (widget.hasNumbers)
            CheckboxListTile(
              key: const Key('share-numbers'),
              value: _numbers,
              secondary: const Icon(Icons.pin_outlined, color: AppColors.primary),
              title: Text(t.shareNumbers),
              onChanged: (v) => setState(() => _numbers = v!),
            ),
          if (widget.docs.any((d) => d.files.isNotEmpty))
            SwitchListTile(
              key: const Key('share-photos'),
              value: _photos,
              secondary: const Icon(Icons.photo_library_outlined, color: AppColors.primary),
              title: Text(t.sharePhotos),
              onChanged: (v) => setState(() => _photos = v),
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
            key: const Key('share-send'),
            onPressed: empty ? null : () => Navigator.pop(context, _Pick(_docs, _numbers, _photos)),
            icon: const Icon(Icons.send),
            label: Text(empty ? t.shareNothing : t.shareSend),
          ),
        ),
      ),
    ]);
  }
}
