import 'package:cunning_document_scanner/cunning_document_scanner.dart';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart' hide PickedFile;
import 'package:material_ui/material_ui.dart';

import '../../consents/consent_gate.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/vault.dart' show whilePicking;
import '../../../l10n/app_localizations.dart';
import '../data/attachment.dart';
import '../domain/attachment_rules.dart';
import '../domain/scan_processing.dart';

Uint8List _process((Uint8List, bool) a) => processPage(a.$1, crop: a.$2);

/// Phone's own document scanner (ML Kit / VisionKit) only in the app.
bool get _nativeScanner =>
    !kIsWeb &&
    (defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS);

/// Opens the scanner; returns one PDF with all pages, or null.
Future<PickedFile?> openScanner(BuildContext context) async {
  if (!await ensureSensitiveConsent(context) || !context.mounted) return null;
  return Navigator.of(context)
      .push<PickedFile>(MaterialPageRoute(builder: (_) => const ScanScreen()));
}

class ScanScreen extends StatefulWidget {
  const ScanScreen({super.key});

  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen> {
  final _pages = <Uint8List>[];
  bool _busy = false;

  int get _left => maxScanPages - _pages.length;

  void _say(String s) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s)));

  Future<void> _addPhotos(List<Uint8List> photos, {required bool crop}) async {
    final t = AppLocalizations.of(context);
    if (photos.isEmpty) return;
    if (photos.length > _left) _say(t.scanMax(maxScanPages));
    setState(() => _busy = true);
    for (final p in photos.take(_left)) {
      try {
        final page = await compute(_process, (p, crop));
        if (mounted) setState(() => _pages.add(page));
      } catch (_) {
        if (mounted) _say(t.scanFail);
      }
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _camera() async {
    if (_nativeScanner) {
      try {
        final r = await whilePicking(() => CunningDocumentScanner.scanDocuments(noOfPages: _left));
        if (r == null) return;
        final photos = [for (final path in r.images) await XFile(path).readAsBytes()];
        await _addPhotos(photos, crop: false);
        return;
      } catch (_) {
        // Scanner missing or no permission: fall back to the plain camera.
      }
    }
    final f = await whilePicking(() => ImagePicker().pickImage(source: ImageSource.camera));
    if (f != null) await _addPhotos([await f.readAsBytes()], crop: true);
  }

  Future<void> _gallery() async {
    final fs = await whilePicking(() => ImagePicker().pickMultiImage(limit: _left > 1 ? _left : null));
    await _addPhotos([for (final f in fs) await f.readAsBytes()], crop: true);
  }

  Future<void> _done() async {
    final t = AppLocalizations.of(context);
    setState(() => _busy = true);
    final pdf = await pagesToPdf(_pages);
    if (!mounted) return;
    setState(() => _busy = false);
    if (pdf.length > maxAttachmentBytes) {
      _say(t.attTooBig);
      return;
    }
    final n = DateTime.now();
    String two(int v) => v.toString().padLeft(2, '0');
    final name = 'scan-${n.year}${two(n.month)}${two(n.day)}-${two(n.hour)}${two(n.minute)}.pdf';
    Navigator.of(context).pop(PickedFile(name, pdf));
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(t.scanTitle)),
      body: Stack(children: [
        ListView(padding: const EdgeInsets.all(AppSpace.m), children: [
          AppCard(
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Icon(Icons.document_scanner_outlined, color: AppColors.primary),
              const SizedBox(width: 10),
              Expanded(child: Text(t.scanTip, style: const TextStyle(height: 1.5))),
            ]),
          ),
          const SizedBox(height: AppSpace.m),
          if (_pages.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Text(t.scanEmpty,
                  textAlign: TextAlign.center, style: const TextStyle(color: AppColors.muted)),
            )
          else
            Wrap(spacing: 10, runSpacing: 10, children: [
              for (var i = 0; i < _pages.length; i++)
                _PageThumb(
                  bytes: _pages[i],
                  label: t.scanPage(i + 1),
                  onRemove: () => setState(() => _pages.removeAt(i)),
                ),
            ]),
          const SizedBox(height: AppSpace.m),
          if (_left > 0) ...[
            FilledButton.icon(
              key: const Key('scan-camera'),
              style: FilledButton.styleFrom(),
              onPressed: _busy ? null : _camera,
              icon: const Icon(Icons.photo_camera_outlined),
              label: Text(t.scanCamera),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: _busy ? null : _gallery,
              icon: const Icon(Icons.photo_library_outlined),
              label: Text(t.scanGallery),
            ),
          ],
          const SizedBox(height: AppSpace.l),
          FilledButton.icon(
            key: const Key('scan-done'),
            onPressed: _busy || _pages.isEmpty ? null : _done,
            icon: const Icon(Icons.picture_as_pdf_outlined),
            label: Text(t.scanDone),
          ),
        ]),
        if (_busy)
          Positioned.fill(
            child: ColoredBox(
              color: const Color(0x66FFFFFF),
              child: Center(
                child: AppCard(
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    const CircularProgressIndicator(),
                    const SizedBox(height: 12),
                    Text(t.scanWorking),
                  ]),
                ),
              ),
            ),
          ),
      ]),
    );
  }
}

class _PageThumb extends StatelessWidget {
  const _PageThumb({required this.bytes, required this.label, required this.onRemove});

  final Uint8List bytes;
  final String label;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: 96,
        child: Column(children: [
          Stack(children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.button),
              child: Image.memory(bytes, width: 96, height: 128, fit: BoxFit.cover),
            ),
            PositionedDirectional(
              top: 2,
              end: 2,
              child: Material(
                color: Colors.white,
                shape: const CircleBorder(),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: onRemove,
                  child: const Padding(
                    padding: EdgeInsets.all(4),
                    child: Icon(Icons.close, size: 18, color: AppColors.error),
                  ),
                ),
              ),
            ),
          ]),
          const SizedBox(height: 4),
          Text(label, style: const TextStyle(fontSize: AppText.xs, color: AppColors.muted)),
        ]),
      );
}
