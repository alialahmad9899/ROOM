import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

/// Scanner pages -> one small, readable PDF (owner 2026-11-23: "سكانر،
/// PDF، مضغوط، دقة جيدة"). Same steps as the old prototype: find the light
/// paper on the darker table (Otsu), cut it out, stretch the contrast, shrink
/// to [maxSide] and save as JPEG. Everything runs on the device.

/// Long side of a page in pixels: sharp enough to read small print.
const maxSide = 1800;
const jpegQuality = 80;
const maxScanPages = 10;

/// Processes one photo. [crop] = cut the paper out (camera photos); the
/// phone's own scanner already cuts, so it passes false.
Uint8List processPage(Uint8List photo, {bool crop = true}) {
  var im = img.decodeImage(photo);
  if (im == null) throw const FormatException('not an image');
  im = img.bakeOrientation(im);
  if (crop) im = _cropPaper(im);
  if (im.width > maxSide || im.height > maxSide) {
    im = im.width >= im.height
        ? img.copyResize(im, width: maxSide, interpolation: img.Interpolation.average)
        : img.copyResize(im, height: maxSide, interpolation: img.Interpolation.average);
  }
  im = _stretch(im);
  return img.encodeJpg(im, quality: jpegQuality);
}

/// Otsu threshold on a small copy, then the rows/columns that are mostly
/// light paper. Keeps the photo when the found area looks wrong.
img.Image _cropPaper(img.Image im) {
  final scale = 400 / (im.width > im.height ? im.width : im.height);
  final s = scale < 1 ? img.copyResize(im, width: (im.width * scale).round()) : im;
  final sw = s.width, sh = s.height, n = sw * sh;
  final g = List<int>.filled(n, 0);
  final hist = List<int>.filled(256, 0);
  for (var y = 0; y < sh; y++) {
    for (var x = 0; x < sw; x++) {
      final v = s.getPixel(x, y).luminance.toInt().clamp(0, 255);
      g[y * sw + x] = v;
      hist[v]++;
    }
  }
  final th = otsu(hist, n);
  bool rowOk(int y) {
    var c = 0;
    for (var x = 0; x < sw; x++) {
      if (g[y * sw + x] > th) c++;
    }
    return c > sw * .35;
  }

  bool colOk(int x) {
    var c = 0;
    for (var y = 0; y < sh; y++) {
      if (g[y * sw + x] > th) c++;
    }
    return c > sh * .35;
  }

  var top = 0, bottom = sh - 1, left = 0, right = sw - 1;
  while (top < sh && !rowOk(top)) {
    top++;
  }
  while (bottom > top && !rowOk(bottom)) {
    bottom--;
  }
  while (left < sw && !colOk(left)) {
    left++;
  }
  while (right > left && !colOk(right)) {
    right--;
  }
  final area = (bottom - top + 1) * (right - left + 1) / n;
  if (area <= .25 || area >= .93) return im;
  final f = im.width / sw;
  final x1 = ((left - 2).clamp(0, sw - 1) * f).round();
  final y1 = ((top - 2).clamp(0, sh - 1) * f).round();
  final x2 = ((right + 3).clamp(1, sw) * f).round().clamp(1, im.width);
  final y2 = ((bottom + 3).clamp(1, sh) * f).round().clamp(1, im.height);
  return img.copyCrop(im, x: x1, y: y1, width: x2 - x1, height: y2 - y1);
}

/// Otsu's threshold for a 256-bin histogram of [n] pixels.
int otsu(List<int> hist, int n) {
  var all = 0;
  for (var i = 0; i < 256; i++) {
    all += i * hist[i];
  }
  var wB = 0, sB = 0, th = 128;
  var best = 0.0;
  for (var i = 0; i < 256; i++) {
    wB += hist[i];
    if (wB == 0) continue;
    final wF = n - wB;
    if (wF == 0) break;
    sB += i * hist[i];
    final d = sB / wB - (all - sB) / wF;
    final v = wB * wF * d * d;
    if (v > best) {
      best = v;
      th = i;
    }
  }
  return th;
}

/// Stretches brightness between the 2 % and 98 % points: grey paper turns
/// white, faded text turns dark. Colours stay (stamps, signatures).
img.Image _stretch(img.Image im) {
  final hist = List<int>.filled(256, 0);
  for (final p in im) {
    hist[p.luminance.toInt().clamp(0, 255)]++;
  }
  final n = im.width * im.height;
  var lo = 0, hi = 255, acc = 0;
  while (lo < 255 && (acc += hist[lo]) < n * .02) {
    lo++;
  }
  acc = 0;
  while (hi > 0 && (acc += hist[hi]) < n * .02) {
    hi--;
  }
  if (hi - lo < 30) return im;
  final k = 255 / (hi - lo);
  for (final p in im) {
    p
      ..r = ((p.r - lo) * k).clamp(0, 255)
      ..g = ((p.g - lo) * k).clamp(0, 255)
      ..b = ((p.b - lo) * k).clamp(0, 255);
  }
  return im;
}

/// One A4 PDF page per JPEG, picture fitted with a small margin.
Future<Uint8List> pagesToPdf(List<Uint8List> jpegs) async {
  final doc = pw.Document(compress: true);
  for (final j in jpegs) {
    final image = pw.MemoryImage(j);
    doc.addPage(pw.Page(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(12),
      build: (_) => pw.Center(child: pw.Image(image, fit: pw.BoxFit.contain)),
    ));
  }
  return doc.save();
}
