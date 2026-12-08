import 'dart:io';
import 'dart:typed_data';

import 'package:get/get.dart';

import '../../core/models/board_session.dart';
import '../../core/models/enums.dart';
import '../../core/services/gamification_service.dart';
import '../../core/services/image_pipeline_service.dart';
import '../../core/services/storage_service.dart';
import '../../core/utils/service_locator.dart';

/// Whiteboard Mode: named boards, each one an ordered set of flat snapshots.
class BoardController extends GetxController {
  final ImagePipelineService _pipeline = Get.find<ImagePipelineService>();

  final RxBool loading = true.obs;
  final RxBool busy = false.obs;
  final Rxn<BoardSession> active = Rxn<BoardSession>();

  StorageService? _storage;
  Uint8List? pendingCapture;

  static final RxList<BoardSession> _none = <BoardSession>[].obs;

  RxList<BoardSession> get boards => _storage?.boards ?? _none;

  bool get hasPendingCapture => pendingCapture != null;

  @override
  void onInit() {
    super.onInit();
    final args = Get.arguments;
    String? selectId;
    if (args is Map) {
      final capture = args['capture'];
      if (capture is Uint8List) pendingCapture = capture;
      final id = args['sessionId'];
      if (id is String) selectId = id;
    }
    _load(selectId);
  }

  Future<void> _load(String? selectId) async {
    _storage = await awaitService<StorageService>();
    if (selectId != null) active.value = _find(selectId);
    loading.value = false;
  }

  BoardSession? _find(String id) {
    for (final board in boards) {
      if (board.id == id) return board;
    }
    return null;
  }

  void select(BoardSession session) => active.value = session;

  Future<BoardSession?> createBoard(String title) async {
    final storage = await awaitService<StorageService>();
    _storage = storage;
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    final now = DateTime.now();
    final fallback = 'Board, ${now.day} ${months[now.month - 1]}';
    final session = await storage.createBoard(title.trim().isEmpty ? fallback : title.trim());
    active.value = session;
    return session;
  }

  /// Flattens a capture and appends it to [session], recording what changed
  /// since the previous snapshot.
  Future<BoardSession?> addCapture(Uint8List bytes, BoardSession session) async {
    final storage = _storage;
    if (storage == null || busy.value) return null;
    busy.value = true;
    try {
      final flat = await _pipeline.processPage(
        bytes,
        mode: EnhancementMode.whiteboard,
        longSide: 1400,
      );
      final boardView = flat.warpedJpeg ?? flat.processedJpeg;

      BoardDiffResult? diff;
      final previous = session.last;
      if (previous != null) {
        final file = File(previous.imagePath);
        if (await file.exists()) {
          diff = await _pipeline.compareBoards(await file.readAsBytes(), boardView);
        }
      }

      final updated = await storage.appendSnapshot(
        session.id,
        boardView,
        added: diff?.addedRegions ?? 0,
        erased: diff?.erasedRegions ?? 0,
        overlayPng: diff?.overlayPng,
      );
      active.value = updated;
      if (previous == null) {
        await Get.find<GamificationService>().recordBoardSession();
      }
      pendingCapture = null;
      Get.snackbar(
        'Snapshot added',
        previous == null
            ? 'This is the first shot of ${updated.title}.'
            : '${diff?.addedRegions ?? 0} new areas, ${diff?.erasedRegions ?? 0} erased.',
      );
      return updated;
    } catch (failure) {
      Get.snackbar('Snapshot failed', 'That board could not be added.');
      return null;
    } finally {
      busy.value = false;
    }
  }

  void discardPending() => pendingCapture = null;

  Future<void> deleteBoard(String id) async {
    final storage = _storage;
    if (storage == null) return;
    await storage.deleteBoard(id);
    if (active.value?.id == id) active.value = null;
  }
}
