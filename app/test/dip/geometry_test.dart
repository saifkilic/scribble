import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:scribbl/core/dip/geometry.dart';

void main() {
  group('orderCorners', () {
    test('sorts shuffled corners into TL, TR, BR, BL', () {
      final ordered = orderCorners(const [
        Pt(100, 100),
        Pt(0, 0),
        Pt(0, 100),
        Pt(100, 0),
      ]);
      expect(ordered[0], const Pt(0, 0));
      expect(ordered[1], const Pt(100, 0));
      expect(ordered[2], const Pt(100, 100));
      expect(ordered[3], const Pt(0, 100));
    });

    test('rejects a wrong number of points', () {
      expect(() => orderCorners(const [Pt(0, 0), Pt(1, 1)]), throwsArgumentError);
    });
  });

  group('quad geometry', () {
    final square = Quad(const [Pt(0, 0), Pt(100, 0), Pt(100, 100), Pt(0, 100)]);

    test('area and side lengths', () {
      expect(square.area(), closeTo(10000, 0.001));
      expect(square.width, closeTo(100, 0.001));
      expect(square.height, closeTo(100, 0.001));
    });

    test('rectangularity is 1 for a perfect square', () {
      expect(rectangularity(square), closeTo(1.0, 1e-9));
    });

    test('a rotated square stays rectangular, a trapezoid does not', () {
      final rotated = Quad(const [Pt(20, 0), Pt(100, 20), Pt(80, 100), Pt(0, 80)]);
      expect(rectangularity(rotated), closeTo(1.0, 1e-9));

      final trapezoid = Quad(const [Pt(0, 0), Pt(100, 0), Pt(80, 100), Pt(20, 100)]);
      expect(rectangularity(trapezoid), lessThan(0.98));
    });

    test('confidence grows with coverage', () {
      final small = Quad(const [Pt(0, 0), Pt(20, 0), Pt(20, 20), Pt(0, 20)]);
      final large = Quad(const [Pt(0, 0), Pt(80, 0), Pt(80, 80), Pt(0, 80)]);
      final smallConfidence = quadConfidence(small, frameWidth: 100, frameHeight: 100);
      final largeConfidence = quadConfidence(large, frameWidth: 100, frameHeight: 100);
      expect(largeConfidence, greaterThan(smallConfidence));
      expect(largeConfidence, inInclusiveRange(0, 1));
    });

    test('skew is zero for a level top edge and positive when tilted', () {
      expect(quadSkewDegrees(square), closeTo(0, 1e-9));
      final tilted = Quad(const [Pt(0, 10), Pt(100, 0), Pt(100, 100), Pt(0, 110)]);
      expect(quadSkewDegrees(tilted), closeTo(-math.atan2(10, 100) * 180 / math.pi, 1e-6));
    });

    test('warp output keeps the quad aspect ratio', () {
      final wide = Quad(const [Pt(0, 0), Pt(200, 0), Pt(200, 100), Pt(0, 100)]);
      final size = warpOutputSize(wide, longSide: 2200);
      expect(size.width, 2200);
      expect(size.height, 1100);

      final tall = Quad(const [Pt(0, 0), Pt(100, 0), Pt(100, 200), Pt(0, 200)]);
      final tallSize = warpOutputSize(tall, longSide: 2200);
      expect(tallSize.height, 2200);
      expect(tallSize.width, 1100);
    });
  });

  group('Homography', () {
    test('maps corners exactly onto their targets', () {
      final source = Quad(const [Pt(0, 0), Pt(100, 0), Pt(100, 100), Pt(0, 100)]);
      final target = Quad(const [Pt(10, 20), Pt(120, 10), Pt(130, 140), Pt(0, 120)]);
      final homography = Homography.fromQuads(source, target);
      for (var i = 0; i < 4; i++) {
        final mapped = homography.transform(source[i]);
        expect(mapped.x, closeTo(target[i].x, 1e-6));
        expect(mapped.y, closeTo(target[i].y, 1e-6));
      }
    });

    test('a pure translation maps interior points', () {
      final source = Quad(const [Pt(0, 0), Pt(100, 0), Pt(100, 100), Pt(0, 100)]);
      final target = Quad(const [Pt(10, 10), Pt(110, 10), Pt(110, 110), Pt(10, 110)]);
      final mapped = Homography.fromQuads(source, target).transform(const Pt(50, 25));
      expect(mapped.x, closeTo(60, 1e-6));
      expect(mapped.y, closeTo(35, 1e-6));
    });

    test('throws on a degenerate configuration', () {
      final collapsed = Quad(const [Pt(0, 0), Pt(0, 0), Pt(0, 0), Pt(0, 0)]);
      expect(() => Homography.fromQuads(collapsed, collapsed), throwsArgumentError);
    });
  });

  test('Quad round-trips through flat coordinates', () {
    final quad = Quad(const [Pt(1.5, 2), Pt(3, 4), Pt(5.5, 6), Pt(7, 8)]);
    expect(Quad.fromFlat(quad.toFlat()).toFlat(), quad.toFlat());
  });
}
