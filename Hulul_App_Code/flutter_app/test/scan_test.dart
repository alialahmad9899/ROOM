import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:hulul/features/documents/domain/scan_processing.dart';
import 'package:image/image.dart' as img;

void main() {
  test('scanner cuts the white paper off the dark table and makes a PDF', () async {
    // 1200 x 900 dark table, light paper in the middle (600 x 600).
    final photo = img.Image(width: 1200, height: 900);
    img.fill(photo, color: img.ColorRgb8(40, 40, 40));
    img.fillRect(photo, x1: 300, y1: 150, x2: 899, y2: 749, color: img.ColorRgb8(230, 230, 225));
    img.fillRect(photo, x1: 400, y1: 300, x2: 800, y2: 320, color: img.ColorRgb8(60, 60, 60));
    final page = processPage(img.encodeJpg(photo));
    final out = img.decodeJpg(page)!;
    expect(out.width, inInclusiveRange(590, 630));
    expect(out.height, inInclusiveRange(590, 630));
    // Grey paper became (almost) white.
    expect(out.getPixel(out.width ~/ 2, 40).luminance, greaterThan(240));

    final pdf = await pagesToPdf([page, page]);
    expect(ascii.decode(pdf.sublist(0, 4)), '%PDF');
  });

  test('big photos shrink to 1800 px on the long side', () {
    final photo = img.Image(width: 4000, height: 3000);
    img.fill(photo, color: img.ColorRgb8(200, 200, 200));
    final out = img.decodeJpg(processPage(img.encodeJpg(photo), crop: false))!;
    expect(out.width, maxSide);
  });

  test('otsu splits dark and light', () {
    final hist = List<int>.filled(256, 0)
      ..[30] = 500
      ..[220] = 500;
    final th = otsu(hist, 1000);
    expect(th, inInclusiveRange(30, 219));
  });
}
