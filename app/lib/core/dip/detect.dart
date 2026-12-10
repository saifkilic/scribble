import 'dart:math' as math;

import 'package:image/image.dart' as img;

import '../constants/pipeline_params.dart';
import 'geometry.dart';
import 'planes.dart';

/// Result of one detection attempt on a single frame.
class DetectionResult {
  const DetectionResult({
    required this.quad,
    required this.confidence,
    required this.frameWidth,
    required this.frameHeight,
    required this.edgeImage,
  });

  /// Corners in the coordinate space of the downscaled detection frame.
  final Quad? quad;
  final double confidence;
  final int frameWidth;
  final int frameHeight;

  /// Edge map, for X-Ray Mode and debugging. Null when the caller skips it.
  final img.Image? edgeImage;

  bool get found => quad != null;

  /// Corners scaled back to full-resolution pixels.
  Quad? scaledTo(int width, int height) {
    final current = quad;
    if (current == null) return null;
    final sx = width / frameWidth;
    final sy = height / frameHeight;
    return Quad([for (final corner in current.corners) Pt(corner.x * sx, corner.y * sy)]);
  }
}

/// A fast, dependency-free page detector.
///
/// This is the Dart fallback that keeps the app usable without the native
/// library. The production path (`detect_page` in `native/src/detect_page.cpp`)
/// uses Canny + contours + `approxPolyDP` and is more robust to clutter.
///
/// Strategy: for each frame side, walk scanlines inward from that side and keep
/// the first strong edge whose gradient points across the scanline (a vertical
/// gradient for the top/bottom sides). Fit a robust line through the collected
/// points, intersect neighbouring lines, and score the resulting quad.
class PageDetector {
  const PageDetector();

  DetectionResult detect(
    img.Image frame, {
    int longSide = PipelineParams.detectLongSide,
    bool withEdgePreview = true,
  }) {
    final downscaled = _downscale(frame, longSide);
    final luma = lumaPlane(downscaled);
    final w = luma.width;
    final h = luma.height;

    final gx = Plane(w, h);
    final gy = Plane(w, h);
    final magnitude = Plane(w, h);
    double maxMagnitude = 0;
    for (var y = 1; y < h - 1; y++) {
      for (var x = 1; x < w - 1; x++) {
        final left = luma.values[y * w + x - 1];
        final right = luma.values[y * w + x + 1];
        final up = luma.values[(y - 1) * w + x];
        final down = luma.values[(y + 1) * w + x];
        // Sobel (3x3) on a smoothed-by-averaging neighbourhood.
        final dx = right - left;
        final dy = down - up;
        gx.values[y * w + x] = dx;
        gy.values[y * w + x] = dy;
        final magnitudeValue = math.sqrt(dx * dx + dy * dy);
        magnitude.values[y * w + x] = magnitudeValue;
        if (magnitudeValue > maxMagnitude) maxMagnitude = magnitudeValue;
      }
    }

    final threshold = math.max(6.0, percentile(magnitude, 0.88) * 0.55);

    final top = _scanSide(luma, magnitude, gx, gy, threshold, _Side.top);
    final bottom = _scanSide(luma, magnitude, gx, gy, threshold, _Side.bottom);
    final left = _scanSide(luma, magnitude, gx, gy, threshold, _Side.left);
    final right = _scanSide(luma, magnitude, gx, gy, threshold, _Side.right);

    Quad? quad;
    if (top.length >= 3 && bottom.length >= 3 && left.length >= 3 && right.length >= 3) {
      final topLine = _fitLine(top);
      final bottomLine = _fitLine(bottom);
      final leftLine = _fitLine(left);
      final rightLine = _fitLine(right);
      if (topLine != null && bottomLine != null && leftLine != null && rightLine != null) {
        final corners = [
          _intersect(topLine, leftLine),
          _intersect(topLine, rightLine),
          _intersect(bottomLine, rightLine),
          _intersect(bottomLine, leftLine),
        ];
        if (!corners.contains(null)) {
          final candidate = Quad.ordered(corners.cast<Pt>());
          if (_isSane(candidate, w, h)) quad = candidate;
        }
      }
    }

    final confidence = quad == null
        ? 0.0
        : quadConfidence(quad, frameWidth: w, frameHeight: h);

    return DetectionResult(
      quad: quad,
      confidence: confidence,
      frameWidth: w,
      frameHeight: h,
      edgeImage: withEdgePreview ? _edgePreview(magnitude, w, h) : null,
    );
  }

  /// Cheap live-capture "is it sharp enough" check on a full frame.
  double frameSharpness(img.Image frame, {int longSide = 240}) {
    final downscaled = _downscale(frame, longSide);
    return laplacianVariance(lumaPlane(downscaled), step: 1);
  }

  img.Image _downscale(img.Image frame, int longSide) {
    final longest = math.max(frame.width, frame.height);
    if (longest <= longSide) return frame;
    final scale = longSide / longest;
    return img.copyResize(
      frame,
      width: math.max(2, (frame.width * scale).round()),
      height: math.max(2, (frame.height * scale).round()),
      interpolation: img.Interpolation.average,
    );
  }

  /// Collects boundary points for one side, keeping the first strong crossing.
  List<Pt> _scanSide(
    Plane luma,
    Plane magnitude,
    Plane gx,
    Plane gy,
    double threshold,
    _Side side,
  ) {
    final points = <Pt>[];
    final w = luma.width;
    final h = luma.height;
    // Only look at the outer 60% of the frame; the page edge is never deeper.
    switch (side) {
      case _Side.top:
      case _Side.bottom:
        for (var x = 1; x < w - 1; x += 2) {
          final limit = (h * 0.6).round();
          for (var k = 1; k < limit; k++) {
            final y = side == _Side.top ? k : h - 1 - k;
            final m = magnitude.values[y * w + x];
            if (m > threshold && gy.values[y * w + x].abs() > gx.values[y * w + x].abs()) {
              points.add(Pt(x.toDouble(), y.toDouble()));
              break;
            }
          }
        }
      case _Side.left:
      case _Side.right:
        for (var y = 1; y < h - 1; y += 2) {
          final limit = (w * 0.6).round();
          for (var k = 1; k < limit; k++) {
            final x = side == _Side.left ? k : w - 1 - k;
            final m = magnitude.values[y * w + x];
            if (m > threshold && gx.values[y * w + x].abs() > gy.values[y * w + x].abs()) {
              points.add(Pt(x.toDouble(), y.toDouble()));
              break;
            }
          }
        }
    }
    return _trimOutliers(points);
  }

  /// Drops points far from the median, so one bad scanline cannot skew the line.
  List<Pt> _trimOutliers(List<Pt> points) {
    if (points.length < 5) return points;
    final sortedX = points.map((p) => p.x).toList()..sort();
    final sortedY = points.map((p) => p.y).toList()..sort();
    final midX = sortedX[sortedX.length ~/ 2];
    final midY = sortedY[sortedY.length ~/ 2];
    final deviations = points.map((p) => (p.x - midX).abs() + (p.y - midY).abs()).toList()
      ..sort();
    final cutoff = deviations[(deviations.length * 0.75).floor()] * 2.5 + 4;
    return [
      for (var i = 0; i < points.length; i++)
        if ((points[i].x - midX).abs() + (points[i].y - midY).abs() <= cutoff) points[i],
    ];
  }

  /// Total-least-squares line fit (`ax + by + c = 0`, normalised).
  _Line? _fitLine(List<Pt> points) {
    if (points.length < 2) return null;
    var meanX = 0.0;
    var meanY = 0.0;
    for (final point in points) {
      meanX += point.x;
      meanY += point.y;
    }
    meanX /= points.length;
    meanY /= points.length;

    var sxx = 0.0;
    var syy = 0.0;
    var sxy = 0.0;
    for (final point in points) {
      final dx = point.x - meanX;
      final dy = point.y - meanY;
      sxx += dx * dx;
      syy += dy * dy;
      sxy += dx * dy;
    }
    // Principal direction of the covariance matrix.
    final theta = 0.5 * math.atan2(2 * sxy, sxx - syy);
    final dx = math.cos(theta);
    final dy = math.sin(theta);
    // Normal is perpendicular to the direction.
    final a = -dy;
    final b = dx;
    final c = -(a * meanX + b * meanY);
    return _Line(a, b, c);
  }

  /// Intersection of two lines, or null when they are near-parallel.
  Pt? _intersect(_Line first, _Line second) {
    final determinant = first.a * second.b - second.a * first.b;
    if (determinant.abs() < 1e-6) return null;
    final x = (first.b * second.c - second.b * first.c) / determinant;
    final y = (first.c * second.a - second.c * first.a) / determinant;
    return Pt(x, y);
  }

  bool _isSane(Quad quad, int w, int h) {
    final areaRatio = quad.area() / (w * h);
    if (areaRatio < PipelineParams.detectMinAreaRatio) return false;
    if (rectangularity(quad) < 0.55) return false;
    // Reject quads whose corners collapse outside a generous margin.
    for (final corner in quad.corners) {
      if (corner.x < -w * 0.25 || corner.x > w * 1.25) return false;
      if (corner.y < -h * 0.25 || corner.y > h * 1.25) return false;
    }
    return true;
  }

  img.Image _edgePreview(Plane magnitude, int w, int h) {
    final image = img.Image(width: w, height: h, numChannels: 3);
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        final value = magnitude.values[y * w + x].clamp(0.0, 255.0).round();
        image.setPixelRgb(x, y, value, value, value);
      }
    }
    return image;
  }
}

enum _Side { top, bottom, left, right }

class _Line {
  const _Line(this.a, this.b, this.c);

  final double a;
  final double b;
  final double c;
}
