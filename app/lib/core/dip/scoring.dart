import 'dart:math' as math;

import '../constants/pipeline_params.dart';

/// The 0..100 quality score and its four weighted parts.
///
/// Formula (PRD F5.1): 40% sharpness, 30% lighting evenness, 20% corner
/// confidence, 10% skew. Each part is normalised with ranges calibrated on the
/// dataset in `dataset/` (see `evaluation/README.md`).
abstract final class QualityScoring {
  /// Laplacian variance -> 0..100, log-scaled because sharpness is heavy-tailed.
  static double sharpnessScore(double laplacianVariance) {
    if (laplacianVariance <= 0) return 0;
    final low = math.log(PipelineParams.sharpnessScoreMin) / math.ln10;
    final high = math.log(PipelineParams.sharpnessScoreMax) / math.ln10;
    final value = math.log(laplacianVariance) / math.ln10;
    return ((value - low) / (high - low) * 100).clamp(0.0, 100.0);
  }

  /// Background standard deviation / mean -> 0..100 (100 = perfectly even).
  static double lightingScore(double relativeStdDev) {
    if (relativeStdDev <= 0) return 100;
    final score = 100 * (1 - relativeStdDev / PipelineParams.lightingScoreZeroAt);
    return score.clamp(0.0, 100.0);
  }

  /// Corner confidence (0..1) -> 0..100.
  static double cornerScore(double confidence) => (confidence * 100).clamp(0.0, 100.0);

  /// Residual skew in degrees -> 0..100 (100 = perfectly straight).
  static double skewScore(double degrees) {
    final score = 100 - (degrees.abs() / PipelineParams.skewScoreZeroAtDegrees) * 100;
    return score.clamp(0.0, 100.0);
  }

  /// Weighted total, rounded to an int so the UI never shows 86.999.
  static int total({
    required double sharpness,
    required double lighting,
    required double corners,
    required double skew,
  }) {
    final weighted = sharpness * PipelineParams.weightSharpness +
        lighting * PipelineParams.weightLighting +
        corners * PipelineParams.weightCorners +
        skew * PipelineParams.weightSkew;
    return weighted.round().clamp(0, 100);
  }

  /// Human label for a score, used under the ring.
  static String grade(int score) {
    if (score >= 90) return 'Excellent scan';
    if (score >= 75) return 'Great scan';
    if (score >= 55) return 'Good scan';
    if (score >= 35) return 'Usable, could be better';
    return 'Retake recommended';
  }
}
