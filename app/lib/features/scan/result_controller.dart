import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:share_plus/share_plus.dart';

import '../../app/routes/app_routes.dart';
import '../../core/dip/geometry.dart';
import '../../core/models/enums.dart';
import '../../core/models/scan_model.dart';
import '../../core/services/gamification_service.dart';
import '../../core/services/image_pipeline_service.dart';
import '../../core/services/ocr_service.dart';
import '../../core/services/storage_service.dart';
import '../../core/utils/capture_utils.dart';
import '../../core/utils/service_locator.dart';

/// Owns one capture from arrival to saved scan: normalise, run the pipeline,
/// let the user swap enhancements or corners, then store and score it.
class ResultController extends GetxController {
  final ImagePipelineService _pipeline = Get.find<ImagePipelineService>();

  final RxBool processing = true.obs;
  final Rxn<PipelineResult> result = Rxn<PipelineResult>();
  final RxnString error = RxnString();
  final Rx<ScanMode> mode = ScanMode.study.obs;
  final Rx<EnhancementMode> enhancement = EnhancementMode.document.obs;
  final Rxn<ScanModel> saved = Rxn<ScanModel>();
  final RxBool saving = false.obs;
  final RxString status = 'Flattening the page…'.obs;

  Uint8List? _source;
  Quad? corners;

  @override
  void onInit() {
    super.onInit();
    final args = Get.arguments;
    if (args is Map) {
      final bytes = args['bytes'];
      if (bytes is Uint8List) _source = bytes;
      final modeName = args['mode'];
      if (modeName is String) mode.value = ScanMode.fromName(modeName);
      final enhancementName = args['enhancement'];
      if (enhancementName is String) {
        enhancement.value = EnhancementMode.fromName(enhancementName);
      }
      final flat = args['corners'];
      if (flat is List) {
        corners = Quad.fromFlat([for (final entry in flat) (entry as num).toDouble()]);
      }
    }
    if (_source == null) {
      processing.value = false;
      error.value = 'There is no capture to process. Take a photo first.';
      return;
    }
    _prepare();
  }

  Future<void> _prepare() async {
    processing.value = true;
    status.value = 'Preparing the capture…';
    error.value = null;
    try {
      _source = await normalizeCapture(_source!);
      status.value = 'Finding the page…';
      await process();
    } catch (failure) {
      error.value = 'That image could not be prepared. Try another photo.';
      processing.value = false;
    }
  }

  Future<void> process() async {
    final source = _source;
    if (source == null) return;
    processing.value = true;
    error.value = null;
    try {
      final output = await _pipeline.processPage(
        source,
        mode: enhancement.value,
        corners: corners,
      );
      result.value = output;
      corners ??= output.corners;
    } catch (failure) {
      error.value = 'The page could not be processed. Try re-shooting it.';
    } finally {
      processing.value = false;
    }
  }

  Future<void> setEnhancement(EnhancementMode next) async {
    if (enhancement.value == next || _source == null) return;
    enhancement.value = next;
    status.value = 'Re-processing with ${next.label}…';
    await process();
  }

  Future<void> adjustCorners() async {
    final source = _source;
    if (source == null) return;
    final edited = await Get.toNamed<Quad>(
      AppRoutes.adjust,
      arguments: {'bytes': source, 'corners': corners?.toFlat()},
    );
    if (edited == null) return;
    corners = edited;
    await process();
  }

  void openXRay() {
    final current = result.value;
    if (current == null) return;
    Get.toNamed(AppRoutes.xray, arguments: {'result': current});
  }

  Future<ScanModel?> save({bool silent = false}) async {
    final current = result.value;
    if (current == null) return null;
    if (saved.value != null) return saved.value;
    if (saving.value) return null;
    saving.value = true;
    try {
      final storage = await awaitService<StorageService>();
      final scan = await storage.saveScan(
        result: current,
        mode: mode.value,
        enhancement: enhancement.value,
        title: storage.suggestTitle(mode.value, DateTime.now()),
      );
      saved.value = scan;

      // Text stays optional: without an OCR engine the scan is still valid.
      final ocr = Get.find<OcrService>();
      if (ocr.isAvailable) {
        final text = await ocr.recognize(scan.processedPath);
        if (text.trim().isNotEmpty) {
          saved.value = await storage.attachOcrText(scan.id, text);
        }
      }

      final reward = await Get.find<GamificationService>()
          .recordScan(mode: mode.value, quality: current.quality);
      if (!silent) _celebrate(reward);
      return saved.value;
    } catch (failure) {
      Get.snackbar('Could not save', 'The page was not written to your library.');
      return null;
    } finally {
      saving.value = false;
    }
  }

  Future<void> share() async {
    var scan = saved.value;
    scan ??= await save(silent: true);
    if (scan == null) return;
    try {
      await SharePlus.instance.share(
        ShareParams(files: [XFile(scan.processedPath)], text: scan.displayName),
      );
    } catch (failure) {
      Get.snackbar('Share failed', 'The page could not be shared.');
    }
  }

  void _celebrate(ScanReward reward) {
    final badges = [for (final badge in reward.newBadges) badge.name].join(', ');
    Get.snackbar(
      badges.isEmpty ? 'Saved to your library' : 'Badge unlocked: $badges',
      '+${reward.xpGained} XP · Level ${reward.level}'
      '${reward.streak > 1 ? ' · ${reward.streak}-day streak' : ''}',
      snackPosition: SnackPosition.BOTTOM,
      margin: const EdgeInsets.all(16),
      duration: const Duration(seconds: 3),
    );
  }
}
