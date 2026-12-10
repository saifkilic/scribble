import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:get/get.dart';
import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';

import '../models/board_session.dart';
import '../models/enums.dart';
import '../models/pipeline_stage.dart';
import '../models/scan_model.dart';
import 'image_pipeline_service.dart';

/// Owns everything that touches the filesystem.
///
/// Layout (app-private, never the public gallery):
/// ```
/// <app documents>/
///   scans/<id>/{original.jpg, processed.jpg, thumb.jpg, stages/*.jpg, meta.json}
///   boards/<id>/shot_<n>.jpg
///   stickers/<id>.png
///   exports/
///   index.json, boards.json
/// ```
class StorageService extends GetxService {
  late final Directory _root;
  final RxList<ScanModel> scans = <ScanModel>[].obs;
  final RxList<BoardSession> boards = <BoardSession>[].obs;

  Future<StorageService> init() async {
    final documents = await getApplicationDocumentsDirectory();
    _root = Directory('${documents.path}/scribbl');
    await _ensure(_root);
    await _ensure(Directory(_scansPath));
    await _ensure(Directory(_boardsPath));
    await _ensure(Directory(_stickersPath));
    await _ensure(Directory(_exportsPath));
    scans.assignAll(await _loadScans());
    boards.assignAll(await _loadBoards());
    return this;
  }

  String get rootPath => _root.path;
  String get _scansPath => '${_root.path}/scans';
  String get _boardsPath => '${_root.path}/boards';
  String get _stickersPath => '${_root.path}/stickers';
  String get _exportsPath => '${_root.path}/exports';
  String get exportsPath => _exportsPath;

  Future<void> _ensure(Directory directory) async {
    if (!await directory.exists()) {
      await directory.create(recursive: true);
    }
  }

  // --- Scans ---------------------------------------------------------------

  /// Persists a processed page and returns the saved model.
  Future<ScanModel> saveScan({
    required PipelineResult result,
    required ScanMode mode,
    EnhancementMode enhancement = EnhancementMode.document,
    String title = '',
    int pageCount = 1,
  }) async {
    final now = DateTime.now();
    final id = 'scan_${now.millisecondsSinceEpoch}';
    final directory = Directory('$_scansPath/$id');
    await _ensure(directory);

    final original = File('${directory.path}/original.jpg');
    final processed = File('${directory.path}/processed.jpg');
    final thumb = File('${directory.path}/thumb.jpg');
    await original.writeAsBytes(result.originalJpeg);
    await processed.writeAsBytes(result.processedJpeg);
    await thumb.writeAsBytes(await Isolate.run(() => _thumbnail(result.processedJpeg)));

    final stageDirectory = Directory('${directory.path}/stages');
    await _ensure(stageDirectory);
    final stages = <PipelineStage>[];
    for (final stage in result.stages) {
      final key = _stageKey(stage.name);
      final bytes = result.stageBytes[key];
      String? path;
      if (bytes != null) {
        path = '${stageDirectory.path}/$key.jpg';
        await File(path).writeAsBytes(bytes);
      }
      stages.add(PipelineStage(
        name: stage.name,
        explanation: stage.explanation,
        technique: stage.technique,
        durationMs: stage.durationMs,
        imagePath: path,
      ));
    }

    final scan = ScanModel(
      id: id,
      createdAt: now,
      mode: mode,
      enhancement: enhancement,
      originalPath: original.path,
      processedPath: processed.path,
      thumbPath: thumb.path,
      title: title,
      quality: result.quality,
      stages: stages,
      corners: result.corners,
      pageCount: pageCount,
    );
    await File('${directory.path}/meta.json').writeAsString(jsonEncode(scan.toJson()));
    scans.insert(0, scan);
    await _persistScans();
    return scan;
  }

  Future<ScanModel> renameScan(String id, String title) async {
    final index = scans.indexWhere((scan) => scan.id == id);
    if (index < 0) throw StateError('Scan $id not found');
    final updated = scans[index].copyWith(title: title);
    scans[index] = updated;
    await _persistScans();
    await File('$_scansPath/$id/meta.json').writeAsString(jsonEncode(updated.toJson()));
    return updated;
  }

  Future<ScanModel> attachOcrText(String id, String text) async {
    final index = scans.indexWhere((scan) => scan.id == id);
    if (index < 0) throw StateError('Scan $id not found');
    final updated = scans[index].copyWith(ocrText: text);
    scans[index] = updated;
    await _persistScans();
    await File('$_scansPath/$id/meta.json').writeAsString(jsonEncode(updated.toJson()));
    return updated;
  }

  Future<void> deleteScan(String id) async {
    scans.removeWhere((scan) => scan.id == id);
    await _persistScans();
    final directory = Directory('$_scansPath/$id');
    if (await directory.exists()) await directory.delete(recursive: true);
  }

  Future<List<ScanModel>> _loadScans() async {
    final file = File('${_root.path}/index.json');
    if (!await file.exists()) return const [];
    try {
      final raw = jsonDecode(await file.readAsString()) as List<dynamic>;
      return [
        for (final entry in raw) ScanModel.fromJson(entry as Map<String, dynamic>),
      ];
    } on FormatException {
      return const [];
    }
  }

  Future<void> _persistScans() async {
    final file = File('${_root.path}/index.json');
    await file.writeAsString(jsonEncode([for (final scan in scans) scan.toJson()]));
  }

  /// Smart default name: "Chem notes, 2 Nov" is the design example; we use the
  /// mode plus the capture date, which is what the PRD asks for (L5).
  String suggestTitle(ScanMode mode, DateTime at) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return '${mode.label} scan, ${at.day} ${months[at.month - 1]}';
  }

  /// Search across titles and OCR text (PRD L2).
  List<ScanModel> search(String query) {
    final normalized = query.trim().toLowerCase();
    if (normalized.isEmpty) return scans;
    return [
      for (final scan in scans)
        if (scan.displayName.toLowerCase().contains(normalized) ||
            scan.ocrText.toLowerCase().contains(normalized))
          scan,
    ];
  }

  // --- Boards --------------------------------------------------------------

  Future<BoardSession> createBoard(String title) async {
    final now = DateTime.now();
    final session = BoardSession(
      id: 'board_${now.millisecondsSinceEpoch}',
      title: title,
      createdAt: now,
    );
    await _ensure(Directory('$_boardsPath/${session.id}'));
    boards.insert(0, session);
    await _persistBoards();
    return session;
  }

  Future<BoardSession> appendSnapshot(
    String sessionId,
    Uint8List warpedJpeg, {
    int added = 0,
    int erased = 0,
    Uint8List? overlayPng,
  }) async {
    final index = boards.indexWhere((session) => session.id == sessionId);
    if (index < 0) throw StateError('Board $sessionId not found');
    final session = boards[index];
    final directory = '$_boardsPath/$sessionId';
    await _ensure(Directory(directory));
    final shotNumber = session.snapshots.length;
    final imagePath = '$directory/shot_$shotNumber.jpg';
    await File(imagePath).writeAsBytes(warpedJpeg);
    String? diffPath;
    if (overlayPng != null) {
      diffPath = '$directory/diff_$shotNumber.png';
      await File(diffPath).writeAsBytes(overlayPng);
    }
    final snapshot = BoardSnapshot(
      id: '${sessionId}_$shotNumber',
      imagePath: imagePath,
      capturedAt: DateTime.now(),
      addedCount: added,
      erasedCount: erased,
      diffPath: diffPath,
    );
    final updated = session.copyWith(snapshots: [...session.snapshots, snapshot]);
    boards[index] = updated;
    await _persistBoards();
    return updated;
  }

  Future<void> deleteBoard(String id) async {
    boards.removeWhere((session) => session.id == id);
    await _persistBoards();
    final directory = Directory('$_boardsPath/$id');
    if (await directory.exists()) await directory.delete(recursive: true);
  }

  Future<List<BoardSession>> _loadBoards() async {
    final file = File('${_root.path}/boards.json');
    if (!await file.exists()) return const [];
    try {
      final raw = jsonDecode(await file.readAsString()) as List<dynamic>;
      return [
        for (final entry in raw) BoardSession.fromJson(entry as Map<String, dynamic>),
      ];
    } on FormatException {
      return const [];
    }
  }

  Future<void> _persistBoards() async {
    final file = File('${_root.path}/boards.json');
    await file.writeAsString(jsonEncode([for (final board in boards) board.toJson()]));
  }

  // --- Stickers and exports ------------------------------------------------

  Future<File> saveSticker(Uint8List pngBytes) async {
    final file = File('$_stickersPath/sticker_${DateTime.now().millisecondsSinceEpoch}.png');
    await file.writeAsBytes(pngBytes);
    return file;
  }

  Future<File> writeExport(String name, Uint8List bytes) async {
    final file = File('$_exportsPath/$name');
    await file.writeAsBytes(bytes);
    return file;
  }

  /// Removes the temporary exports folder (Settings -> clear temporary files).
  Future<void> clearExports() async {
    final directory = Directory(_exportsPath);
    if (await directory.exists()) {
      await directory.delete(recursive: true);
      await _ensure(directory);
    }
  }

  /// Approximate storage used by the app's private folder.
  Future<int> diskUsageBytes() async {
    var total = 0;
    await for (final entity in _root.list(recursive: true, followLinks: false)) {
      if (entity is File) {
        total += await entity.length();
      }
    }
    return total;
  }

  Future<void> deleteEverything() async {
    scans.clear();
    boards.clear();
    await _persistScans();
    await _persistBoards();
    if (await _root.exists()) await _root.delete(recursive: true);
    await _ensure(_root);
    await _ensure(Directory(_scansPath));
    await _ensure(Directory(_boardsPath));
    await _ensure(Directory(_stickersPath));
    await _ensure(Directory(_exportsPath));
  }

  String _stageKey(String stageName) => switch (stageName) {
        'Edges' => 'edges',
        'Corners' => 'corners',
        'Warped' => 'warped',
        'Shadow map' => 'shadow_map',
        _ => 'final',
      };
}

/// Decodes, shrinks and re-encodes one page as a grid thumbnail.
///
/// Top-level so it can run in a worker isolate: decoding a full page on the UI
/// thread made every save pause the screen.
Uint8List _thumbnail(Uint8List jpegBytes) {
  final decoded = img.decodeImage(jpegBytes);
  if (decoded == null) return jpegBytes;
  final thumb = img.copyResize(
    decoded,
    width: decoded.width >= decoded.height ? 360 : (360 * decoded.width / decoded.height).round(),
  );
  return img.encodeJpg(thumb, quality: 80);
}
