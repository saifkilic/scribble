import 'package:flutter_test/flutter_test.dart';
import 'package:scribbl/core/dip/geometry.dart';
import 'package:scribbl/core/models/quality_report.dart';

void main() {
  group('QualityReport', () {
    test('derives all four metrics and a weighted total', () {
      final report = QualityReport.fromMetrics(
        laplacianVariance: 800,
        relativeBackgroundStdDev: 0.05,
        confidence: 0.9,
        skewDegrees: 1,
      );
      expect(report.sharpness, inInclusiveRange(0, 100));
      expect(report.lighting, greaterThan(80));
      expect(report.corners, closeTo(90, 1e-9));
      expect(report.skew, greaterThan(90));
      expect(report.total, inInclusiveRange(0, 100));
      expect(report.grade, isNotEmpty);
      expect(report.breakdown, hasLength(4));
      expect(report.tip, isNotEmpty);
    });

    test('weakest metric drives the tip', () {
      final blurry = QualityReport.fromMetrics(
        laplacianVariance: 1,
        relativeBackgroundStdDev: 0.01,
        confidence: 1,
        skewDegrees: 0,
      );
      expect(blurry.weakest, QualityMetric.sharpness);
      expect(blurry.tip, contains('Hold still'));

      final shadowed = QualityReport.fromMetrics(
        laplacianVariance: 2000,
        relativeBackgroundStdDev: 0.4,
        confidence: 1,
        skewDegrees: 0,
      );
      expect(shadowed.weakest, QualityMetric.lighting);
    });

    test('JSON round-trip keeps the score', () {
      final report = QualityReport.fromMetrics(
        laplacianVariance: 400,
        relativeBackgroundStdDev: 0.1,
        confidence: 0.7,
        skewDegrees: 2,
      );
      final restored = QualityReport.fromJson(report.toJson());
      expect(restored.total, report.total);
      expect(restored.confidence, closeTo(report.confidence, 1e-9));
      expect(restored.weakest, report.weakest);
    });

    test('XP scales with the score and stays within 10..30', () {
      const low = QualityReport(sharpness: 0, lighting: 0, corners: 0, skew: 0, total: 0);
      const high = QualityReport(
        sharpness: 100,
        lighting: 100,
        corners: 100,
        skew: 100,
        total: 100,
      );
      expect(low.xp, 10);
      expect(high.xp, 30);
    });
  });

  test('Quad.fromFlat rejects values that are not eight numbers', () {
    expect(() => Quad.fromFlat([1, 2, 3]), throwsA(isA<AssertionError>()));
  });
}
