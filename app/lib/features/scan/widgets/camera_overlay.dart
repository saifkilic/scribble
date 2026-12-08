import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/dip/geometry.dart';
import '../../../shared/theme/app_colors.dart';

/// Draws the detected page outline over the live preview.
///
/// The detector works on an upright frame; the preview on screen is the same
/// frame rotated by the sensor. [quarterTurns] says how many 90° clockwise turns
/// to apply before fitting the outline into this box, and the outline is then
/// scaled with `BoxFit.cover` to match what the preview shows.
class CameraOverlay extends StatelessWidget {
  const CameraOverlay({
    super.key,
    required this.corners,
    required this.frameWidth,
    required this.frameHeight,
    required this.locked,
    required this.steadyProgress,
    this.quarterTurns = 0,
  });

  final Quad? corners;
  final int frameWidth;
  final int frameHeight;
  final bool locked;
  final double steadyProgress;
  final int quarterTurns;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: CustomPaint(
        painter: _CornerPainter(
          corners: corners,
          frameWidth: frameWidth,
          frameHeight: frameHeight,
          locked: locked,
          steadyProgress: steadyProgress.clamp(0.0, 1.0),
          quarterTurns: quarterTurns,
        ),
      ),
    );
  }
}

class _CornerPainter extends CustomPainter {
  _CornerPainter({
    required this.corners,
    required this.frameWidth,
    required this.frameHeight,
    required this.locked,
    required this.steadyProgress,
    required this.quarterTurns,
  });

  final Quad? corners;
  final int frameWidth;
  final int frameHeight;
  final bool locked;
  final double steadyProgress;
  final int quarterTurns;

  @override
  void paint(Canvas canvas, Size size) {
    final quad = corners;
    if (quad == null || frameWidth <= 0 || frameHeight <= 0) {
      _paintGuide(canvas, size);
      return;
    }

    final turned = (quarterTurns % 4).isOdd;
    final sourceWidth = (turned ? frameHeight : frameWidth).toDouble();
    final sourceHeight = (turned ? frameWidth : frameHeight).toDouble();
    final displayAspect = sourceWidth / sourceHeight;

    // BoxFit.cover: the drawn frame is at least as big as the box on both axes.
    final coverWidth = math.max(size.width, size.height * displayAspect);
    final coverHeight = coverWidth / displayAspect;
    final offset = Offset((size.width - coverWidth) / 2, (size.height - coverHeight) / 2);

    final points = <Offset>[];
    for (final corner in quad.corners) {
      final (x, y) = _rotate(corner);
      points.add(offset +
          Offset(x / sourceWidth * coverWidth, y / sourceHeight * coverHeight));
    }

    final color = locked ? AppColors.success : Colors.white;
    final outline = Path()..addPolygon(points, true);

    canvas.drawPath(
      outline,
      Paint()
        ..color = Colors.black.withValues(alpha: 0.28)
        ..style = PaintingStyle.fill,
    );
    canvas.drawPath(
      outline,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = locked ? 3 : 2
        ..strokeJoin = StrokeJoin.round,
    );

    // Corner dots, larger once the quad stops moving.
    for (final point in points) {
      canvas.drawCircle(point, locked ? 9 : 6, Paint()..color = color.withValues(alpha: 0.22));
      canvas.drawCircle(point, locked ? 4 : 3, Paint()..color = color);
    }

    // Steady-state progress arc around the top-left corner.
    if (steadyProgress > 0 && steadyProgress < 1) {
      canvas.drawArc(
        Rect.fromCircle(center: points.first, radius: 18),
        -math.pi / 2,
        math.pi * 2 * steadyProgress,
        false,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  /// Rotates a detector-space point into display-space (0..1 unrotated pixels).
  (double, double) _rotate(Pt point) => switch (quarterTurns % 4) {
        1 => (frameWidth - point.y, point.x),
        2 => (frameWidth - point.x, frameHeight - point.y),
        3 => (point.y, frameHeight - point.x),
        _ => (point.x, point.y),
      };

  /// Dotted rectangle shown before anything is detected.
  void _paintGuide(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(20, size.height * 0.16, size.width - 40, size.height * 0.62);
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.35)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    const dash = 10.0;
    final path = Path()..addRRect(RRect.fromRectAndRadius(rect, const Radius.circular(14)));
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        canvas.drawPath(metric.extractPath(distance, distance + dash), paint);
        distance += dash * 2;
      }
    }
  }

  @override
  bool shouldRepaint(_CornerPainter oldDelegate) =>
      oldDelegate.corners != corners ||
      oldDelegate.locked != locked ||
      oldDelegate.steadyProgress != steadyProgress ||
      oldDelegate.quarterTurns != quarterTurns;
}
