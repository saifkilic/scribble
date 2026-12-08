import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:share_plus/share_plus.dart';

import '../../app/routes/app_routes.dart';
import '../../core/models/enums.dart';
import '../../core/models/scan_model.dart';
import '../../core/services/gamification_service.dart';
import '../../core/services/image_pipeline_service.dart';
import '../../core/services/pdf_service.dart';
import '../../core/services/storage_service.dart';
import '../../core/utils/capture_utils.dart';
import '../../core/utils/service_locator.dart';

/// One page of a batch: the capture, and its cleaned result once ready.
class BatchPage {
  BatchPage(this.id, this.source);

  final int id;
  final Uint8List source;
  PipelineResult? result;
  String? error;

  bool get ready => result != null;
  bool get failed => error != null;
  bool get pending => result == null && error == null;
}

/// The live batch: owns its pages for as long as the camera flow is open, so
/// pages added after a review visit are the only ones that get cleaned.
class BatchController extends GetxController {
  final ImagePipelineService _pipeline = Get.find<ImagePipelineService>();
  final ImagePicker _picker = ImagePicker();

  final RxList<BatchPage> pages = <BatchPage>[].obs;
  final RxBool processing = false.obs;
  final RxBool saving = false.obs;
  final RxBool saved = false.obs;
  final RxString status = ''.obs;

  EnhancementMode enhancement = EnhancementMode.document;

  int _nextId = 0;
  bool _draining = false;

  int get readyCount => pages.where((page) => page.ready).length;

  @override
  void onInit() {
    super.onInit();
    final args = Get.arguments;
    if (args is Map) {
      final mode = args['enhancement'];
      if (mode is String) enhancement = EnhancementMode.fromName(mode);
      final incoming = args['pages'];
      if (incoming is List) {
        final sources = [
          for (final entry in incoming)
            if (entry is Uint8List) entry,
        ];
        if (sources.isNotEmpty) addSources(sources);
      }
    }
    if (pages.isEmpty) _updateStatus();
  }

  /// Adds pages and cleans only the new ones; finished pages are left as they
  /// are, so pages already cleaned are never processed twice.
  void addSources(Iterable<Uint8List> sources) {
    final incoming = [for (final source in sources) BatchPage(_nextId++, source)];
    if (incoming.isEmpty) return;
    pages.addAll(incoming);
    _updateStatus();
    unawaited(_drain());
  }

  /// Drops a page from the batch; a page still being cleaned is discarded when
  /// its result arrives.
  void removePage(int index) {
    if (saving.value || index < 0 || index >= pages.length) return;
    pages.removeAt(index);
    _updateStatus();
  }

  /// Gallery import from the review screen appends to the same batch.
  Future<void> addFromGallery() async {
    if (saving.value) return;
    final files = await _picker.pickMultiImage();
    if (files.isEmpty) return;
    final sources = <Uint8List>[];
    for (final file in files) {
      sources.add(await file.readAsBytes());
    }
    addSources(sources);
  }

  Future<void> _drain() async {
    if (_draining) return;
    _draining = true;
    processing.value = true;
    try {
      while (true) {
        BatchPage? next;
        for (final page in pages.toList()) {
          if (page.pending) {
            next = page;
            break;
          }
        }
        if (next == null) break;

        final index = pages.indexOf(next);
        status.value = 'Cleaning page ${index + 1} of ${pages.length}…';
        try {
          final normalized = await normalizeCapture(next.source);
          next.result = await _pipeline.processPage(normalized, mode: enhancement);
        } catch (error) {
          next.error = 'This page could not be cleaned.';
          debugPrint('Cleaning a batch page failed: $error');
        }
        pages.refresh();
      }
    } finally {
      _draining = false;
      processing.value = false;
      _updateStatus();
    }
  }

  void _updateStatus() {
    if (_draining) return;
    if (pages.isEmpty) {
      status.value = 'No pages yet';
      return;
    }
    final ready = readyCount;
    if (ready == pages.length) {
      status.value = pages.length == 1 ? '1 page ready' : 'All ${pages.length} pages ready';
    } else if (ready == 0 && pages.every((page) => page.failed)) {
      status.value = 'No page could be cleaned';
    } else {
      status.value = '$ready of ${pages.length} pages ready';
    }
  }

  /// Saves every cleaned page to the library, builds one PDF, shares it.
  Future<void> save() async {
    if (saving.value || processing.value || saved.value) return;
    final ready = [for (final page in pages) if (page.result != null) page];
    if (ready.isEmpty) return;

    saving.value = true;
    status.value = 'Saving ${ready.length} pages…';
    try {
      final storage = await awaitService<StorageService>();
      final gamification = Get.find<GamificationService>();
      final scans = <ScanModel>[];
      var xp = 0;

      for (final page in ready) {
        scans.add(await storage.saveScan(
          result: page.result!,
          mode: ScanMode.study,
          enhancement: enhancement,
          title: storage.suggestTitle(ScanMode.study, DateTime.now()),
          pageCount: ready.length,
        ));
        final reward = await gamification.recordScan(
          mode: ScanMode.study,
          quality: page.result!.quality,
        );
        xp += reward.xpGained;
      }

      saved.value = true;
      status.value = 'Saved';

      final document = await Get.find<PdfService>().build(scans);
      final file = await storage.writeExport(
        'scribbl_batch_${DateTime.now().millisecondsSinceEpoch}.pdf',
        document,
      );

      Get.snackbar(
        'Saved ${scans.length} pages',
        '+$xp XP · the PDF is ready to share',
        snackPosition: SnackPosition.BOTTOM,
        margin: const EdgeInsets.all(16),
        duration: const Duration(seconds: 3),
      );

      try {
        await SharePlus.instance.share(
          ShareParams(files: [XFile(file.path)], text: 'Scribbl scan'),
        );
      } catch (error) {
        debugPrint('Sharing the PDF failed: $error');
      }
      Get.offAllNamed(AppRoutes.start);
      if (Get.isRegistered<BatchController>()) Get.delete<BatchController>();
    } catch (error) {
      Get.snackbar('Could not save', 'Your pages were not written to the library.');
      status.value = 'Saving failed';
    } finally {
      saving.value = false;
    }
  }
}
