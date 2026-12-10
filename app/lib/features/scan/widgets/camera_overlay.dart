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
///
/// The page itself is left clear: only the area outside it is dimmed, with a
/// fine outline and short corner brackets, so the preview stays readable.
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

  /// Length of the corner brackets, in logical pixels.
  static const double _bracket = 22;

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

    final accent = locked ? AppColors.success : Colors.white;
    final outline = Path()..addPolygon(points, true);

    // Dim only what is outside the page: the sheet keeps its true brightness.
    final outside = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(Offset.zero & size)
      ..addPolygon(points, true);
    canvas.drawPath(
      outside,
      Paint()..color = Colors.black.withValues(alpha: locked ? 0.32 : 0.24),
    );

    // One fine line, fading in as the page stops moving.
    canvas.drawPath(
      outline,
      Paint()
        ..color = accent.withValues(alpha: locked ? 0.95 : 0.35 + steadyProgress * 0.45)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..strokeJoin = StrokeJoin.round,
    );

    // Short brackets at the corners, the usual scanner cue.
    final bracket = Paint()
      ..color = accent
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < points.length; i++) {
      final point = points[i];
      final previous = points[(i + points.length - 1) % points.length];
      final next = points[(i + 1) % points.length];
      _drawArm(canvas, point, previous, bracket);
      _drawArm(canvas, point, next, bracket);
    }
  }

  /// Draws one bracket arm from [corner] toward [neighbour].
  void _drawArm(Canvas canvas, Offset corner, Offset neighbour, Paint paint) {
    final direction = neighbour - corner;
    final length = direction.distance;
    if (length < 2) return;
    final arm = direction / length * math.min(_bracket, length * 0.3);
    canvas.drawLine(corner, corner + arm, paint);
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
      ..color = Colors.white.withValues(alpha: 0.22)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;
    const dash = 8.0;
    final path = Path()..addRRect(RRect.fromRectAndRadius(rect, const Radius.circular(16)));
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        canvas.drawPath(metric.extractPath(distance, distance + dash), paint);
        distance += dash * 2.4;
      }
    }
  }

  @override
  bool shouldRepaint(_CornerPainter oldDelegate) =>
      oldDelegate.corners != corners ||
      oldDelegate.locked != locked ||
      oldDelegate.steadyProgress != steadyProgress ||
      oldDelegate.quarterTurns != quarterTurns ||
      oldDelegate.frameWidth != frameWidth ||
      oldDelegate.frameHeight != frameHeight;
}
