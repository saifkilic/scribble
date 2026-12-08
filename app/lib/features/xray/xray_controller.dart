import 'dart:typed_data';

import 'package:get/get.dart';

import '../../core/models/quality_report.dart';
import '../../core/models/scan_model.dart';
import '../../core/services/image_pipeline_service.dart';

/// One inspectable step, either held in memory (fresh result) or on disk
/// (saved scan).
class XRayStage {
  const XRayStage({
    required this.name,
    required this.explanation,
    required this.technique,
    required this.durationMs,
    this.bytes,
    this.path,
  });

  final String name;
  final String explanation;
  final String technique;
  final int durationMs;
  final Uint8List? bytes;
  final String? path;

  bool get hasImage => bytes != null || path != null;
}

/// X-Ray Mode: the same page, one pipeline step at a time, with the math named.
class XRayController extends GetxController {
  final RxList<XRayStage> stages = <XRayStage>[].obs;
  final Rxn<QualityReport> quality = Rxn<QualityReport>();
  final RxInt index = 0.obs;
  final RxString title = 'X-Ray'.obs;

  @override
  void onInit() {
    super.onInit();
    final args = Get.arguments;
    if (args is! Map) return;

    final result = args['result'];
    if (result is PipelineResult) {
      quality.value = result.quality;
      final images = result.stageBytes;
      stages.assignAll([
        for (final stage in result.stages)
          XRayStage(
            name: stage.name,
            explanation: stage.explanation,
            technique: stage.technique,
            durationMs: stage.durationMs,
            bytes: images[_stageKey(stage.name)],
          ),
      ]);
      return;
    }

    final scan = args['scan'];
    if (scan is ScanModel) {
      quality.value = scan.quality;
      title.value = scan.displayName;
      stages.assignAll([
        for (final stage in scan.stages)
          XRayStage(
            name: stage.name,
            explanation: stage.explanation,
            technique: stage.technique,
            durationMs: stage.durationMs,
            path: stage.imagePath,
          ),
      ]);
    }
  }

  /// Mirrors the filename stems written by `StorageService`.
  String _stageKey(String name) => switch (name) {
        'Edges' => 'edges',
        'Corners' => 'corners',
        'Warped' => 'warped',
        'Shadow map' => 'shadow_map',
        _ => 'final',
      };

  void select(int next) {
    if (next < 0 || next >= stages.length) return;
    index.value = next;
  }
}
