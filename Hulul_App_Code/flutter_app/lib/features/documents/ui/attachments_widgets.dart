import '../../../core/share_link.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show kIsWeb, defaultTargetPlatform, TargetPlatform;
import 'package:flutter/services.dart' show MethodChannel;

import 'package:material_ui/material_ui.dart';
import 'package:printing/printing.dart' show PdfPreview;

import '../../../core/vault.dart';
import '../../consents/consent_gate.dart';
import '../../../core/format.dart';
import '../../../core/design/hulul_design.dart';
import '../../../l10n/app_localizations.dart';
import '../data/attachment.dart';
import '../data/attachments_repository.dart';
import '../domain/attachment_rules.dart';
import 'scan_screen.dart';

String attachmentSize(AppLocalizations t, int bytes) => bytes < 1024 * 1024
    ? t.sizeKb(westernDigits('${(bytes / 1024).ceil()}'))
    : t.sizeMb(westernDigits((bytes / (1024 * 1024)).toStringAsFixed(1)));

String attachmentProblemText(AppLocalizations t, AttachmentProblem p) => switch (p) {
      AttachmentProblem.tooMany => t.attTooMany(maxAttachments),
      AttachmentProblem.tooBig => t.attTooBig,
      AttachmentProblem.wrongType => t.attWrongType,
    };

/// Opens the phone's gallery / files and returns the picked files that pass
/// the rules; tells the client about the others.
Future<List<PickedFile>> pickAttachments(BuildContext context,
    {required int alreadyPicked, bool single = false}) async {
  if (!await ensureSensitiveConsent(context) || !context.mounted) return const [];
  final t = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.of(context);
  // Round 14: on Android a chooser like WhatsApp (Gallery, Files, Drive,
  // Acrobat ...); elsewhere, or if it fails, the plugin picker as before.
  final picked = await _androidPick(t.attAdd, multiple: !single) ??
      [
        for (final f in await whilePicking(() => FilePicker.pickFiles(
              type: FileType.custom,
              allowedExtensions: allowedExtensions,
              compressionQuality: 70,
            )))
          PickedFile(f.name, await f.readAsBytes())
      ];
  final out = <PickedFile>[];
  AttachmentProblem? problem;
  for (final p in single ? picked.take(1) : picked) {
    final err = checkAttachment(p, alreadyPicked: alreadyPicked + out.length);
    err == null ? out.add(p) : problem ??= err;
  }
  if (problem != null) {
    messenger.showSnackBar(SnackBar(content: Text(attachmentProblemText(t, problem))));
  }
  return out;
}

const _pickChannel = MethodChannel('hulul/pick');

/// Android only: the system chooser (MainActivity.kt "hulul/pick"). Null =
/// not Android or it failed, then the plugin picker is used.
Future<List<PickedFile>?> _androidPick(String title, {required bool multiple}) async {
  if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return null;
  try {
    final raw = await _pickChannel.invokeListMethod<Map<Object?, Object?>>(
        'pick', {'multiple': multiple, 'title': title});
    return [
      for (final m in raw ?? const <Map<Object?, Object?>>[])
        PickedFile(m['name'] as String, m['bytes'] as Uint8List)
    ];
  } catch (_) {
    return null;
  }
}

/// Form part: "add photo or PDF" button + the picked files with a remove x.
class AttachmentsPicker extends StatelessWidget {
  const AttachmentsPicker({
    super.key,
    required this.files,
    required this.onChanged,
    this.single = false,
    this.buttonLabel,
    this.error = false,
  });

  final List<PickedFile> files;
  final ValueChanged<List<PickedFile>> onChanged;
  final bool single;
  final String? buttonLabel;
  final bool error;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final full = files.length >= (single ? 1 : maxAttachments);
    final errorColor = const Color(0xFFB64F50);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (files.isEmpty)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
            decoration: BoxDecoration(
              color: error ? const Color(0xFFF9ECEB) : HululDesign.clientRaised,
              borderRadius: BorderRadius.circular(15),
              border: Border.all(
                color: error ? const Color(0xFFE4B9B7) : HululDesign.clientLine,
              ),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.cloud_upload_outlined,
                  size: 25,
                  color: error ? errorColor : HululDesign.clientPrimary,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    t.attHint(maxAttachments),
                    style: TextStyle(
                      color: error ? errorColor : HululDesign.clientMuted,
                      fontSize: 12,
                      height: 1.45,
                    ),
                  ),
                ),
              ],
            ),
          ),
        for (var i = 0; i < files.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 9),
            child: InkWell(
              borderRadius: BorderRadius.circular(15),
              onTap: () => showFileBytes(context, files[i].name, files[i].bytes),
              child: _FileRow(
                name: files[i].name,
                size: attachmentSize(t, files[i].bytes.length),
                trailing: IconButton(
                  tooltip: t.attRemove,
                  icon: const Icon(Icons.close_rounded, color: HululDesign.clientMuted),
                  onPressed: () => onChanged([...files]..removeAt(i)),
                ),
              ),
            ),
          ),
        if (!full) ...[
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  key: const Key('att-scan'),
                  style: FilledButton.styleFrom(
                    backgroundColor: HululDesign.clientPrimary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 13),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
                  ),
                  icon: const Icon(Icons.document_scanner_outlined, size: 19),
                  label: Text(t.scanBtn, maxLines: 1, overflow: TextOverflow.ellipsis),
                  onPressed: () async {
                    final pdf = await openScanner(context);
                    if (pdf != null) onChanged([...files, pdf]);
                  },
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: OutlinedButton.icon(
                  key: const Key('att-add'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: HululDesign.clientPrimary,
                    backgroundColor: surface,
                    side: BorderSide(
                      color: error ? errorColor : HululDesign.clientLine,
                      width: error ? 1.5 : 1,
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 13),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
                  ),
                  icon: const Icon(Icons.attach_file_rounded, size: 19),
                  label: Text(
                    buttonLabel ?? t.attAdd,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  onPressed: () async {
                    final picked = await pickAttachments(
                      context,
                      alreadyPicked: files.length,
                      single: single,
                    );
                    if (picked.isNotEmpty) onChanged([...files, ...picked]);
                  },
                ),
              ),
            ],
          ),
        ],
        if (files.isNotEmpty || full) ...[
          const SizedBox(height: 9),
          Text(
            t.attHint(maxAttachments),
            style: TextStyle(
              fontSize: 11,
              height: 1.4,
              color: error ? errorColor : HululDesign.clientMuted,
            ),
          ),
        ],
      ],
    );
  }
}

/// Saved files of a request; a photo opens big on tap.
class AttachmentsList extends ConsumerWidget {
  const AttachmentsList({
    super.key,
    required this.files,
    this.office = false,
  });

  final List<Attachment> files;
  final bool office;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    if (files.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final file in files)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: InkWell(
              borderRadius: BorderRadius.circular(15),
              onTap: () => _show(context, ref, file),
              child: _FileRow(
                name: file.name,
                size: attachmentSize(t, file.sizeBytes),
                pdf: file.isPdf,
                office: office,
                trailing: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Icon(
                    file.isPdf ? Icons.open_in_new_rounded : Icons.zoom_in_rounded,
                    color: office ? HululDesign.officeMuted : HululDesign.clientMuted,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
  Future<void> _show(BuildContext context, WidgetRef ref, Attachment a) async {
    var bytes = await ref.read(attachmentStoreProvider).read(a.id);
    if (bytes != null && a.encrypted) {
      final key = ref.read(vaultKeyProvider);
      bytes = key == null ? null : await decryptBytes(bytes, key);
    }
    if (bytes == null || !context.mounted) return;
    await showFileBytes(context, a.name, bytes, office: office);
  }
}

/// Opens a photo big, or a PDF on its own page (pages + share button).
/// Owner 2026-11-23: a scanned PDF could not be opened after sending.
Future<void> showFileBytes(
  BuildContext context,
  String name,
  Uint8List bytes, {
  bool office = false,
}) async {
  final canvas = office ? HululDesign.officeCanvas : HululDesign.clientCanvas;
  final surface = office ? HululDesign.officeSurface : HululDesign.clientSurface;
  final ink = office ? HululDesign.officeInk : HululDesign.clientInk;
  final muted = office ? HululDesign.officeMuted : HululDesign.clientMuted;
  final primary = office ? HululDesign.officePrimary : HululDesign.clientPrimary;
  final line = office ? HululDesign.officeLine : HululDesign.clientLine;
  if (name.toLowerCase().endsWith('.pdf')) {
    await Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => Scaffold(
        backgroundColor: canvas,
        appBar: AppBar(
          title: Text(name, textDirection: TextDirection.ltr),
          backgroundColor: canvas,
          foregroundColor: ink,
          elevation: 0,
          scrolledUnderElevation: 0,
        ),
        body: PdfPreview(
          build: (_) async => bytes,
          pdfFileName: name,
          allowPrinting: false,
          allowSharing: true,
          canChangePageFormat: false,
          canChangeOrientation: false,
          canDebug: false,
        ),
      ),
    ));
    return;
  }
  await showDialog<void>(
    context: context,
    builder: (dialogContext) => Dialog(
      backgroundColor: surface,
      insetPadding: const EdgeInsets.all(14),
      clipBehavior: Clip.antiAlias,
      child: SizedBox(
        width: MediaQuery.sizeOf(dialogContext).width,
        height: MediaQuery.sizeOf(dialogContext).height * .82,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(14, 8, 6, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textDirection: TextDirection.ltr,
                      style: const TextStyle(
                        color: ink,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  IconButton(
                    key: const Key('photo-share'),
                    tooltip: AppLocalizations.of(dialogContext).share,
                    onPressed: () => shareFile(name, bytes),
                    icon: const Icon(
                      Icons.share_outlined,
                      color: primary,
                    ),
                  ),
                  IconButton(
                    tooltip: MaterialLocalizations.of(dialogContext).closeButtonTooltip,
                    onPressed: () => Navigator.of(dialogContext).pop(),
                    icon: const Icon(
                      Icons.close_rounded,
                      color: muted,
                    ),
                  ),
                ],
              ),
            ),
            Divider(height: 1, color: line),
            Expanded(
              child: InteractiveViewer(
                child: Center(
                  child: Image.memory(bytes, fit: BoxFit.contain),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _FileRow extends StatelessWidget {
  const _FileRow({
    required this.name,
    required this.size,
    this.trailing,
    bool? pdf,
    this.office = false,
  }) : pdf = pdf ?? false;

  final String name;
  final String size;
  final Widget? trailing;
  final bool pdf;
  final bool office;

  @override
  Widget build(BuildContext context) {
    final isPdf = pdf || name.toLowerCase().endsWith('.pdf');
    final fileColor = isPdf
        ? const Color(0xFFB64F50)
        : office
            ? HululDesign.officePrimary
            : HululDesign.clientPrimary;
    final surface = office ? HululDesign.officeSurface : HululDesign.clientSurface;
    final line = office ? HululDesign.officeLine : HululDesign.clientLine;
    final ink = office ? HululDesign.officeInk : HululDesign.clientInk;
    final muted = office ? HululDesign.officeMuted : HululDesign.clientMuted;
    return Container(
      padding: const EdgeInsetsDirectional.only(start: 12),
      decoration: BoxDecoration(
        color: HululDesign.clientSurface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: line),
      ),
      child: Row(
        children: [
          Container(
            width: 37,
            height: 37,
            decoration: BoxDecoration(
              color: fileColor.withValues(alpha: .10),
              borderRadius: BorderRadius.circular(11),
            ),
            alignment: Alignment.center,
            child: Icon(
              isPdf ? Icons.picture_as_pdf_outlined : Icons.image_outlined,
              color: fileColor,
              size: 19,
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 11),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textDirection: TextDirection.ltr,
                    style: const TextStyle(
                      color: ink,
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    size,
                    style: const TextStyle(
                      fontSize: 11,
                      color: muted,
                    ),
                  ),
                ],
              ),
            ),
          ),
          ?trailing,
          if (trailing == null) const SizedBox(width: 12),
        ],
      ),
    );
  }
}
