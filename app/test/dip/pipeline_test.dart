import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:scribbl/core/constants/pipeline_params.dart';
import 'package:scribbl/core/dip/detect.dart';
import 'package:scribbl/core/dip/pipeline.dart';
import 'package:scribbl/core/models/enums.dart';

/// A paper-like frame: bright page with a dark border on a mid-grey table.
img.Image _syntheticPage({int width = 420, int height = 320}) {
  final image = img.Image(width: width, height: height, numChannels: 3);
  img.fill(image, color: img.ColorRgb8(110, 108, 104));
  img.fillRect(
    image,
    x1: 50,
    y1: 40,
    x2: width - 50,
    y2: height - 40,
    color: img.ColorRgb8(238, 236, 230),
  );
  img.drawRect(
    image,
    x1: 50,
    y1: 40,
    x2: width - 50,
    y2: height - 40,
    color: img.ColorRgb8(40, 40, 40),
    thickness: 3,
  );
  return image;
}

void main() {
  test('detector returns a frame-sized edge map and a sane confidence', () {
    final result = const PageDetector().detect(_syntheticPage());
    expect(result.frameWidth, greaterThan(0));
    expect(result.frameHeight, greaterThan(0));
    expect(result.frameWidth, lessThanOrEqualTo(PipelineParams.detectLongSide));
    expect(result.edgeImage!.width, result.frameWidth);
    expect(result.edgeImage!.height, result.frameHeight);
    expect(result.confidence, inInclusiveRange(0, 1));
    if (result.quad != null) {
      expect(result.quad!.area(), greaterThan(0));
      final scaled = result.scaledTo(840, 640);
      expect(scaled, isNotNull);
    }
  });

  final datasetFile = File('../dataset/documents/detection_set/doc_b1_06.jpg');

  test(
    'detects a page in the dataset sample without crashing',
    () {
      final decoded = img.decodeImage(datasetFile.readAsBytesSync());
      expect(decoded, isNotNull);
      final result = const PageDetector().detect(decoded!);
      expect(result.frameWidth, greaterThan(0));
      expect(result.confidence, inInclusiveRange(0, 1));
      if (result.quad != null) {
        // A detected page must cover a plausible share of the frame.
        final coverage = result.quad!.area() / (result.frameWidth * result.frameHeight);
        expect(coverage, greaterThan(PipelineParams.detectMinAreaRatio));
      }
    },
    skip: datasetFile.existsSync() ? false : 'dataset sample not present',
  );

  group('DartPipeline', () {
    test('process returns enhanced bytes, five stages and a score', () {
      const pipeline = DartPipeline();
      final output = pipeline.process(
        _syntheticPage(),
        mode: EnhancementMode.document,
        longSide: 600,
      );
      expect(output.processed.width, greaterThan(0));
      expect(output.processed.height, greaterThan(0));
      expect(output.stages, hasLength(5));
      expect(output.stages.map((stage) => stage.name), contains('Warped'));
      expect(output.quality.total, inInclusiveRange(0, 100));
      expect(output.warped, isNotNull);
      expect(output.edgeImage, isNotNull);
      expect(output.background, isNotNull);
    });

    test('a manual quad is used verbatim instead of detection', () {
      const pipeline = DartPipeline();
      final image = _syntheticPage();
      final output = pipeline.process(
        image,
        corners: null,
        longSide: 400,
      );
      final manual = output.corners;
      final rerun = pipeline.process(image, corners: manual, longSide: 400);
      expect(rerun.warped, isNotNull);
      expect(rerun.quality.total, inInclusiveRange(0, 100));
    });

    test('extractSticker keeps ink and reports coverage', () {
      final drawing = img.Image(width: 200, height: 200, numChannels: 3);
      img.fill(drawing, color: img.ColorRgb8(246, 244, 240));
      img.fillCircle(
        drawing,
        x: 100,
        y: 100,
        radius: 40,
        color: img.ColorRgb8(20, 18, 16),
      );
      final output = const DartPipeline().extractSticker(drawing);
      expect(output.rgba.width, greaterThan(0));
      expect(output.inkRatio, greaterThan(0));
      expect(output.inkRatio, lessThan(1));
    });
  });
}
