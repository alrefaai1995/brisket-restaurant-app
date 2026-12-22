import 'package:material_ui/material_ui.dart';

import '../core/theme/app_theme.dart';

/// شعار مطعم Brisket المرسوم برمجياً بدقة عالية دون الحاجة لصور خارجية.
class BrisketBrandMark extends StatelessWidget {
  const BrisketBrandMark({super.key, this.size = 42});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: BrisketColors.charcoalElevated,
        borderRadius: BorderRadius.circular(size * 0.28),
        border: Border.all(color: BrisketColors.charcoalBorder),
      ),
      child: CustomPaint(
        painter: _EmberFlamePainter(),
      ),
    );
  }
}

class _EmberFlamePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final outerFlame = Path()
      ..moveTo(w * 0.52, h * 0.16)
      ..cubicTo(w * 0.72, h * 0.30, w * 0.74, h * 0.58, w * 0.50, h * 0.74)
      ..cubicTo(w * 0.26, h * 0.58, w * 0.28, h * 0.36, w * 0.40, h * 0.28)
      ..cubicTo(w * 0.39, h * 0.38, w * 0.44, h * 0.42, w * 0.47, h * 0.42)
      ..cubicTo(w * 0.45, h * 0.31, w * 0.48, h * 0.22, w * 0.52, h * 0.16)
      ..close();

    canvas.drawPath(
      outerFlame,
      Paint()..color = BrisketColors.ember,
    );

    final innerFlame = Path()
      ..moveTo(w * 0.50, h * 0.44)
      ..cubicTo(w * 0.60, h * 0.52, w * 0.60, h * 0.66, w * 0.50, h * 0.72)
      ..cubicTo(w * 0.40, h * 0.66, w * 0.40, h * 0.54, w * 0.46, h * 0.48)
      ..close();

    canvas.drawPath(
      innerFlame,
      Paint()..color = const Color(0xFFF6C38F),
    );

    final grillBar = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.26, h * 0.79, w * 0.48, h * 0.06),
      const Radius.circular(4),
    );
    canvas.drawRRect(grillBar, Paint()..color = BrisketColors.ember);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
