import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// The Hulul logo (round 20): envelope with a gold check badge, the same
/// mark as C:\VideoLab\WEB\hulul_site\logos\mark.svg (navy 1F4E89 + gold).
/// Drawn in code so it is crisp at every size and needs no extra package.
/// [inverse] = white envelope for dark backgrounds.
class HululMark extends StatelessWidget {
  const HululMark({super.key, this.height = 32, this.inverse = false});

  final double height;
  final bool inverse;

  // The artwork occupies this part of the 200 x 200 design.
  static const _box = Rect.fromLTWH(14, 42, 176, 142);

  @override
  Widget build(BuildContext context) => SizedBox(
        width: height * _box.width / _box.height,
        height: height,
        child: CustomPaint(painter: _MarkPainter(inverse), isComplex: false),
      );
}

class _MarkPainter extends CustomPainter {
  _MarkPainter(this.inverse);
  final bool inverse;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    final k = size.width / HululMark._box.width;
    canvas.scale(k);
    canvas.translate(-HululMark._box.left, -HululMark._box.top);
    final body = inverse ? Colors.white : AppColors.primaryStrong;
    final line = inverse ? AppColors.primary : Colors.white;
    final ring = inverse ? const Color(0xFF0F2A4A) : Colors.white;
    canvas.drawRRect(
        RRect.fromRectAndRadius(const Rect.fromLTWH(18, 46, 150, 104), const Radius.circular(16)),
        Paint()..color = body);
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(
        Path()
          ..moveTo(30, 60)
          ..lineTo(93, 108)
          ..lineTo(156, 60),
        stroke
          ..color = line
          ..strokeWidth = 10);
    canvas.drawCircle(const Offset(152, 142), 34, Paint()..color = ring);
    canvas.drawCircle(const Offset(152, 142), 30.5, Paint()..color = AppColors.primary);
    canvas.drawPath(
        Path()
          ..moveTo(137, 142)
          ..lineTo(148, 153)
          ..lineTo(168, 132),
        stroke
          ..color = Colors.white
          ..strokeWidth = 10);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_MarkPainter old) => old.inverse != inverse;
}
