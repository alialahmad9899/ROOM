import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:material_ui/material_ui.dart';

import '../../../core/server_config.dart';
import '../../../core/design/hulul_design.dart';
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
    backgroundColor: HululDesign.clientCanvas,
    elevation: 0,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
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
    final anyPhotos = widget.docs.any((document) => document.files.isNotEmpty);

    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(20, 2, 8, 12),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    t.shareTitle,
                    style: const TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                      color: HululDesign.clientInk,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: t.close,
                  icon: const Icon(
                    Icons.close_rounded,
                    size: 24,
                    color: HululDesign.clientMuted,
                  ),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: HululPanel(
              color: HululDesign.clientRaised,
              borderColor: HululDesign.clientLine,
              padding: const EdgeInsets.all(13),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.shield_outlined,
                    color: HululDesign.clientPrimary,
                    size: 20,
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Text(
                      t.shareNote,
                      style: const TextStyle(
                        color: HululDesign.clientInk,
                        height: 1.5,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 9),
          ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(context).height * .52,
            ),
            child: ListView(
              shrinkWrap: true,
              padding: const EdgeInsetsDirectional.fromSTEB(20, 4, 20, 12),
              children: [
                if (widget.docs.isNotEmpty)
                  HululSectionHeading(
                    title: t.walletTitle,
                    color: HululDesign.clientInk,
                    mutedColor: HululDesign.clientMuted,
                  ),
                for (final document in widget.docs)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 7),
                    child: Container(
                      decoration: BoxDecoration(
                        color: HululDesign.clientSurface,
                        borderRadius: BorderRadius.circular(13),
                        border: Border.all(color: HululDesign.clientLine),
                      ),
                      child: CheckboxListTile(
                        key: ValueKey('share-${document.id}'),
                        contentPadding: const EdgeInsetsDirectional.fromSTEB(12, 2, 10, 2),
                        controlAffinity: ListTileControlAffinity.leading,
                        activeColor: HululDesign.clientPrimary,
                        value: _docs.contains(document.id),
                        secondary: Icon(
                          docTypeIcon(document.type),
                          color: HululDesign.clientPrimary,
                        ),
                        title: Text(
                          docLabel(t, document),
                          style: const TextStyle(
                            color: HululDesign.clientInk,
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                          ),
                        ),
                        subtitle: document.number.isEmpty
                            ? null
                            : Text(
                                document.number,
                                textDirection: TextDirection.ltr,
                                style: const TextStyle(
                                  color: HululDesign.clientMuted,
                                  fontSize: 12,
                                ),
                              ),
                        onChanged: (value) => setState(() {
                          if (value == true) {
                            _docs.add(document.id);
                          } else {
                            _docs.remove(document.id);
                          }
                        }),
                      ),
                    ),
                  ),
                if (widget.hasNumbers)
                  Container(
                    margin: const EdgeInsets.only(bottom: 7),
                    decoration: BoxDecoration(
                      color: HululDesign.clientSurface,
                      borderRadius: BorderRadius.circular(13),
                      border: Border.all(color: HululDesign.clientLine),
                    ),
                    child: CheckboxListTile(
                      key: const Key('share-numbers'),
                      contentPadding: const EdgeInsetsDirectional.fromSTEB(12, 2, 10, 2),
                      controlAffinity: ListTileControlAffinity.leading,
                      activeColor: HululDesign.clientPrimary,
                      value: _numbers,
                      secondary: const Icon(
                        Icons.pin_outlined,
                        color: HululDesign.clientPrimary,
                      ),
                      title: Text(
                        t.shareNumbers,
                        style: const TextStyle(
                          color: HululDesign.clientInk,
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                        ),
                      ),
                      onChanged: (value) => setState(() => _numbers = value ?? false),
                    ),
                  ),
                if (anyPhotos)
                  Container(
                    decoration: BoxDecoration(
                      color: HululDesign.clientSurface,
                      borderRadius: BorderRadius.circular(13),
                      border: Border.all(color: HululDesign.clientLine),
                    ),
                    child: SwitchListTile(
                      key: const Key('share-photos'),
                      contentPadding: const EdgeInsetsDirectional.fromSTEB(12, 2, 10, 2),
                      activeTrackColor: HululDesign.clientPrimary,
                      value: _photos,
                      secondary: const Icon(
                        Icons.photo_library_outlined,
                        color: HululDesign.clientPrimary,
                      ),
                      title: Text(
                        t.sharePhotos,
                        style: const TextStyle(
                          color: HululDesign.clientInk,
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                        ),
                      ),
                      onChanged: (value) => setState(() => _photos = value),
                    ),
                  ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsetsDirectional.fromSTEB(20, 12, 20, 16),
            decoration: BoxDecoration(
              color: HululDesign.clientSurface,
              border: Border(top: BorderSide(color: HululDesign.clientLine)),
            ),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                key: const Key('share-send'),
                style: FilledButton.styleFrom(
                  backgroundColor: HululDesign.clientPrimary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                onPressed: empty
                    ? null
                    : () => Navigator.pop(context, _Pick(_docs, _numbers, _photos)),
                icon: const Icon(Icons.send_rounded),
                label: Text(empty ? t.shareNothing : t.shareSend),
              ),
            ),
          ),
        ],
      ),
    );
  }}
