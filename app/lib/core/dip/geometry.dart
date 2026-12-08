import 'dart:math' as math;

/// A point in image space (pixels, origin top-left).
///
/// Deliberately not `Offset`: this lives in the pure-Dart algorithm layer, which
/// must stay usable from isolates and tests without Flutter bindings.
class Pt {
  const Pt(this.x, this.y);

  final double x;
  final double y;

  Pt operator +(Pt other) => Pt(x + other.x, y + other.y);
  Pt operator -(Pt other) => Pt(x - other.x, y - other.y);
  Pt operator *(double factor) => Pt(x * factor, y * factor);

  double distanceTo(Pt other) => math.sqrt(math.pow(x - other.x, 2) + math.pow(y - other.y, 2));

  bool isNear(Pt other, double tolerance) => distanceTo(other) <= tolerance;

  @override
  String toString() => 'Pt(${x.toStringAsFixed(1)}, ${y.toStringAsFixed(1)})';

  @override
  bool operator ==(Object other) => other is Pt && other.x == x && other.y == y;

  @override
  int get hashCode => Object.hash(x, y);
}

/// Four corners in a fixed order: top-left, top-right, bottom-right, bottom-left.
class Quad {
  Quad(List<Pt> corners)
      : assert(corners.length == 4, 'A quad has exactly four corners'),
        corners = List<Pt>.unmodifiable(corners);

  factory Quad.fromFlat(List<double> values) {
    assert(values.length == 8, 'A flat quad has eight values');
    return Quad([
      for (var i = 0; i < 8; i += 2) Pt(values[i], values[i + 1]),
    ]);
  }

  /// Orders arbitrary corner points into TL, TR, BR, BL.
  factory Quad.ordered(List<Pt> unordered) => Quad(orderCorners(unordered));

  final List<Pt> corners;

  Pt operator [](int index) => corners[index];

  Pt get topLeft => corners[0];
  Pt get topRight => corners[1];
  Pt get bottomRight => corners[2];
  Pt get bottomLeft => corners[3];

  List<double> toFlat() => [
        for (final corner in corners) ...[corner.x, corner.y],
      ];

  double get topWidth => topLeft.distanceTo(topRight);
  double get bottomWidth => bottomLeft.distanceTo(bottomRight);
  double get leftHeight => topLeft.distanceTo(bottomLeft);
  double get rightHeight => topRight.distanceTo(bottomRight);

  double get width => math.max(topWidth, bottomWidth);
  double get height => math.max(leftHeight, rightHeight);

  double area() => polygonArea(corners);

  /// Mean absolute corner displacement between two quads, in pixels.
  double maxCornerDelta(Quad other) {
    var worst = 0.0;
    for (var i = 0; i < 4; i++) {
      worst = math.max(worst, corners[i].distanceTo(other.corners[i]));
    }
    return worst;
  }
}

/// Orient-independent polygon area (shoelace).
double polygonArea(List<Pt> points) {
  if (points.length < 3) return 0;
  var sum = 0.0;
  for (var i = 0; i < points.length; i++) {
    final current = points[i];
    final next = points[(i + 1) % points.length];
    sum += current.x * next.y - next.x * current.y;
  }
  return sum.abs() / 2;
}

/// Sorts four points into TL, TR, BR, BL.
///
/// Uses the sum/difference trick: the top-left has the smallest x+y, the
/// bottom-right the largest; the top-right has the smallest y-x, the bottom-left
/// the largest. This works for any convex quad that is not rotated past 45°.
List<Pt> orderCorners(List<Pt> points) {
  if (points.length != 4) {
    throw ArgumentError.value(points.length, 'points', 'Expected exactly four corners');
  }
  final bySum = List<Pt>.of(points)..sort((a, b) => (a.x + a.y).compareTo(b.x + b.y));
  final topLeft = bySum.first;
  final bottomRight = bySum.last;
  final remaining = List<Pt>.of(points)
    ..removeWhere((p) => identical(p, topLeft) || identical(p, bottomRight));
  if (remaining.length != 2) {
    // Duplicate identical points: fall back to a stable angular ordering.
    final cx = points.fold<double>(0, (s, p) => s + p.x) / 4;
    final cy = points.fold<double>(0, (s, p) => s + p.y) / 4;
    remaining.sort((a, b) => math
        .atan2(a.y - cy, a.x - cx)
        .compareTo(math.atan2(b.y - cy, b.x - cx)));
    final ordered = [
      remaining[3],
      remaining[1],
      remaining[0],
      remaining[2],
    ];
    return ordered;
  }
  final topRight = remaining[0].y - remaining[0].x <= remaining[1].y - remaining[1].x
      ? remaining[0]
      : remaining[1];
  final bottomLeft = identical(remaining[0], topRight) ? remaining[1] : remaining[0];
  return [topLeft, topRight, bottomRight, bottomLeft];
}

/// How close the quad's corners are to right angles. 1.0 = a perfect rectangle.
double rectangularity(Quad quad) {
  var total = 0.0;
  for (var i = 0; i < 4; i++) {
    final previous = quad[(i + 3) % 4];
    final current = quad[i];
    final next = quad[(i + 1) % 4];
    final a = previous - current;
    final b = next - current;
    final lengthA = math.sqrt(a.x * a.x + a.y * a.y);
    final lengthB = math.sqrt(b.x * b.x + b.y * b.y);
    if (lengthA < 1e-6 || lengthB < 1e-6) continue;
    final cosine = ((a.x * b.x + a.y * b.y) / (lengthA * lengthB)).clamp(-1.0, 1.0);
    total += cosine.abs();
  }
  return (1.0 - total / 4).clamp(0.0, 1.0);
}

/// Detection confidence in 0..1: area coverage weighted by rectangularity.
double quadConfidence(Quad quad, {required int frameWidth, required int frameHeight}) {
  final frameArea = frameWidth * frameHeight;
  if (frameArea <= 0) return 0;
  final areaRatio = quad.area() / frameArea;
  // 0.6 of the frame is "plenty"; beyond that the value stops growing.
  final coverage = (areaRatio / 0.6).clamp(0.0, 1.0);
  final shape = rectangularity(quad) / 0.9;
  return (coverage * shape).clamp(0.0, 1.0);
}

/// Residual skew of the page, in degrees, folded into [-45, 45].
double quadSkewDegrees(Quad quad) {
  final dx = quad.topRight.x - quad.topLeft.x;
  final dy = quad.topRight.y - quad.topLeft.y;
  var degrees = math.atan2(dy, dx) * 180 / math.pi;
  while (degrees > 45) {
    degrees -= 90;
  }
  while (degrees < -45) {
    degrees += 90;
  }
  return degrees;
}

/// Output size for a warped page, preserving the quad's aspect ratio.
({int width, int height}) warpOutputSize(Quad quad, {required int longSide}) {
  final rawWidth = math.max(quad.topWidth, quad.bottomWidth);
  final rawHeight = math.max(quad.leftHeight, quad.rightHeight);
  if (rawWidth <= 1 || rawHeight <= 1) {
    return (width: longSide, height: longSide);
  }
  var aspect = rawWidth / rawHeight;
  aspect = aspect.clamp(0.25, 4.0);
  if (aspect >= 1) {
    return (width: longSide, height: (longSide / aspect).round());
  }
  return (width: (longSide * aspect).round(), height: longSide);
}

/// A projective mapping between two planes, stored row-major with m[8] fixed at 1.
class Homography {
  Homography._(this._m);

  /// Solves the 8 unknowns of the plane-to-plane mapping `src -> dst`.
  factory Homography.fromQuads(Quad src, Quad dst) {
    // Build the standard 8x8 system (2 equations per point correspondence).
    final a = List.generate(8, (_) => List<double>.filled(9, 0));
    for (var i = 0; i < 4; i++) {
      final x = src[i].x;
      final y = src[i].y;
      final u = dst[i].x;
      final v = dst[i].y;
      final row = i * 2;
      a[row]
        ..[0] = x
        ..[1] = y
        ..[2] = 1
        ..[6] = -u * x
        ..[7] = -u * y
        ..[8] = u;
      a[row + 1]
        ..[3] = x
        ..[4] = y
        ..[5] = 1
        ..[6] = -v * x
        ..[7] = -v * y
        ..[8] = v;
    }
    final h = _solve(a);
    return Homography._([h[0], h[1], h[2], h[3], h[4], h[5], h[6], h[7], 1.0]);
  }

  final List<double> _m;

  Pt transform(Pt point) {
    final denominator = _m[6] * point.x + _m[7] * point.y + _m[8];
    if (denominator.abs() < 1e-12) {
      return Pt(_m[0] * point.x + _m[1] * point.y + _m[2],
          _m[3] * point.x + _m[4] * point.y + _m[5]);
    }
    return Pt(
      (_m[0] * point.x + _m[1] * point.y + _m[2]) / denominator,
      (_m[3] * point.x + _m[4] * point.y + _m[5]) / denominator,
    );
  }

  /// Gaussian elimination with partial pivoting. Throws if the system is singular.
  static List<double> _solve(List<List<double>> matrix) {
    const size = 8;
    for (var column = 0; column < size; column++) {
      var pivot = column;
      for (var row = column + 1; row < size; row++) {
        if (matrix[row][column].abs() > matrix[pivot][column].abs()) pivot = row;
      }
      if (matrix[pivot][column].abs() < 1e-10) {
        throw ArgumentError('Degenerate corner configuration: cannot build a homography');
      }
      final swap = matrix[column];
      matrix[column] = matrix[pivot];
      matrix[pivot] = swap;

      final divisor = matrix[column][column];
      for (var k = column; k <= size; k++) {
        matrix[column][k] /= divisor;
      }
      for (var row = 0; row < size; row++) {
        if (row == column) continue;
        final factor = matrix[row][column];
        if (factor == 0) continue;
        for (var k = column; k <= size; k++) {
          matrix[row][k] -= factor * matrix[column][k];
        }
      }
    }
    return [for (var i = 0; i < size; i++) matrix[i][size]];
  }

  @override
  String toString() => 'Homography(${_m.map((v) => v.toStringAsFixed(3)).join(', ')})';
}
