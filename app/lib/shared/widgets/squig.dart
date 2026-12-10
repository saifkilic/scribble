import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Squig's moods. The mascot only appears at success and empty moments.
enum SquigMood { happy, neutral, grumpy, sleepy, proud, curious }

/// A single continuous squiggly pencil line that forms a small character:
/// round head, two dot eyes, tiny arms and a pencil-tip tail.
class Squig extends StatelessWidget {
  const Squig({
    super.key,
    this.mood = SquigMood.happy,
    this.size = 96,
    this.color,
  });

  final SquigMood mood;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final lineColor = color ?? context.col.ink;
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _SquigPainter(mood: mood, color: lineColor),
        isComplex: true,
      ),
    );
  }
}

class _SquigPainter extends CustomPainter {
  _SquigPainter({required this.mood, required this.color});

  final SquigMood mood;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final unit = size.width / 96;
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4 * unit
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final center = Offset(48 * unit, 42 * unit);
    final headRadius = 22 * unit;

    // Head: a deliberately wobbly circle, as if drawn in one pen stroke.
    final head = Path();
    const segments = 48;
    for (var i = 0; i <= segments; i++) {
      final angle = (i / segments) * math.pi * 2;
      final wobble = 1 + 0.05 * math.sin(angle * 3 + 0.6);
      final point = Offset(
        center.dx + math.cos(angle) * headRadius * wobble,
        center.dy + math.sin(angle) * headRadius * wobble * 0.94,
      );
      if (i == 0) {
        head.moveTo(point.dx, point.dy);
      } else {
        head.lineTo(point.dx, point.dy);
      }
    }
    head.close();
    canvas.drawPath(head, stroke);

    // Eyes.
    final eyePaint = Paint()..color = color;
    final eyeRadius = 2.2 * unit;
    final eyeY = center.dy - 3 * unit;
    canvas.drawCircle(Offset(center.dx - 7 * unit, eyeY), eyeRadius, eyePaint);
    canvas.drawCircle(Offset(center.dx + 7 * unit, eyeY), eyeRadius, eyePaint);

    // Orange cheek.
    canvas.drawCircle(
      Offset(center.dx + 13 * unit, center.dy + 5 * unit),
      2.6 * unit,
      Paint()..color = AppColors.blush,
    );

    // Mouth per mood.
    final mouth = Path();
    switch (mood) {
      case SquigMood.happy:
      case SquigMood.proud:
        mouth.moveTo(center.dx - 7 * unit, center.dy + 6 * unit);
        mouth.quadraticBezierTo(
          center.dx,
          center.dy + 13 * unit,
          center.dx + 7 * unit,
          center.dy + 6 * unit,
        );
      case SquigMood.neutral:
        mouth.moveTo(center.dx - 5 * unit, center.dy + 9 * unit);
        mouth.lineTo(center.dx + 5 * unit, center.dy + 9 * unit);
      case SquigMood.grumpy:
        mouth.moveTo(center.dx - 6 * unit, center.dy + 10 * unit);
        mouth.quadraticBezierTo(
          center.dx,
          center.dy + 5 * unit,
          center.dx + 6 * unit,
          center.dy + 10 * unit,
        );
      case SquigMood.sleepy:
        mouth.moveTo(center.dx - 4 * unit, center.dy + 9 * unit);
        mouth.quadraticBezierTo(
          center.dx,
          center.dy + 12 * unit,
          center.dx + 4 * unit,
          center.dy + 9 * unit,
        );
      case SquigMood.curious:
        mouth.moveTo(center.dx - 3 * unit, center.dy + 9 * unit);
        mouth.addOval(Rect.fromCircle(
          center: Offset(center.dx, center.dy + 9 * unit),
          radius: 2.4 * unit,
        ));
    }
    canvas.drawPath(mouth, stroke);

    // Brows for the grumpy mood.
    if (mood == SquigMood.grumpy) {
      canvas.drawLine(
        Offset(center.dx - 11 * unit, center.dy - 9 * unit),
        Offset(center.dx - 4 * unit, center.dy - 7 * unit),
        stroke,
      );
      canvas.drawLine(
        Offset(center.dx + 4 * unit, center.dy - 7 * unit),
        Offset(center.dx + 11 * unit, center.dy - 9 * unit),
        stroke,
      );
    }

    // Arms: little squiggles.
    final leftArm = Path()
      ..moveTo(center.dx - headRadius * 0.92, center.dy + 2 * unit)
      ..quadraticBezierTo(
        center.dx - headRadius * 1.5,
        center.dy - 4 * unit,
        center.dx - headRadius * 1.35,
        center.dy + 8 * unit,
      );
    canvas.drawPath(leftArm, stroke);

    final rightArm = Path()
      ..moveTo(center.dx + headRadius * 0.92, center.dy + 2 * unit)
      ..quadraticBezierTo(
        center.dx + headRadius * 1.5,
        center.dy - 6 * unit,
        center.dx + headRadius * 1.4,
        center.dy + 6 * unit,
      );
    canvas.drawPath(rightArm, stroke);

    // Pencil-tip tail.
    final tail = Path()
      ..moveTo(center.dx + 4 * unit, center.dy + headRadius * 0.94)
      ..quadraticBezierTo(
        center.dx + 12 * unit,
        center.dy + headRadius * 1.5,
        center.dx + 20 * unit,
        center.dy + headRadius * 1.15,
      );
    canvas.drawPath(tail, stroke);
    final tip = Path()
      ..moveTo(center.dx + 20 * unit, center.dy + headRadius * 1.15)
      ..lineTo(center.dx + 26 * unit, center.dy + headRadius * 1.05)
      ..lineTo(center.dx + 19 * unit, center.dy + headRadius * 0.92)
      ..close();
    canvas.drawPath(tip, Paint()..color = AppColors.blush);

    // Sleepy z's.
    if (mood == SquigMood.sleepy) {
      final z = Paint()
        ..color = color.withValues(alpha: 0.5)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6 * unit
        ..strokeCap = StrokeCap.round;
      for (var i = 0; i < 2; i++) {
        final offset = Offset(
          center.dx + (20 + i * 9) * unit,
          center.dy - (22 + i * 6) * unit,
        );
        final path = Path()
          ..moveTo(offset.dx, offset.dy)
          ..lineTo(offset.dx + 6 * unit, offset.dy)
          ..lineTo(offset.dx, offset.dy + 6 * unit)
          ..lineTo(offset.dx + 6 * unit, offset.dy + 6 * unit);
        canvas.drawPath(path, z);
      }
    }
  }

  @override
  bool shouldRepaint(_SquigPainter oldDelegate) =>
      oldDelegate.mood != mood || oldDelegate.color != color;
}

/// Mapping from a quality score to the mascot's reaction (PRD F5.7).
SquigMood moodForScore(int score) {
  if (score >= 90) return SquigMood.happy;
  if (score >= 50) return SquigMood.neutral;
  return SquigMood.grumpy;
}
