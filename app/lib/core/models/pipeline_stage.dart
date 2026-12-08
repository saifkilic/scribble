/// One inspectable stage of the pipeline. Powers X-Ray Mode.
class PipelineStage {
  const PipelineStage({
    required this.name,
    required this.explanation,
    required this.technique,
    required this.durationMs,
    this.imagePath,
  });

  factory PipelineStage.fromJson(Map<String, dynamic> json) => PipelineStage(
        name: json['name'] as String? ?? '',
        explanation: json['explanation'] as String? ?? '',
        technique: json['technique'] as String? ?? '',
        durationMs: (json['durationMs'] as num?)?.toInt() ?? 0,
        imagePath: json['imagePath'] as String?,
      );

  final String name;
  final String explanation;
  final String technique;
  final int durationMs;
  final String? imagePath;

  Map<String, dynamic> toJson() => {
        'name': name,
        'explanation': explanation,
        'technique': technique,
        'durationMs': durationMs,
        'imagePath': imagePath,
      };
}
