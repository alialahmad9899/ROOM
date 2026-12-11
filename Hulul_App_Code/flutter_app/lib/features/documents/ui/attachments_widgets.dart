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
import '../../../core/theme/app_theme.dart';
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
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      for (var i = 0; i < files.length; i++)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: InkWell(
            borderRadius: BorderRadius.circular(AppRadius.button),
            onTap: () => showFileBytes(context, files[i].name, files[i].bytes),
            child: _FileRow(
            name: files[i].name,
            size: attachmentSize(t, files[i].bytes.length),
            trailing: IconButton(
              tooltip: t.attRemove,
              icon: const Icon(Icons.close, color: AppColors.muted),
              onPressed: () => onChanged([...files]..removeAt(i)),
            ),
          ),
          ),
        ),
      if (!full) ...[
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            FilledButton.icon(
              key: const Key('att-scan'),
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              ),
              icon: const Icon(Icons.document_scanner_outlined, size: 19),
              label: Text(t.scanBtn, maxLines: 1, overflow: TextOverflow.ellipsis),
              onPressed: () async {
                final pdf = await openScanner(context);
                if (pdf != null) onChanged([...files, pdf]);
              },
            ),
            OutlinedButton.icon(
              key: const Key('att-add'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.primary,
                side: BorderSide(
                  color: error ? AppColors.error : AppColors.line,
                  width: error ? 1.4 : 1,
                ),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              ),
              icon: const Icon(Icons.attach_file, size: 19),
              label: Text(buttonLabel ?? t.attAdd, maxLines: 1, overflow: TextOverflow.ellipsis),
              onPressed: () async {
                final picked = await pickAttachments(
                  context,
                  alreadyPicked: files.length,
                  single: single,
                );
                if (picked.isNotEmpty) onChanged([...files, ...picked]);
              },
            ),
          ],
        ),
      ],
      const SizedBox(height: 8),
      Text(
        t.attHint(maxAttachments),
        style: TextStyle(
          fontSize: AppText.xs,
          height: 1.35,
          color: error ? AppColors.error : AppColors.muted,
        ),
      ),
    ]);
  }
}

/// Saved files of a request; a photo opens big on tap.
class AttachmentsList extends ConsumerWidget {
  const AttachmentsList({super.key, required this.files});

  final List<Attachment> files;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      for (final a in files)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: InkWell(
            borderRadius: BorderRadius.circular(AppRadius.button),
            onTap: () => _show(context, ref, a),
            child: _FileRow(
              name: a.name,
              size: attachmentSize(t, a.sizeBytes),
              pdf: a.isPdf,
              trailing: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Icon(a.isPdf ? Icons.open_in_new : Icons.zoom_in,
                      color: AppColors.muted)),
            ),
          ),
        ),
    ]);
  }

  Future<void> _show(BuildContext context, WidgetRef ref, Attachment a) async {
    var bytes = await ref.read(attachmentStoreProvider).read(a.id);
    if (bytes != null && a.encrypted) {
      final key = ref.read(vaultKeyProvider);
      bytes = key == null ? null : await decryptBytes(bytes, key);
    }
    if (bytes == null || !context.mounted) return;
    await showFileBytes(context, a.name, bytes);
  }
}

/// Opens a photo big, or a PDF on its own page (pages + share button).
/// Owner 2026-11-23: a scanned PDF could not be opened after sending.
Future<void> showFileBytes(BuildContext context, String name, Uint8List bytes) async {
  if (name.toLowerCase().endsWith('.pdf')) {
    await Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => Scaffold(
        appBar: AppBar(title: Text(name, textDirection: TextDirection.ltr)),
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
    builder: (c) => Dialog(
      clipBehavior: Clip.antiAlias,
      child: Stack(children: [
        InteractiveViewer(child: Image.memory(bytes, fit: BoxFit.contain)),
        PositionedDirectional(
          top: 6,
          end: 6,
          child: IconButton.filled(
            key: const Key('photo-share'),
            style: IconButton.styleFrom(backgroundColor: const Color(0xCC0F2747)),
            onPressed: () => shareFile(name, bytes),
            icon: const Icon(Icons.share, color: Colors.white),
          ),
        ),
      ]),
    ),
  );
}

class _FileRow extends StatelessWidget {
  const _FileRow({required this.name, required this.size, this.trailing, bool? pdf})
      : pdf = pdf ?? false;

  final String name;
  final String size;
  final Widget? trailing;
  final bool pdf;

  @override
  Widget build(BuildContext context) {
    final isPdf = pdf || name.toLowerCase().endsWith('.pdf');
    return Container(
      padding: const EdgeInsetsDirectional.only(start: 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.tile),
        border: Border.all(color: AppColors.line),
      ),
      child: Row(children: [
        Icon(isPdf ? Icons.picture_as_pdf_outlined : Icons.image_outlined,
            color: isPdf ? AppColors.error : AppColors.primary),
        const SizedBox(width: 10),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textDirection: TextDirection.ltr,
                  style: const TextStyle(fontWeight: FontWeight.w600)),
              Text(size, style: const TextStyle(fontSize: AppText.xs, color: AppColors.muted)),
            ]),
          ),
        ),
        ?trailing,
        if (trailing == null) const SizedBox(width: 12),
      ]),
    );
  }
}
