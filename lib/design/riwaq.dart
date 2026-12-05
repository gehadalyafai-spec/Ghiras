import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

/// Riwaq: shared editorial design tokens, independent of playback and storage.
abstract final class Riwaq {
  static const ink = Color(0xFF182B39);
  static const night = Color(0xFF111C28);
  static const paper = Color(0xFFF5F1E8);
  static const bronze = Color(0xFFBA8B56);
  static const sand = Color(0xFFF0D7AA);
  static const teal = Color(0xFF416B6B);
  static const radius = 16.0;
  static const gutter = 20.0;

  static Widget enter(BuildContext context, Widget child) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    return child.animate().fadeIn(duration: 260.ms).slideY(begin: .025, end: 0, duration: 260.ms, curve: Curves.easeOutCubic);
  }
}

/// An original, locally painted architectural engraving. No network image.
class RiwaqArch extends StatelessWidget {
  const RiwaqArch({super.key, this.color = Riwaq.sand});
  final Color color;
  @override
  Widget build(BuildContext context) => IgnorePointer(child: CustomPaint(painter: _ArchPainter(color)));
}

class _ArchPainter extends CustomPainter {
  const _ArchPainter(this.color);
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final p = Paint()..color = color.withValues(alpha: .38)..style = PaintingStyle.stroke..strokeWidth = .8;
    for (var i = 0; i < 7; i++) {
      final x = w * (.12 + i * .047);
      final top = h * (.07 + i * .043);
      final right = w - x;
      final path = Path()..moveTo(x, h)..lineTo(x, h * .43 + top)
        ..quadraticBezierTo(x, h * .24 + top, w / 2, top)
        ..quadraticBezierTo(right, h * .24 + top, right, h * .43 + top)
        ..lineTo(right, h);
      canvas.drawPath(path, p);
    }
    final center = Offset(w / 2, h * .56);
    for (var i = 0; i < 12; i++) {
      final angle = i * math.pi / 6;
      final v = Offset(math.cos(angle), math.sin(angle));
      canvas.drawLine(center + v * (w * .07), center + v * (w * .12), p);
    }
    canvas.drawCircle(center, w * .035, p);
  }
  @override
  bool shouldRepaint(covariant _ArchPainter oldDelegate) => color != oldDelegate.color;
}
