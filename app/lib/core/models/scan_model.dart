import '../dip/geometry.dart';
import 'enums.dart';
import 'pipeline_stage.dart';
import 'quality_report.dart';

/// One saved scan (a single page, or one page of a multi-page document).
class ScanModel {
  const ScanModel({
    required this.id,
    required this.createdAt,
    required this.mode,
    required this.originalPath,
    required this.processedPath,
    this.enhancement = EnhancementMode.document,
    this.thumbPath,
    this.pageCount = 1,
    this.ocrText = '',
    this.quality,
    this.stages = const [],
    this.corners,
    this.title = '',
  });

  factory ScanModel.fromJson(Map<String, dynamic> json) => ScanModel(
        id: json['id'] as String,
        createdAt: DateTime.parse(json['createdAt'] as String),
        mode: ScanMode.fromName(json['mode'] as String? ?? 'study'),
        enhancement: EnhancementMode.fromName(json['enhancement'] as String? ?? 'document'),
        originalPath: json['originalPath'] as String,
        processedPath: json['processedPath'] as String,
        thumbPath: json['thumbPath'] as String?,
        pageCount: (json['pageCount'] as num?)?.toInt() ?? 1,
        ocrText: json['ocrText'] as String? ?? '',
        quality: json['quality'] == null
            ? null
            : QualityReport.fromJson(json['quality'] as Map<String, dynamic>),
        stages: [
          for (final stage in (json['stages'] as List<dynamic>? ?? const []))
            PipelineStage.fromJson(stage as Map<String, dynamic>),
        ],
        corners: json['corners'] == null
            ? null
            : Quad.fromFlat([for (final value in json['corners'] as List<dynamic>) (value as num).toDouble()]),
        title: json['title'] as String? ?? '',
      );

  final String id;
  final DateTime createdAt;
  final ScanMode mode;
  final EnhancementMode enhancement;
  final String originalPath;
  final String processedPath;
  final String? thumbPath;
  final int pageCount;
  final String ocrText;
  final QualityReport? quality;
  final List<PipelineStage> stages;
  final Quad? corners;
  final String title;

  int get score => quality?.total ?? 0;

  /// "Chem notes, 2 Nov" style default name.
  String get displayName {
    if (title.trim().isNotEmpty) return title.trim();
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return '${mode.label} scan, ${createdAt.day} ${months[createdAt.month - 1]}';
  }

  ScanModel copyWith({
    String? title,
    String? ocrText,
    String? processedPath,
    String? thumbPath,
    EnhancementMode? enhancement,
    QualityReport? quality,
    List<PipelineStage>? stages,
    int? pageCount,
  }) =>
      ScanModel(
        id: id,
        createdAt: createdAt,
        mode: mode,
        originalPath: originalPath,
        processedPath: processedPath ?? this.processedPath,
        enhancement: enhancement ?? this.enhancement,
        thumbPath: thumbPath ?? this.thumbPath,
        pageCount: pageCount ?? this.pageCount,
        ocrText: ocrText ?? this.ocrText,
        quality: quality ?? this.quality,
        stages: stages ?? this.stages,
        corners: corners,
        title: title ?? this.title,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'createdAt': createdAt.toIso8601String(),
        'mode': mode.name,
        'enhancement': enhancement.name,
        'originalPath': originalPath,
        'processedPath': processedPath,
        'thumbPath': thumbPath,
        'pageCount': pageCount,
        'ocrText': ocrText,
        'quality': quality?.toJson(),
        'stages': [for (final stage in stages) stage.toJson()],
        'corners': corners?.toFlat(),
        'title': title,
      };
}
