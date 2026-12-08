import 'dart:async';
import 'dart:typed_data';

import 'package:get/get.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/constants/pipeline_params.dart';
import '../../core/services/image_pipeline_service.dart';
import '../../core/services/storage_service.dart';
import '../../core/utils/service_locator.dart';

/// Create mode: a drawing on paper becomes a transparent PNG sticker.
class StickerController extends GetxController {
  final ImagePipelineService _pipeline = Get.find<ImagePipelineService>();

  final RxDouble cutoff = PipelineParams.stickerDefaultCutoff.obs;
  final RxDouble softness = PipelineParams.stickerDefaultSoftness.obs;
  final RxBool processing = true.obs;
  final RxBool saving = false.obs;
  final RxnString error = RxnString();
  final Rxn<StickerResult> result = Rxn<StickerResult>();
  final RxnString savedPath = RxnString();

  Uint8List? _source;
  Timer? _debounce;

  @override
  void onInit() {
    super.onInit();
    final args = Get.arguments;
    if (args is Map) {
      final bytes = args['bytes'];
      if (bytes is Uint8List) _source = bytes;
    }
    if (_source == null) {
      processing.value = false;
      error.value = 'There is no drawing to cut out. Take a photo first.';
      return;
    }
    _generate();
  }

  Future<void> _generate() async {
    final source = _source;
    if (source == null) return;
    processing.value = true;
    error.value = null;
    try {
      result.value = await _pipeline.makeSticker(
        source,
        cutoff: cutoff.value,
        softness: softness.value,
      );
    } catch (failure) {
      error.value = 'That drawing could not be cut out. Try better lighting.';
    } finally {
      processing.value = false;
    }
  }

  void setCutoff(double value) {
    cutoff.value = value;
    _scheduleRecut();
  }

  void setSoftness(double value) {
    softness.value = value;
    _scheduleRecut();
  }

  /// Sliders fire continuously; re-cut once the user pauses.
  void _scheduleRecut() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 260), () {
      if (savedPath.value != null) savedPath.value = null;
      _generate();
    });
  }

  Future<String?> save() async {
    final current = result.value;
    if (current == null || saving.value) return savedPath.value;
    saving.value = true;
    try {
      final storage = await awaitService<StorageService>();
      final file = await storage.saveSticker(current.pngBytes);
      savedPath.value = file.path;
      Get.snackbar('Sticker saved', 'It lives in your Scribbl stickers folder.');
      return file.path;
    } catch (failure) {
      Get.snackbar('Could not save', 'The sticker was not written to storage.');
      return null;
    } finally {
      saving.value = false;
    }
  }

  Future<void> share() async {
    var path = savedPath.value;
    path ??= await save();
    if (path == null) return;
    try {
      await SharePlus.instance.share(
        ShareParams(files: [XFile(path)], text: 'Scribbl sticker'),
      );
    } catch (failure) {
      Get.snackbar('Share failed', 'The sticker could not be shared.');
    }
  }

  @override
  void onClose() {
    _debounce?.cancel();
    super.onClose();
  }
}
