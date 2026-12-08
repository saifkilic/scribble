import 'dart:math' as math;
import 'dart:typed_data';

import 'package:image/image.dart' as img;

import '../constants/pipeline_params.dart';
import '../models/enums.dart';
import '../models/pipeline_stage.dart';
import '../models/quality_report.dart';
import 'detect.dart';
import 'geometry.dart';
import 'planes.dart';

/// Everything one page pass produces, including the stage images X-Ray Mode needs.
class ProcessingOutput {
  const ProcessingOutput({
    required this.original,
    required this.processed,
    required this.stages,
    required this.quality,
    this.corners,
    this.background,
    this.edgeImage,
    this.cornerImage,
    this.warped,
  });

  /// Working copy of the capture (capped resolution) for display.
  final img.Image original;

  /// Final enhanced page.
  final img.Image processed;

  final List<PipelineStage> stages;
  final QualityReport quality;

  /// Corners in [original] coordinates, or null when placement was manual/failed.
  final Quad? corners;

  final img.Image? background;
  final img.Image? edgeImage;
  final img.Image? cornerImage;
  final img.Image? warped;

  /// Stage images by key, ready to be written to `stages/` for X-Ray Mode.
  Map<String, img.Image> get stageImages => {
        'edges': ?edgeImage,
        'corners': ?cornerImage,
        'warped': ?warped,
        'shadow_map': ?background,
        'final': processed,
      };
}

/// The pure-Dart reference pipeline.
///
/// Mirrors `prototypes/scribbl_cv/` and the C++ engine function-for-function, so
/// output can be diffed between the three implementations. It runs in a worker
/// isolate; never call it on the UI isolate.
class DartPipeline {
  const DartPipeline();

  static const PageDetector _detector = PageDetector();

  /// Runs detection, warp, shadow removal, enhancement and scoring.
  ProcessingOutput process(
    img.Image source, {
    EnhancementMode mode = EnhancementMode.document,
    Quad? corners,
    int longSide = PipelineParams.warpLongSide,
    PageDetector detector = _detector,
  }) {
    var stageClock = Stopwatch()..start();
    final stages = <PipelineStage>[];
    final working = _capResolution(source, 2400);
    final original = working;

    // 1. Detection ------------------------------------------------------------
    final detection = detector.detect(working);
    final scale = working.width / detection.frameWidth;
    final detected = detection.scaledTo(working.width, working.height);
    final quad = corners ??
        (detected != null && detection.confidence >= PipelineParams.detectMinConfidence
            ? detected
            : null);
    stages.add(PipelineStage(
      name: 'Edges',
      explanation: 'Sharp brightness changes trace the edges of the page.',
      technique: 'Sobel gradient',
      durationMs: stageClock.elapsedMilliseconds,
      imagePath: null,
    ));
    stageClock = Stopwatch()..start();

    // 2. Corners --------------------------------------------------------------
    final cornerQuad = quad ?? _defaultQuad(working.width, working.height);
    final cornerImage = _drawQuadPreview(working, cornerQuad, PipelineParams.stageLongSide);
    stages.add(PipelineStage(
      name: 'Corners',
      explanation: 'Four corners ordered top-left, then clockwise.',
      technique: 'Line intersection',
      durationMs: stageClock.elapsedMilliseconds,
    ));
    stageClock = Stopwatch()..start();

    // 3. Perspective warp -----------------------------------------------------
    final warped = warp(working, cornerQuad, longSide: longSide);
    stages.add(PipelineStage(
      name: 'Warped',
      explanation: 'The page is flattened so parallel edges become parallel.',
      technique: 'Homography + bilinear',
      durationMs: stageClock.elapsedMilliseconds,
    ));
    stageClock = Stopwatch()..start();

    // 4. Shadow removal -------------------------------------------------------
    final warpedLuma = lumaPlane(warped);
    final background = estimateBackground(warpedLuma);
    final backgroundStats = background.stats();
    final relativeStdDev = (backgroundStats['stdDev'] as double) /
        math.max(1.0, backgroundStats['mean'] as double);
    stages.add(PipelineStage(
      name: 'Shadow map',
      explanation: 'A blurred copy of the lighting, divided out of the page.',
      technique: 'Dilate + box blur',
      durationMs: stageClock.elapsedMilliseconds,
    ));
    stageClock = Stopwatch()..start();

    // 5. Enhancement ----------------------------------------------------------
    final processed = enhance(warped, mode: mode, background: background);
    stages.add(PipelineStage(
      name: 'Final',
      explanation: _enhanceExplanation(mode),
      technique: _enhanceTechnique(mode),
      durationMs: stageClock.elapsedMilliseconds,
    ));

    final confidence = detection.quad == null
        ? (corners == null ? 0.0 : 1.0)
        : detection.confidence;
    final quality = QualityReport.fromMetrics(
      laplacianVariance: laplacianVariance(warpedLuma),
      relativeBackgroundStdDev: relativeStdDev,
      confidence: confidence,
      skewDegrees: quadSkewDegrees(cornerQuad),
    );

    // The detection quad was in downscaled space; convert by the luma scale.
    final cornersInOriginal = detection.quad == null
        ? corners
        : _scaleQuad(detection.quad!, scale, scale);

    return ProcessingOutput(
      original: original,
      processed: processed,
      stages: stages,
      quality: quality,
      corners: cornersInOriginal,
      background: planeToImage(background),
      edgeImage: detection.edgeImage,
      cornerImage: cornerImage,
      warped: warped,
    );
  }

  /// Flattens a page so its quad maps to a straight rectangle.
  img.Image warp(img.Image source, Quad quad, {int longSide = PipelineParams.warpLongSide}) {
    final size = warpOutputSize(quad, longSide: longSide);
    final target = Quad([
      const Pt(0, 0),
      Pt(size.width - 1.0, 0),
      Pt(size.width - 1.0, size.height - 1.0),
      Pt(0, size.height - 1.0),
    ]);
    // Map destination -> source so we can sample instead of scatter.
    final inverse = Homography.fromQuads(target, quad);
    final out = img.Image(width: size.width, height: size.height, numChannels: 3);

    final srcData = source.data;
    final dstData = out.data;
    final channels = source.numChannels;
    if (srcData is img.ImageDataUint8 && dstData is img.ImageDataUint8 && channels >= 3) {
      _warpBytes(
        src: srcData.data,
        dst: dstData.data,
        sourceWidth: source.width,
        sourceHeight: source.height,
        channels: channels,
        inverse: inverse,
        width: size.width,
        height: size.height,
      );
      return out;
    }

    // Fallback for exotic channel formats: per-pixel API.
    for (var y = 0; y < size.height; y++) {
      for (var x = 0; x < size.width; x++) {
        final sourcePoint = inverse.transform(Pt(x.toDouble(), y.toDouble()));
        _sampleRgb(source, sourcePoint.x, sourcePoint.y, out, x, y);
      }
    }
    return out;
  }

  /// Bilinear warp straight over the byte buffers.
  ///
  /// The pixel-object API allocates a [Pixel] per access; at 1600 x 951 that was
  /// most of the warp cost. Reading the packed RGB bytes directly cuts it down
  /// and avoids building three full-size float planes just to sample them once.
  void _warpBytes({
    required Uint8List src,
    required Uint8List dst,
    required int sourceWidth,
    required int sourceHeight,
    required int channels,
    required Homography inverse,
    required int width,
    required int height,
  }) {
    final maxX = sourceWidth - 1;
    final maxY = sourceHeight - 1;
    final maxXf = maxX.toDouble();
    final maxYf = maxY.toDouble();
    var dstIndex = 0;
    for (var y = 0; y < height; y++) {
      final yf = y.toDouble();
      for (var x = 0; x < width; x++) {
        final point = inverse.transform(Pt(x.toDouble(), yf));
        final cx = point.x.clamp(0.0, maxXf);
        final cy = point.y.clamp(0.0, maxYf);
        final x0 = cx.floor();
        final y0 = cy.floor();
        final x1 = x0 < maxX ? x0 + 1 : x0;
        final y1 = y0 < maxY ? y0 + 1 : y0;
        final ax = cx - x0;
        final ay = cy - y0;
        final w00 = (1 - ax) * (1 - ay);
        final w10 = ax * (1 - ay);
        final w01 = (1 - ax) * ay;
        final w11 = ax * ay;
        final i00 = (y0 * sourceWidth + x0) * channels;
        final i10 = (y0 * sourceWidth + x1) * channels;
        final i01 = (y1 * sourceWidth + x0) * channels;
        final i11 = (y1 * sourceWidth + x1) * channels;
        dst[dstIndex++] = (src[i00] * w00 + src[i10] * w10 + src[i01] * w01 + src[i11] * w11)
            .round()
            .clamp(0, 255);
        dst[dstIndex++] = (src[i00 + 1] * w00 + src[i10 + 1] * w10 + src[i01 + 1] * w01 + src[i11 + 1] * w11)
            .round()
            .clamp(0, 255);
        dst[dstIndex++] = (src[i00 + 2] * w00 + src[i10 + 2] * w10 + src[i01 + 2] * w01 + src[i11 + 2] * w11)
            .round()
            .clamp(0, 255);
      }
    }
  }

  void _sampleRgb(img.Image source, double sx, double sy, img.Image out, int x, int y) {
    final cx = sx.clamp(0.0, (source.width - 1).toDouble());
    final cy = sy.clamp(0.0, (source.height - 1).toDouble());
    final x0 = cx.floor();
    final y0 = cy.floor();
    final x1 = math.min(x0 + 1, source.width - 1);
    final y1 = math.min(y0 + 1, source.height - 1);
    final ax = cx - x0;
    final ay = cy - y0;
    final p00 = source.getPixel(x0, y0);
    final p10 = source.getPixel(x1, y0);
    final p01 = source.getPixel(x0, y1);
    final p11 = source.getPixel(x1, y1);
    double channel(num c00, num c10, num c01, num c11) {
      final top = c00 * (1 - ax) + c10 * ax;
      final bottom = c01 * (1 - ax) + c11 * ax;
      return top * (1 - ay) + bottom * ay;
    }

    out.setPixelRgb(
      x,
      y,
      channel(p00.r, p10.r, p01.r, p11.r).round().clamp(0, 255),
      channel(p00.g, p10.g, p01.g, p11.g).round().clamp(0, 255),
      channel(p00.b, p10.b, p01.b, p11.b).round().clamp(0, 255),
    );
  }

  /// Background (illumination) estimate: text is dilated away, then blurred.
  Plane estimateBackground(Plane luma) {
    var working = luma;
    for (var i = 0; i < PipelineParams.shadowDilatePasses; i++) {
      working = dilate(working, PipelineParams.shadowDilateRadius);
    }
    return boxBlur(working, PipelineParams.shadowBlurRadius);
  }

  /// Divides the page by its background map and applies the mode's filter.
  img.Image enhance(
    img.Image source, {
    required EnhancementMode mode,
    Plane? background,
  }) {
    final luma = lumaPlane(source);
    final bg = background ?? estimateBackground(luma);
    switch (mode) {
      case EnhancementMode.document:
        final flattened = _divide(luma, bg);
        return planeToImage(
          sauvolaSoft(
            flattened,
            window: PipelineParams.sauvolaWindow,
            k: PipelineParams.sauvolaK,
            band: PipelineParams.sauvolaSoftBand,
            paper: PipelineParams.sauvolaPaperLevel,
            ink: PipelineParams.sauvolaInkLevel,
            toneMix: PipelineParams.sauvolaToneMix,
          ),
        );

      case EnhancementMode.handwriting:
        final flattened = _divide(luma, bg);
        final stretched = contrastStretch(flattened);
        return planeToImage(
          sauvolaSoft(
            stretched,
            window: PipelineParams.sauvolaWindow,
            k: PipelineParams.sauvolaK + 0.08,
            band: PipelineParams.sauvolaSoftBand + 6,
            paper: PipelineParams.sauvolaPaperLevel,
            ink: PipelineParams.sauvolaInkLevel,
            toneMix: PipelineParams.sauvolaToneMix,
          ),
        );

      case EnhancementMode.whiteboard:
        return _whitenBoard(source, bg);

      case EnhancementMode.color:
        final flattened = _divide(luma, bg);
        final boosted = localContrast(
          flattened,
          strength: PipelineParams.claheStrength,
          window: 64,
        );
        final sharpened = unsharpMask(boosted, amount: PipelineParams.unsharpAmount);
        // Apply the luminance change to the colour channels as a ratio.
        return _applyLumaRatio(source, luma, sharpened);
    }
  }

  /// Cuts a drawing out of paper and returns RGBA (1024 px long side).
  StickerOutput extractSticker(
    img.Image source, {
    double cutoff = PipelineParams.stickerDefaultCutoff,
    double softness = PipelineParams.stickerDefaultSoftness,
  }) {
    final working = _capResolution(source, 1600);
    final luma = lumaPlane(working);
    final background = estimateBackground(luma);
    final flattened = _divide(luma, background);
    // Cutoff slider is 0..100 -> luminance threshold 40..190.
    final threshold = 40 + (cutoff.clamp(0, 100) / 100) * 150;

    final mask = Plane(working.width, working.height);
    for (var i = 0; i < flattened.values.length; i++) {
      mask.values[i] = flattened.values[i] < threshold ? 255 : 0;
    }
    // Open then close: removes specks, fills pen gaps.
    var cleaned = dilate(erode(mask, 1), 1);
    cleaned = dilate(erode(cleaned, 1), 1);
    cleaned = _dropSmallComponents(cleaned);

    // Feather the alpha edge.
    final featherRadius =
        math.max(1, (working.width * (softness.clamp(0, 100) / 100) * 0.02).round());
    final alphaPlane = boxBlur(cleaned, featherRadius);

    final bounds = _maskBounds(alphaPlane);
    if (bounds == null) {
      return StickerOutput(
        rgba: img.Image(width: 1, height: 1, numChannels: 4),
        overlay: planeToImage(cleaned),
        inkRatio: 0,
      );
    }
    final pad = (math.max(bounds.width, bounds.height) * PipelineParams.stickerPadding)
        .round()
        .clamp(4, 200);
    final left = math.max(0, bounds.left - pad);
    final top = math.max(0, bounds.top - pad);
    final right = math.min(working.width - 1, bounds.right + pad);
    final bottom = math.min(working.height - 1, bounds.bottom + pad);
    final outWidth = right - left + 1;
    final outHeight = bottom - top + 1;

    final rgba = img.Image(width: outWidth, height: outHeight, numChannels: 4);
    var inkPixels = 0;
    for (var y = 0; y < outHeight; y++) {
      for (var x = 0; x < outWidth; x++) {
        final sourceX = left + x;
        final sourceY = top + y;
        final pixel = working.getPixel(sourceX, sourceY);
        final alpha = alphaPlane.at(sourceX, sourceY).round().clamp(0, 255);
        if (alpha > 24) inkPixels++;
        rgba.setPixelRgba(x, y, pixel.r, pixel.g, pixel.b, alpha);
      }
    }
    return StickerOutput(
      rgba: rgba,
      overlay: planeToImage(cleaned),
      inkRatio: inkPixels / (outWidth * outHeight),
    );
  }

  /// Compares two snapshots that were warped to the same flat board view.
  BoardDiff diffBoards(img.Image base, img.Image next) {
    final width = math.min(base.width, next.width);
    final height = math.min(base.height, next.height);
    final baseImage = _resizeExact(base, width, height);
    final nextImage = _resizeExact(next, width, height);
    final baseFlattened = _divide(lumaPlane(baseImage), estimateBackground(lumaPlane(baseImage)));
    final nextFlattened = _divide(lumaPlane(nextImage), estimateBackground(lumaPlane(nextImage)));

    final added = Plane(width, height);
    final erased = Plane(width, height);
    for (var i = 0; i < baseFlattened.values.length; i++) {
      final delta = baseFlattened.values[i] - nextFlattened.values[i];
      if (delta > PipelineParams.boardDiffThreshold) {
        added.values[i] = 255;
      } else if (-delta > PipelineParams.boardDiffThreshold) {
        erased.values[i] = 255;
      }
    }
    final cleanedAdded = _dropSmallComponents(dilate(erode(added, 1), 1), minRatio: PipelineParams.boardMinRegionRatio);
    final cleanedErased = _dropSmallComponents(dilate(erode(erased, 1), 1), minRatio: PipelineParams.boardMinRegionRatio);

    final overlay = img.Image(width: width, height: height, numChannels: 4);
    var addedPixels = 0;
    var erasedPixels = 0;
    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        final index = y * width + x;
        final isAdded = cleanedAdded.values[index] > 0;
        final isErased = cleanedErased.values[index] > 0;
        if (isAdded) addedPixels++;
        if (isErased) erasedPixels++;
        if (isAdded) {
          overlay.setPixelRgba(x, y, 46, 158, 91, 130);
        } else if (isErased) {
          overlay.setPixelRgba(x, y, 214, 69, 69, 130);
        } else {
          overlay.setPixelRgba(x, y, 0, 0, 0, 0);
        }
      }
    }
    final total = width * height;
    return BoardDiff(
      overlay: overlay,
      addedPixels: addedPixels,
      erasedPixels: erasedPixels,
      changedRatio: (addedPixels + erasedPixels) / total,
      addedRegions: _countRegions(cleanedAdded),
      erasedRegions: _countRegions(cleanedErased),
    );
  }

  // --- helpers -------------------------------------------------------------

  Plane _divide(Plane luma, Plane background) {
    final out = Plane(luma.width, luma.height);
    for (var i = 0; i < luma.values.length; i++) {
      final divisor = math.max(PipelineParams.shadowMinDivisor, background.values[i]);
      out.values[i] = (luma.values[i] / divisor * 255).clamp(0.0, 255.0);
    }
    return out;
  }

  img.Image _whitenBoard(img.Image source, Plane background) {
    final out = img.Image(width: source.width, height: source.height, numChannels: 3);
    for (var y = 0; y < source.height; y++) {
      for (var x = 0; x < source.width; x++) {
        final pixel = source.getPixel(x, y);
        final divisor = math.max(PipelineParams.shadowMinDivisor, background.at(x, y));
        final scale = 255 / divisor;
        // Whiten the board while saturating marker strokes.
        final r = 255 - (255 - (pixel.r * scale).clamp(0, 255)) * 1.45;
        final g = 255 - (255 - (pixel.g * scale).clamp(0, 255)) * 1.45;
        final b = 255 - (255 - (pixel.b * scale).clamp(0, 255)) * 1.45;
        out.setPixelRgb(
          x,
          y,
          r.round().clamp(0, 255),
          g.round().clamp(0, 255),
          b.round().clamp(0, 255),
        );
      }
    }
    return out;
  }

  img.Image _applyLumaRatio(img.Image source, Plane originalLuma, Plane newLuma) {
    final out = img.Image(width: source.width, height: source.height, numChannels: 3);
    for (var y = 0; y < source.height; y++) {
      for (var x = 0; x < source.width; x++) {
        final index = y * source.width + x;
        final pixel = source.getPixel(x, y);
        final ratio = newLuma.values[index] / math.max(1.0, originalLuma.values[index]);
        out.setPixelRgb(
          x,
          y,
          (pixel.r * ratio).round().clamp(0, 255),
          (pixel.g * ratio).round().clamp(0, 255),
          (pixel.b * ratio).round().clamp(0, 255),
        );
      }
    }
    return out;
  }

  Plane _dropSmallComponents(Plane mask, {double minRatio = PipelineParams.stickerMinComponentRatio}) {
    final w = mask.width;
    final h = mask.height;
    final labels = Int32List(w * h);
    final minArea = math.max(6, (w * h * minRatio).round());
    var nextLabel = 0;
    final stack = <int>[];
    for (var start = 0; start < mask.values.length; start++) {
      if (mask.values[start] == 0 || labels[start] != 0) continue;
      nextLabel++;
      labels[start] = nextLabel;
      stack.add(start);
      final pixels = <int>[start];
      while (stack.isNotEmpty) {
        final index = stack.removeLast();
        final x = index % w;
        final y = index ~/ w;
        void consider(int nx, int ny) {
          if (nx < 0 || ny < 0 || nx >= w || ny >= h) return;
          final neighbour = ny * w + nx;
          if (mask.values[neighbour] == 0 || labels[neighbour] != 0) return;
          labels[neighbour] = nextLabel;
          stack.add(neighbour);
          pixels.add(neighbour);
        }

        consider(x - 1, y);
        consider(x + 1, y);
        consider(x, y - 1);
        consider(x, y + 1);
      }
      if (pixels.length < minArea) {
        for (final index in pixels) {
          mask.values[index] = 0;
        }
      }
    }
    return mask;
  }

  int _countRegions(Plane mask) {
    final w = mask.width;
    final h = mask.height;
    final visited = Uint8List(w * h);
    var regions = 0;
    final stack = <int>[];
    for (var start = 0; start < mask.values.length; start++) {
      if (mask.values[start] == 0 || visited[start] == 1) continue;
      regions++;
      visited[start] = 1;
      stack.add(start);
      while (stack.isNotEmpty) {
        final index = stack.removeLast();
        final x = index % w;
        final y = index ~/ w;
        for (final offset in const [[-1, 0], [1, 0], [0, -1], [0, 1]]) {
          final nx = x + offset[0];
          final ny = y + offset[1];
          if (nx < 0 || ny < 0 || nx >= w || ny >= h) continue;
          final neighbour = ny * w + nx;
          if (mask.values[neighbour] == 0 || visited[neighbour] == 1) continue;
          visited[neighbour] = 1;
          stack.add(neighbour);
        }
      }
    }
    return regions;
  }

  ({int left, int top, int right, int bottom, int width, int height})? _maskBounds(Plane mask) {
    var left = mask.width;
    var top = mask.height;
    var right = -1;
    var bottom = -1;
    for (var y = 0; y < mask.height; y++) {
      for (var x = 0; x < mask.width; x++) {
        if (mask.values[y * mask.width + x] < 24) continue;
        if (x < left) left = x;
        if (x > right) right = x;
        if (y < top) top = y;
        if (y > bottom) bottom = y;
      }
    }
    if (right < 0 || bottom < 0) return null;
    return (
      left: left,
      top: top,
      right: right,
      bottom: bottom,
      width: right - left + 1,
      height: bottom - top + 1,
    );
  }

  Quad _defaultQuad(int width, int height) {
    // Inset by 2% so the default warp ignores frame clutter.
    final dx = width * 0.02;
    final dy = height * 0.02;
    return Quad([
      Pt(dx, dy),
      Pt(width - dx, dy),
      Pt(width - dx, height - dy),
      Pt(dx, height - dy),
    ]);
  }

  Quad _scaleQuad(Quad quad, double scaleX, double scaleY) => Quad([
        for (final corner in quad.corners) Pt(corner.x * scaleX, corner.y * scaleY),
      ]);

  /// Draws the corner overlay on a downscaled copy: the stage is only ever
  /// inspected on a phone, and copying a full-page image here was pure cost.
  img.Image _drawQuadPreview(img.Image source, Quad quad, int longSide) {
    final preview = _capResolution(source, longSide);
    final scale = preview.width / source.width;
    final scaled = scale == 1.0
        ? quad
        : Quad([for (final corner in quad.corners) Pt(corner.x * scale, corner.y * scale)]);
    return _drawQuad(preview, scaled);
  }

  img.Image _drawQuad(img.Image source, Quad quad) {
    final image = img.Image.from(source);
    for (var i = 0; i < 4; i++) {
      final from = quad[i];
      final to = quad[(i + 1) % 4];
      _drawLine(image, from, to);
    }
    for (final corner in quad.corners) {
      _drawCircle(image, corner, 5);
    }
    return image;
  }

  void _drawLine(img.Image image, Pt from, Pt to) {
    final steps = math.max(1, (from.distanceTo(to) / 1.5).round());
    for (var i = 0; i <= steps; i++) {
      final t = i / steps;
      final x = (from.x + (to.x - from.x) * t).round();
      final y = (from.y + (to.y - from.y) * t).round();
      for (var dy = -1; dy <= 1; dy++) {
        for (var dx = -1; dx <= 1; dx++) {
          final px = x + dx;
          final py = y + dy;
          if (px < 0 || py < 0 || px >= image.width || py >= image.height) continue;
          image.setPixelRgb(px, py, 255, 107, 44);
        }
      }
    }
  }

  void _drawCircle(img.Image image, Pt center, int radius) {
    for (var y = -radius; y <= radius; y++) {
      for (var x = -radius; x <= radius; x++) {
        if (x * x + y * y > radius * radius) continue;
        final px = center.x.round() + x;
        final py = center.y.round() + y;
        if (px < 0 || py < 0 || px >= image.width || py >= image.height) continue;
        image.setPixelRgb(px, py, 255, 107, 44);
      }
    }
  }

  img.Image _capResolution(img.Image source, int longSide) {
    final longest = math.max(source.width, source.height);
    if (longest <= longSide) return source;
    final scale = longSide / longest;
    return img.copyResize(
      source,
      width: math.max(2, (source.width * scale).round()),
      height: math.max(2, (source.height * scale).round()),
      interpolation: img.Interpolation.linear,
    );
  }

  img.Image _resizeExact(img.Image source, int width, int height) {
    if (source.width == width && source.height == height) return source;
    return img.copyResize(source, width: width, height: height);
  }

  String _enhanceExplanation(EnhancementMode mode) => switch (mode) {
        EnhancementMode.document => 'Paper is pushed to white and ink to black.',
        EnhancementMode.whiteboard => 'Marker colours are saturated and the board whitened.',
        EnhancementMode.handwriting => 'Thin pen strokes survive a local threshold.',
        EnhancementMode.color => 'Local contrast and sharpening keep colour photos clean.',
      };

  String _enhanceTechnique(EnhancementMode mode) => switch (mode) {
        EnhancementMode.document => 'Sauvola threshold',
        EnhancementMode.whiteboard => 'Background division',
        EnhancementMode.handwriting => 'Contrast + Sauvola',
        EnhancementMode.color => 'Unsharp mask',
      };
}

/// The sticker cutout plus the mask used to build it.
class StickerOutput {
  const StickerOutput({
    required this.rgba,
    required this.overlay,
    required this.inkRatio,
  });

  final img.Image rgba;
  final img.Image overlay;
  final double inkRatio;
}

/// Per-snapshot change summary for the Board time machine.
class BoardDiff {
  const BoardDiff({
    required this.overlay,
    required this.addedPixels,
    required this.erasedPixels,
    required this.changedRatio,
    required this.addedRegions,
    required this.erasedRegions,
  });

  final img.Image overlay;
  final int addedPixels;
  final int erasedPixels;
  final double changedRatio;
  final int addedRegions;
  final int erasedRegions;
}
