import '../dip/scoring.dart';

/// The measurable quality of one scan: four 0..100 metrics and the weighted total.
class QualityReport {
  const QualityReport({
    required this.sharpness,
    required this.lighting,
    required this.corners,
    required this.skew,
    required this.total,
    this.laplacianVariance = 0,
    this.relativeBackgroundStdDev = 0,
    this.skewDegrees = 0,
    this.confidence = 0,
  });

  factory QualityReport.fromMetrics({
    required double laplacianVariance,
    required double relativeBackgroundStdDev,
    required double confidence,
    required double skewDegrees,
  }) {
    final sharpness = QualityScoring.sharpnessScore(laplacianVariance);
    final lighting = QualityScoring.lightingScore(relativeBackgroundStdDev);
    final corners = QualityScoring.cornerScore(confidence);
    final skew = QualityScoring.skewScore(skewDegrees);
    return QualityReport(
      sharpness: sharpness,
      lighting: lighting,
      corners: corners,
      skew: skew,
      total: QualityScoring.total(
        sharpness: sharpness,
        lighting: lighting,
        corners: corners,
        skew: skew,
      ),
      laplacianVariance: laplacianVariance,
      relativeBackgroundStdDev: relativeBackgroundStdDev,
      skewDegrees: skewDegrees,
      confidence: confidence,
    );
  }

  factory QualityReport.fromJson(Map<String, dynamic> json) => QualityReport(
        sharpness: (json['sharpness'] as num?)?.toDouble() ?? 0,
        lighting: (json['lighting'] as num?)?.toDouble() ?? 0,
        corners: (json['corners'] as num?)?.toDouble() ?? 0,
        skew: (json['skew'] as num?)?.toDouble() ?? 0,
        total: (json['total'] as num?)?.toInt() ?? 0,
        laplacianVariance: (json['lapVar'] as num?)?.toDouble() ?? 0,
        relativeBackgroundStdDev: (json['bgStd'] as num?)?.toDouble() ?? 0,
        skewDegrees: (json['skewDeg'] as num?)?.toDouble() ?? 0,
        confidence: (json['confidence'] as num?)?.toDouble() ?? 0,
      );

  final double sharpness;
  final double lighting;
  final double corners;
  final double skew;
  final int total;
  final double laplacianVariance;
  final double relativeBackgroundStdDev;
  final double skewDegrees;
  final double confidence;

  String get grade => QualityScoring.grade(total);

  /// The weakest metric, which is the one the tip is about.
  QualityMetric get weakest {
    final values = {
      QualityMetric.sharpness: sharpness,
      QualityMetric.lighting: lighting,
      QualityMetric.corners: corners,
      QualityMetric.skew: skew,
    };
    return values.entries.reduce((a, b) => a.value <= b.value ? a : b).key;
  }

  /// One actionable suggestion for the weakest metric.
  String get tip => switch (weakest) {
        QualityMetric.sharpness => 'Hold still for a moment longer before capturing.',
        QualityMetric.lighting => 'Move away from hard shadows, or tilt away from the lamp.',
        QualityMetric.corners =>
          'Make sure all four page edges are inside the frame.',
        QualityMetric.skew => 'Hold the phone parallel to the page.',
      };

  /// X-Ray / Quality report rows: label, value, and the metric key.
  List<({String label, double value, QualityMetric metric})> get breakdown => [
        (label: 'Sharpness', value: sharpness, metric: QualityMetric.sharpness),
        (label: 'Lighting', value: lighting, metric: QualityMetric.lighting),
        (label: 'Edge confidence', value: corners, metric: QualityMetric.corners),
        (label: 'Straightness', value: skew, metric: QualityMetric.skew),
      ];

  Map<String, dynamic> toJson() => {
        'sharpness': sharpness.round(),
        'lighting': lighting.round(),
        'corners': corners.round(),
        'skew': skew.round(),
        'total': total,
        'lapVar': laplacianVariance,
        'bgStd': relativeBackgroundStdDev,
        'skewDeg': skewDegrees,
        'confidence': confidence,
      };

  /// XP awarded for this score: 10 base, up to 30 for a perfect scan.
  int get xp => 10 + (total / 5).floor();
}

enum QualityMetric { sharpness, lighting, corners, skew }
