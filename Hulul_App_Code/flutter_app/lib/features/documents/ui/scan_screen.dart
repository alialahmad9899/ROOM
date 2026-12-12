import 'package:cunning_document_scanner/cunning_document_scanner.dart';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart' hide PickedFile;
import 'package:material_ui/material_ui.dart';

import '../../consents/consent_gate.dart';
import '../../../core/design/hulul_design.dart';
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
      backgroundColor: HululDesign.clientCanvas,
      appBar: AppBar(
        title: Text(t.scanTitle),
        backgroundColor: HululDesign.clientCanvas,
        foregroundColor: HululDesign.clientInk,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      body: Stack(
        children: [
          ListView(
            padding: const EdgeInsetsDirectional.fromSTEB(20, 8, 20, 30),
            children: [
              HululPanel(
                color: HululDesign.clientRaised,
                borderColor: HululDesign.clientLine,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: HululDesign.clientSurface,
                        borderRadius: BorderRadius.circular(13),
                      ),
                      alignment: Alignment.center,
                      child: const Icon(
                        Icons.document_scanner_outlined,
                        color: HululDesign.clientPrimary,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        t.scanTip,
                        style: const TextStyle(
                          color: HululDesign.clientInk,
                          height: 1.55,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 19),
              Row(
                children: [
                  Expanded(
                    child: HululSectionHeading(
                      title: t.scanTitle,
                      color: HululDesign.clientInk,
                      mutedColor: HululDesign.clientMuted,
                    ),
                  ),
                  HululStatusTag(
                    label: '${_pages.length} / $maxScanPages',
                    foreground: HululDesign.clientPrimaryDeep,
                    background: HululDesign.clientRaised,
                  ),
                ],
              ),
              const SizedBox(height: 10),
              if (_pages.isEmpty)
                HululPanel(
                  color: HululDesign.clientSurface,
                  borderColor: HululDesign.clientLine,
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 27),
                  child: Column(
                    children: [
                      Container(
                        width: 58,
                        height: 58,
                        decoration: BoxDecoration(
                          color: HululDesign.clientRaised,
                          borderRadius: BorderRadius.circular(18),
                        ),
                        alignment: Alignment.center,
                        child: const Icon(
                          Icons.photo_library_outlined,
                          size: 27,
                          color: HululDesign.clientMuted,
                        ),
                      ),
                      const SizedBox(height: 13),
                      Text(
                        t.scanEmpty,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: HululDesign.clientMuted,
                          height: 1.5,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                )
              else
                HululPanel(
                  padding: const EdgeInsets.all(12),
                  child: Wrap(
                    spacing: 10,
                    runSpacing: 12,
                    children: [
                      for (var i = 0; i < _pages.length; i++)
                        _PageThumb(
                          bytes: _pages[i],
                          label: t.scanPage(i + 1),
                          onRemove: () => setState(() => _pages.removeAt(i)),
                        ),
                    ],
                  ),
                ),
              const SizedBox(height: 19),
              if (_left > 0) ...[
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        key: const Key('scan-camera'),
                        style: FilledButton.styleFrom(
                          backgroundColor: HululDesign.clientPrimary,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 8),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(13),
                          ),
                        ),
                        onPressed: _busy ? null : _camera,
                        icon: const Icon(Icons.photo_camera_outlined),
                        label: Text(t.scanCamera),
                      ),
                    ),
                    const SizedBox(width: 9),
                    Expanded(
                      child: OutlinedButton.icon(
                        key: const Key('scan-gallery'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: HululDesign.clientPrimary,
                          backgroundColor: HululDesign.clientSurface,
                          side: const BorderSide(color: HululDesign.clientLine),
                          padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 8),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(13),
                          ),
                        ),
                        onPressed: _busy ? null : _gallery,
                        icon: const Icon(Icons.photo_library_outlined),
                        label: Text(t.scanGallery),
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  key: const Key('scan-done'),
                  style: FilledButton.styleFrom(
                    backgroundColor: HululDesign.clientPrimary,
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: HululDesign.clientLine,
                    padding: const EdgeInsets.symmetric(vertical: 15),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: _busy || _pages.isEmpty ? null : _done,
                  icon: const Icon(Icons.picture_as_pdf_outlined),
                  label: Text(t.scanDone),
                ),
              ),
            ],
          ),
          if (_busy)
            Positioned.fill(
              child: ColoredBox(
                color: const Color(0x880D1B25),
                child: Center(
                  child: HululPanel(
                    color: HululDesign.clientSurface,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const CircularProgressIndicator(
                          color: HululDesign.clientPrimary,
                        ),
                        const SizedBox(height: 13),
                        Text(
                          t.scanWorking,
                          style: const TextStyle(
                            color: HululDesign.clientInk,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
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
        child: Column(
          children: [
            Stack(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(13),
                  child: Image.memory(
                    bytes,
                    width: 96,
                    height: 128,
                    fit: BoxFit.cover,
                  ),
                ),
                PositionedDirectional(
                  top: 5,
                  end: 5,
                  child: Material(
                    color: HululDesign.clientSurface,
                    shape: const CircleBorder(),
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: onRemove,
                      child: const Padding(
                        padding: EdgeInsets.all(5),
                        child: Icon(
                          Icons.close_rounded,
                          size: 17,
                          color: Color(0xFFB64F50),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              label,
              style: const TextStyle(
                fontSize: 11,
                color: HululDesign.clientMuted,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      );
}
