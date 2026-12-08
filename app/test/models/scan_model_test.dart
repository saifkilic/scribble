import 'package:flutter_test/flutter_test.dart';
import 'package:scribbl/core/dip/geometry.dart';
import 'package:scribbl/core/models/enums.dart';
import 'package:scribbl/core/models/pipeline_stage.dart';
import 'package:scribbl/core/models/quality_report.dart';
import 'package:scribbl/core/models/scan_model.dart';

void main() {
  final scan = ScanModel(
    id: 'scan_1',
    createdAt: DateTime(2026, 11, 2, 14, 30),
    mode: ScanMode.board,
    enhancement: EnhancementMode.whiteboard,
    originalPath: '/tmp/original.jpg',
    processedPath: '/tmp/processed.jpg',
    thumbPath: '/tmp/thumb.jpg',
    title: 'Physics revision',
    ocrText: 'Newton second law',
    corners: Quad(const [Pt(1, 2), Pt(3, 4), Pt(5, 6), Pt(7, 8)]),
    quality: const QualityReport(
      sharpness: 90,
      lighting: 80,
      corners: 70,
      skew: 100,
      total: 84,
      confidence: 0.8,
    ),
    stages: const [
      PipelineStage(
        name: 'Warped',
        explanation: 'Flattened.',
        technique: 'Homography',
        durationMs: 12,
        imagePath: '/tmp/stages/warped.jpg',
      ),
    ],
  );

  group('ScanModel', () {
    test('round-trips through JSON', () {
      final restored = ScanModel.fromJson(scan.toJson());
      expect(restored.id, scan.id);
      expect(restored.createdAt, scan.createdAt);
      expect(restored.mode, ScanMode.board);
      expect(restored.enhancement, EnhancementMode.whiteboard);
      expect(restored.displayName, 'Physics revision');
      expect(restored.score, 84);
      expect(restored.corners?.toFlat(), scan.corners?.toFlat());
      expect(restored.stages.single.technique, 'Homography');
      expect(restored.ocrText, 'Newton second law');
    });

    test('falls back to a dated name when no title is set', () {
      final untitled = ScanModel(
        id: 'scan_2',
        createdAt: DateTime(2026, 11, 2),
        mode: ScanMode.study,
        originalPath: 'a',
        processedPath: 'b',
      );
      expect(untitled.displayName, 'Study scan, 2 Nov');
    });

    test('copyWith keeps the identity of the scan', () {
      final renamed = scan.copyWith(title: 'Waves');
      expect(renamed.id, scan.id);
      expect(renamed.createdAt, scan.createdAt);
      expect(renamed.displayName, 'Waves');
      expect(scan.displayName, 'Physics revision');
    });

    test('a missing quality report still reads back', () {
      final map = scan.toJson()..['quality'] = null;
      final restored = ScanModel.fromJson(map);
      expect(restored.quality, isNull);
      expect(restored.score, 0);
    });
  });

  test('mode names map back safely', () {
    expect(ScanMode.fromName('create'), ScanMode.create);
    expect(ScanMode.fromName('nonsense'), ScanMode.study);
    expect(EnhancementMode.fromName('color'), EnhancementMode.color);
    expect(EnhancementMode.fromName(''), EnhancementMode.document);
  });
}
