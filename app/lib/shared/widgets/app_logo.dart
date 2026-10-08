import 'package:flutter/material.dart';

import '../../core/theme.dart';

/// 물방울 + 반짝임 앱 로고(시안 logo).
class AppLogo extends StatelessWidget {
  const AppLogo({super.key, this.size = 40});

  final double size;

  @override
  Widget build(BuildContext context) => SizedBox.square(
        dimension: size,
        child: CustomPaint(painter: _LogoPainter()),
      );
}

Path dropPath(Size size) {
  final w = size.width;
  final h = size.height;
  return Path()
    ..moveTo(w * 0.5, 0)
    ..cubicTo(w * 0.62, h * 0.18, w, h * 0.46, w, h * 0.66)
    ..cubicTo(w, h * 0.87, w * 0.78, h, w * 0.5, h)
    ..cubicTo(w * 0.22, h, 0, h * 0.87, 0, h * 0.66)
    ..cubicTo(0, h * 0.46, w * 0.38, h * 0.18, w * 0.5, 0)
    ..close();
}

class _LogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    canvas.drawRRect(
      RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(s * 0.26)),
      Paint()..color = AppColors.primaryTint,
    );

    final dropSize = Size(s * 0.46, s * 0.62);
    final origin = Offset(s * 0.27, s * 0.17);
    canvas.save();
    canvas.translate(origin.dx, origin.dy);
    final drop = dropPath(dropSize);
    canvas.drawPath(drop, Paint()..color = const Color(0xFF3DBDF0));
    canvas.clipPath(drop);
    final wave = Path()
      ..moveTo(0, dropSize.height * 0.6)
      ..quadraticBezierTo(dropSize.width * 0.35, dropSize.height * 0.5, dropSize.width * 0.6, dropSize.height * 0.58)
      ..quadraticBezierTo(dropSize.width * 0.85, dropSize.height * 0.64, dropSize.width, dropSize.height * 0.56)
      ..lineTo(dropSize.width, dropSize.height)
      ..lineTo(0, dropSize.height)
      ..close();
    canvas.drawPath(wave, Paint()..color = const Color(0xFF0A8CC4));
    final bubble = Paint()..color = Colors.white.withValues(alpha: 0.9);
    canvas.drawCircle(Offset(dropSize.width * 0.36, dropSize.height * 0.8), s * 0.03, bubble);
    canvas.drawCircle(Offset(dropSize.width * 0.48, dropSize.height * 0.7), s * 0.018, bubble);
    canvas.restore();

    final sparkle = Paint()..color = AppColors.primary;
    final c = Offset(s * 0.8, s * 0.3);
    final r = s * 0.075;
    canvas.drawPath(
      Path()
        ..moveTo(c.dx, c.dy - r)
        ..quadraticBezierTo(c.dx, c.dy, c.dx + r, c.dy)
        ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy + r)
        ..quadraticBezierTo(c.dx, c.dy, c.dx - r, c.dy)
        ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy - r)
        ..close(),
      sparkle,
    );
    canvas.drawCircle(Offset(s * 0.86, s * 0.42), s * 0.018, sparkle);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
