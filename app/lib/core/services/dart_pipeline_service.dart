import 'dart:isolate';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:image/image.dart' as img;

import '../constants/pipeline_params.dart';
import '../dip/detect.dart';
import '../dip/geometry.dart';
import '../dip/pipeline.dart';
import '../models/enums.dart';
import '../models/luma_frame.dart';
import '../models/pipeline_stage.dart';
import '../models/quality_report.dart';
import 'image_pipeline_service.dart';

/// Runs [DartPipeline] in a worker isolate.
///
/// This is the engine that ships until the C++ OpenCV library is built: it is
/// real image processing (detection, homography warp, background division,
/// Sauvola thresholding, sticker cutout, board diff), just slower than native.
class DartPipelineService implements ImagePipelineService {
  DartPipelineService({this.longSide = PipelineParams.warpLongSide});

  final int longSide;

  @override
  Future<PipelineResult> processPage(
    Uint8List bytes, {
    EnhancementMode mode = EnhancementMode.document,
    Quad? corners,
    int? longSide,
  }) async {
    final payload = <String, Object?>{
      'op': 'page',
      'bytes': bytes,
      'mode': mode.name,
      'corners': corners?.toFlat(),
      'longSide': longSide ?? this.longSide,
    };
    final result = await Isolate.run(() => _isolateProcess(payload));
    return PipelineResult(
      originalJpeg: result['original']! as Uint8List,
      processedJpeg: result['processed']! as Uint8List,
      warpedJpeg: result['warped'] as Uint8List?,
      edgeJpeg: result['edges'] as Uint8List?,
      backgroundJpeg: result['background'] as Uint8List?,
      cornerJpeg: result['corners'] as Uint8List?,
      corners: result['quad'] == null ? null : Quad.fromFlat(result['quad']! as List<double>),
      quality: QualityReport.fromJson(result['quality']! as Map<String, dynamic>),
      stages: [
        for (final stage in result['stages']! as List<dynamic>)
          PipelineStage.fromJson(stage as Map<String, dynamic>),
      ],
      width: result['width']! as int,
      height: result['height']! as int,
    );
  }

  @override
  Future<StickerResult> makeSticker(
    Uint8List bytes, {
    double cutoff = PipelineParams.stickerDefaultCutoff,
    double softness = PipelineParams.stickerDefaultSoftness,
  }) async {
    final payload = <String, Object?>{
      'op': 'sticker',
      'bytes': bytes,
      'cutoff': cutoff,
      'softness': softness,
    };
    final result = await Isolate.run(() => _isolateProcess(payload));
    return StickerResult(
      pngBytes: result['sticker']! as Uint8List,
      inkRatio: result['inkRatio']! as double,
    );
  }

  @override
  Future<BoardDiffResult> compareBoards(Uint8List baseBytes, Uint8List nextBytes) async {
    final payload = <String, Object?>{'op': 'board', 'base': baseBytes, 'next': nextBytes};
    final result = await Isolate.run(() => _isolateProcess(payload));
    return BoardDiffResult(
      overlayPng: result['overlay']! as Uint8List,
      addedRegions: result['addedRegions']! as int,
      erasedRegions: result['erasedRegions']! as int,
      changedRatio: result['changedRatio']! as double,
    );
  }

  /// Live detection runs in a worker isolate, so the camera preview and the
  /// rest of the screen keep their frames while a page is found.
  @override
  Future<LiveDetection> detectLive(LumaFrame frame) async {
    if (frame.width < 8 || frame.height < 8) return const LiveDetection.none();
    final payload = <String, Object>{
      'luma': frame.bytes,
      'width': frame.width,
      'height': frame.height,
    };
    return Isolate.run(() => _isolateDetect(payload));
  }
}

/// Brightness-only frame -> corners. Top-level, so it can run in an isolate.
LiveDetection _isolateDetect(Map<String, Object> payload) {
  const detector = PageDetector();
  final width = payload['width']! as int;
  final height = payload['height']! as int;
  final luma = payload['luma']! as Uint8List;
  final image = img.Image.fromBytes(
    width: width,
    height: height,
    bytes: luma.buffer,
    numChannels: 1,
  );
  final detection = detector.detect(image, withEdgePreview: false);
  return LiveDetection(
    corners: detection.quad,
    confidence: detection.confidence,
    frameWidth: detection.frameWidth,
    frameHeight: detection.frameHeight,
    sharpness: detector.frameSharpness(image),
  );
}

/// Encodes an X-Ray stage image at inspection size.
///
/// The stage viewer shows these on a phone; encoding a full 1600 px page six
/// times per pass was a large slice of the per-scan cost for no visible gain.
Uint8List _stageJpeg(img.Image image, {int quality = 80}) {
  final longest = math.max(image.width, image.height);
  final scaled = longest <= PipelineParams.stageLongSide
      ? image
      : img.copyResize(
          image,
          width: math.max(2, (image.width * PipelineParams.stageLongSide / longest).round()),
          height: math.max(2, (image.height * PipelineParams.stageLongSide / longest).round()),
          interpolation: img.Interpolation.linear,
        );
  return img.encodeJpg(scaled, quality: quality);
}

/// Top-level so the closure stays sendable to the worker isolate.
Map<String, Object?> _isolateProcess(Map<String, Object?> payload) {
  const pipeline = DartPipeline();
  final op = payload['op'] as String;

  if (op == 'page') {
    final bytes = payload['bytes']! as Uint8List;
    final image = img.decodeImage(bytes);
    if (image == null) throw const FormatException('Could not decode the captured image');
    if (image.width * image.height > PipelineParams.maxInputPixels) {
      throw const FormatException('Image is larger than the 100 MP safety limit');
    }
    final flat = payload['corners'] as List<double>?;
    final output = pipeline.process(
      image,
      mode: EnhancementMode.fromName(payload['mode']! as String),
      corners: flat == null ? null : Quad.fromFlat(flat),
      longSide: payload['longSide']! as int,
    );
    return <String, Object?>{
      'original': img.encodeJpg(output.original, quality: 88),
      'processed': img.encodeJpg(output.processed, quality: 92),
      'warped': output.warped == null ? null : _stageJpeg(output.warped!),
      'edges': output.edgeImage == null ? null : _stageJpeg(output.edgeImage!),
      'background': output.background == null ? null : _stageJpeg(output.background!),
      'corners': output.cornerImage == null ? null : _stageJpeg(output.cornerImage!),
      'quad': output.corners?.toFlat(),
      'quality': output.quality.toJson(),
      'stages': [for (final stage in output.stages) stage.toJson()],
      'width': output.processed.width,
      'height': output.processed.height,
    };
  }

  if (op == 'sticker') {
    final image = img.decodeImage(payload['bytes']! as Uint8List);
    if (image == null) throw const FormatException('Could not decode the drawing');
    final output = pipeline.extractSticker(
      image,
      cutoff: payload['cutoff']! as double,
      softness: payload['softness']! as double,
    );
    return <String, Object?>{
      'sticker': img.encodePng(output.rgba),
      'inkRatio': output.inkRatio,
    };
  }

  if (op == 'board') {
    final base = img.decodeImage(payload['base']! as Uint8List);
    final next = img.decodeImage(payload['next']! as Uint8List);
    if (base == null || next == null) throw const FormatException('Could not decode board shots');
    final diff = pipeline.diffBoards(base, next);
    return <String, Object?>{
      'overlay': img.encodePng(diff.overlay),
      'addedRegions': diff.addedRegions,
      'erasedRegions': diff.erasedRegions,
      'changedRatio': diff.changedRatio,
    };
  }

  throw ArgumentError('Unknown pipeline op: $op');
}
