import 'package:flutter_test/flutter_test.dart';
import 'package:scribbl/core/constants/pipeline_params.dart';
import 'package:scribbl/core/dip/scoring.dart';

void main() {
  group('QualityScoring', () {
    test('sharpness rises with laplacian variance and stays in range', () {
      final soft = QualityScoring.sharpnessScore(50);
      final crisp = QualityScoring.sharpnessScore(1500);
      expect(crisp, greaterThan(soft));
      expect(QualityScoring.sharpnessScore(0), 0);
      expect(QualityScoring.sharpnessScore(1e9), 100);
    });

    test('lighting is 100 for a perfectly even background', () {
      expect(QualityScoring.lightingScore(0), 100);
      expect(QualityScoring.lightingScore(PipelineParams.lightingScoreZeroAt), 0);
      expect(
        QualityScoring.lightingScore(PipelineParams.lightingScoreZeroAt * 2),
        0,
      );
    });

    test('corners map confidence to 0..100', () {
      expect(QualityScoring.cornerScore(0), 0);
      expect(QualityScoring.cornerScore(0.5), 50);
      expect(QualityScoring.cornerScore(2), 100);
    });

    test('skew folds negative angles', () {
      expect(QualityScoring.skewScore(0), 100);
      expect(QualityScoring.skewScore(6), QualityScoring.skewScore(-6));
      expect(QualityScoring.skewScore(45), 0);
    });

    test('weights sum to one and a perfect report scores 100', () {
      expect(
        PipelineParams.weightSharpness +
            PipelineParams.weightLighting +
            PipelineParams.weightCorners +
            PipelineParams.weightSkew,
        closeTo(1.0, 1e-12),
      );
      expect(
        QualityScoring.total(sharpness: 100, lighting: 100, corners: 100, skew: 100),
        100,
      );
      expect(
        QualityScoring.total(sharpness: 0, lighting: 0, corners: 0, skew: 0),
        0,
      );
    });

    test('grade labels cover the full range', () {
      expect(QualityScoring.grade(95), 'Excellent scan');
      expect(QualityScoring.grade(80), 'Great scan');
      expect(QualityScoring.grade(60), 'Good scan');
      expect(QualityScoring.grade(40), 'Usable, could be better');
      expect(QualityScoring.grade(10), 'Retake recommended');
    });
  });
}
