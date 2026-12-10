import 'dart:typed_data';

import '../dip/geometry.dart';
import '../models/enums.dart';
import '../models/luma_frame.dart';
import '../models/pipeline_stage.dart';
import '../models/quality_report.dart';

/// A processed page, carried as encoded bytes so it can cross isolate boundaries
/// and be cached to disk without re-encoding.
class PipelineResult {
  const PipelineResult({
    required this.originalJpeg,
    required this.processedJpeg,
    required this.quality,
    required this.stages,
    this.corners,
    this.warpedJpeg,
    this.edgeJpeg,
    this.backgroundJpeg,
    this.cornerJpeg,
    this.width = 0,
    this.height = 0,
  });

  final Uint8List originalJpeg;
  final Uint8List processedJpeg;
  final Uint8List? warpedJpeg;
  final Uint8List? edgeJpeg;
  final Uint8List? backgroundJpeg;
  final Uint8List? cornerJpeg;
  final Quad? corners;
  final QualityReport quality;
  final List<PipelineStage> stages;
  final int width;
  final int height;

  /// Stage images keyed by the filename stem used in `scans/<id>/stages/`.
  Map<String, Uint8List> get stageBytes => {
        'edges': ?edgeJpeg,
        'corners': ?cornerJpeg,
        'warped': ?warpedJpeg,
        'shadow_map': ?backgroundJpeg,
        'final': processedJpeg,
      };
}

class StickerResult {
  const StickerResult({required this.pngBytes, required this.inkRatio});

  final Uint8List pngBytes;
  final double inkRatio;
}

class BoardDiffResult {
  const BoardDiffResult({
    required this.overlayPng,
    required this.addedRegions,
    required this.erasedRegions,
    required this.changedRatio,
  });

  final Uint8List overlayPng;
  final int addedRegions;
  final int erasedRegions;
  final double changedRatio;
}

/// A live-preview detection: corners in preview-frame pixels.
class LiveDetection {
  const LiveDetection({
    required this.corners,
    required this.confidence,
    required this.frameWidth,
    required this.frameHeight,
    required this.sharpness,
  });

  const LiveDetection.none()
      : corners = null,
        confidence = 0,
        frameWidth = 0,
        frameHeight = 0,
        sharpness = 0;

  final Quad? corners;
  final double confidence;
  final int frameWidth;
  final int frameHeight;
  final double sharpness;

  bool get found => corners != null && confidence > 0;
}

/// The pipeline boundary. Implementations must never touch Flutter bindings.
abstract interface class ImagePipelineService {
  /// Full-resolution capture -> flat, clean page.
  Future<PipelineResult> processPage(
    Uint8List bytes, {
    EnhancementMode mode = EnhancementMode.document,
    Quad? corners,
    int? longSide,
  });

  /// Drawing on paper -> transparent sticker PNG.
  Future<StickerResult> makeSticker(
    Uint8List bytes, {
    double cutoff,
    double softness,
  });

  /// Two snapshots already warped to a flat board view -> change overlay.
  Future<BoardDiffResult> compareBoards(Uint8List baseBytes, Uint8List nextBytes);

  /// One live-preview frame -> detected corners (fast path, small frames only).
  ///
  /// Takes brightness-only [LumaFrame] data: no JPEG round trip is needed.
  Future<LiveDetection> detectLive(LumaFrame frame);
}
