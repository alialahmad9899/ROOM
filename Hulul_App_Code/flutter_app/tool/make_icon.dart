// Draws the Hulul icon (two linked rings, gold + white, on navy) as PNGs for
// flutter_launcher_icons and flutter_native_splash. Same design as
// prototype/icon.svg. Run: dart run tool/make_icon.dart
import 'dart:io';
import 'dart:math';

import 'package:image/image.dart' as img;

const navy = (0x0F, 0x2A, 0x4A);
const gold = (0xD4, 0xA5, 0x37);
const white = (0xFF, 0xFF, 0xFF);

/// [size] px; rings drawn at [scale] of the 512 design; [bg] null = transparent.
img.Image draw(int size, {double scale = 1, bool bg = true, double radius = 0}) {
  final im = img.Image(width: size, height: size, numChannels: 4);
  final k = size / 512 * scale;
  final off = size / 2 - 256 * k;
  // Ring centres, radius and stroke from the SVG (viewBox 512).
  final c1 = (off + 196 * k, off + 256 * k);
  final c2 = (off + 316 * k, off + 256 * k);
  final r = 88 * k, half = 18 * k;
  const ss = 4; // 4x4 samples per pixel for smooth edges
  for (var y = 0; y < size; y++) {
    for (var x = 0; x < size; x++) {
      var rr = 0.0, gg = 0.0, bb = 0.0, aa = 0.0;
      for (var sy = 0; sy < ss; sy++) {
        for (var sx = 0; sx < ss; sx++) {
          final px = x + (sx + .5) / ss, py = y + (sy + .5) / ss;
          (int, int, int)? c;
          if (bg && _inRoundRect(px, py, size.toDouble(), radius)) c = navy;
          final onGold = (sqrt(pow(px - c1.$1, 2) + pow(py - c1.$2, 2)) - r).abs() <= half;
          final onWhite = (sqrt(pow(px - c2.$1, 2) + pow(py - c2.$2, 2)) - r).abs() <= half;
          // Linked rings: gold on top at the upper crossing, white at the lower.
          if (onGold && onWhite) {
            c = py < c1.$2 ? gold : white;
          } else if (onGold) {
            c = gold;
          } else if (onWhite) {
            c = white;
          }
          if (c != null) {
            rr += c.$1;
            gg += c.$2;
            bb += c.$3;
            aa += 1;
          }
        }
      }
      if (aa > 0) {
        im.setPixelRgba(x, y, (rr / aa).round(), (gg / aa).round(), (bb / aa).round(),
            (255 * aa / (ss * ss)).round());
      }
    }
  }
  return im;
}

bool _inRoundRect(double x, double y, double s, double r) {
  if (r <= 0) return true;
  final cx = x.clamp(r, s - r), cy = y.clamp(r, s - r);
  return pow(x - cx, 2) + pow(y - cy, 2) <= r * r;
}

void main() {
  Directory('assets/icon').createSync(recursive: true);
  // Full square (iOS, web, old Android): no transparency.
  File('assets/icon/icon_full.png').writeAsBytesSync(img.encodePng(draw(1024)));
  // Android adaptive foreground: rings inside the safe zone, transparent.
  File('assets/icon/icon_fg.png').writeAsBytesSync(img.encodePng(draw(1024, scale: .62, bg: false)));
  // Splash: rings only, the navy comes from the splash colour.
  File('assets/icon/splash.png').writeAsBytesSync(img.encodePng(draw(768, scale: .9, bg: false)));
  stdout.writeln('icons written');
}
