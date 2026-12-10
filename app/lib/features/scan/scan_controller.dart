import 'dart:async';

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';

import '../../app/routes/app_routes.dart';
import '../../core/constants/pipeline_params.dart';
import '../../core/dip/geometry.dart';
import '../../core/models/enums.dart';
import '../../core/services/camera_service.dart';
import '../../core/services/image_pipeline_service.dart';
import '../../core/services/settings_service.dart';
import '../../core/utils/camera_frame.dart';
import 'batch_controller.dart';

/// Owns the live camera: streams frames, detects the page, decides when the
/// quad is steady enough to auto-capture, and routes the capture into whichever
/// flow the current mode needs.
class ScanController extends GetxController {
  final CameraService _camera = Get.find<CameraService>();
  final ImagePipelineService _pipeline = Get.find<ImagePipelineService>();
  final SettingsService _settings = Get.find<SettingsService>();
  final ImagePicker _picker = ImagePicker();

  final Rx<ScanMode> mode = ScanMode.study.obs;
  final Rx<EnhancementMode> enhancement = EnhancementMode.document.obs;

  /// Batch flow: captures collect in [batch] instead of going straight to
  /// review, and the session survives a visit to the review screen.
  final RxBool batch = false.obs;
  BatchController? _batch;
  int get batchCount => _batch?.pages.length ?? 0;
  final RxBool preparing = true.obs;
  final RxBool capturing = false.obs;
  final RxBool autoCapture = true.obs;
  final Rx<FlashMode> flash = FlashMode.off.obs;
  final Rx<LiveDetection> detection = LiveDetection.none().obs;
  final Rxn<Quad> quad = Rxn<Quad>();
  final RxBool locked = false.obs;
  final RxDouble steadyProgress = 0.0.obs;
  final RxDouble sharpness = 0.0.obs;
  final RxString message = ''.obs;

  Quad? _previous;
  Quad? _smoothed;
  Quad? _capturedQuad;
  bool _awaitPageChange = false;
  int _steadyFrames = 0;
  bool _detecting = false;
  bool _streaming = false;
  DateTime _lastFrameAt = DateTime.fromMillisecondsSinceEpoch(0);
  DateTime _lastAutoAt = DateTime.fromMillisecondsSinceEpoch(0);

  CameraController? get camera => _camera.controller;
  CameraAvailability get availability => _camera.availability.value;

  /// Detection only makes sense for flows that flatten a page.
  bool get _detectable => mode.value != ScanMode.create;

  /// Frames the quad must hold still before auto-capture, from the sensitivity
  /// setting: 0.2 (patient) needs ~16 frames, 1.0 (eager) needs 3.
  int get framesRequired =>
      (PipelineParams.detectStableFrames * (1.45 - _settings.autoCaptureSensitivity))
          .round()
          .clamp(3, 24);

  @override
  void onInit() {
    super.onInit();
    mode.value = _settings.defaultMode;
    final args = Get.arguments;
    if (args is Map && args['batch'] == true) {
      batch.value = true;
      _batch = Get.isRegistered<BatchController>()
          ? Get.find<BatchController>()
          : Get.put(BatchController());
      _batch!.enhancement = enhancement.value;
    }
    _start();
  }

  Future<void> _start() async {
    preparing.value = true;
    final result = await _camera.initialize();
    message.value = _camera.failureMessage.value;
    preparing.value = false;
    if (result == CameraAvailability.ready) await _startStream();
  }

  /// Retry after a permission or hardware failure.
  Future<void> retry() => _start();

  Future<void> _startStream() async {
    final active = _camera.controller;
    if (active == null || !active.value.isInitialized || !_detectable) return;
    if (_streaming) return;
    try {
      await active.startImageStream(_onFrame);
      _streaming = true;
    } on CameraException catch (error) {
      debugPrint('Image stream failed: ${error.code} ${error.description}');
      message.value = 'Live detection is unavailable on this device.';
    }
  }

  Future<void> _stopStream() async {
    final active = _camera.controller;
    if (active == null || !_streaming) return;
    try {
      await active.stopImageStream();
    } on CameraException catch (error) {
      debugPrint('Stopping the stream failed: ${error.code}');
    }
    _streaming = false;
  }

  void _onFrame(CameraImage frame) {
    if (_detecting || !_detectable || capturing.value) return;
    // About eight looks a second is enough to lock onto a page; skipping the
    // frames in between keeps the preview smooth and the phone cool.
    final now = DateTime.now();
    if (now.difference(_lastFrameAt) < const Duration(milliseconds: 110)) return;
    _lastFrameAt = now;
    _detecting = true;
    _detect(frame).whenComplete(() => _detecting = false);
  }

  Future<void> _detect(CameraImage frame) async {
    final small = frameToLuma(frame, targetLongSide: PipelineParams.detectLongSide);
    if (small == null) return;
    try {
      final live = await _pipeline.detectLive(small);
      sharpness.value = live.sharpness;
      // The overlay only redraws when the page really moved.
      final before = detection.value;
      final moved = before.corners == null ||
          live.corners == null ||
          live.corners!.maxCornerDelta(before.corners!) > 0.4;
      if (moved || (live.confidence - before.confidence).abs() > 0.01) {
        detection.value = live;
      }

      final current = live.corners;
      if (current == null || live.confidence < PipelineParams.detectMinConfidence) {
        quad.value = null;
        locked.value = false;
        _steadyFrames = 0;
        _previous = null;
        steadyProgress.value = 0;
        return;
      }

      _smoothed = _previous == null ? current : _smooth(_previous!, current);
      _steadyFrames = _previous != null &&
              current.maxCornerDelta(_previous!) <= PipelineParams.detectStablePixelDelta
          ? _steadyFrames + 1
          : 0;
      _previous = current;

      quad.value = _smoothed;
      locked.value = true;
      steadyProgress.value = (_steadyFrames / framesRequired).clamp(0.0, 1.0);

      // After a batch capture, wait until the page under the lens changes, so
      // auto-capture does not add the same page again and again.
      final stillSamePage = _awaitPageChange &&
          _capturedQuad != null &&
          current.maxCornerDelta(_capturedQuad!) < PipelineParams.detectStablePixelDelta * 3;
      if (!stillSamePage && _awaitPageChange) {
        _awaitPageChange = false;
        _capturedQuad = null;
      }

      if (autoCapture.value &&
          !stillSamePage &&
          _steadyFrames >= framesRequired &&
          DateTime.now().difference(_lastAutoAt) > const Duration(milliseconds: 1600)) {
        unawaited(capture(auto: true));
      }
    } catch (error) {
      debugPrint('Detection failed: $error');
    }
  }

  Quad _smooth(Quad previous, Quad next) {
    const factor = PipelineParams.cornerSmoothing;
    return Quad([
      for (var i = 0; i < 4; i++)
        Pt(
          previous[i].x + (next[i].x - previous[i].x) * (1 - factor),
          previous[i].y + (next[i].y - previous[i].y) * (1 - factor),
        ),
    ]);
  }

  void setEnhancement(EnhancementMode next) {
    enhancement.value = next;
    // Pages already cleaned keep their look; the next ones use this mode.
    _batch?.enhancement = next;
  }

  void setMode(ScanMode next) {
    if (mode.value == next) return;
    mode.value = next;
    quad.value = null;
    locked.value = false;
    _steadyFrames = 0;
    _previous = null;
    _smoothed = null;
    steadyProgress.value = 0;
    if (_detectable) {
      unawaited(_startStream());
    } else {
      unawaited(_stopStream());
    }
  }

  Future<void> cycleFlash() async {
    final next = switch (flash.value) {
      FlashMode.off => FlashMode.auto,
      FlashMode.auto => FlashMode.torch,
      _ => FlashMode.off,
    };
    flash.value = next;
    await _camera.setFlash(next);
  }

  Future<void> capture({bool auto = false}) async {
    if (capturing.value) return;
    final active = _camera.controller;
    if (active == null || !active.value.isInitialized) return;

    capturing.value = true;
    _lastAutoAt = DateTime.now();
    if (_settings.haptics) unawaited(HapticFeedback.mediumImpact());

    Uint8List? bytes;
    try {
      await _stopStream();
      bytes = await _camera.capture();
    } finally {
      capturing.value = false;
    }

    if (bytes == null) {
      Get.snackbar('Capture failed', 'The camera did not return a photo. Try again.');
      await _startStream();
      return;
    }

    // In a batch the page is kept and the camera stays open for the next one.
    if (_batch != null) {
      _batch!.addSources([bytes]);
      _capturedQuad = quad.value;
      _awaitPageChange = _capturedQuad != null;
      _steadyFrames = 0;
      steadyProgress.value = 0;
      if (_camera.isReady) await _startStream();
      return;
    }

    await _openCapture(bytes);
    if (_camera.isReady) await _startStream();
  }

  /// Gallery import goes through the same routing as a capture.
  Future<void> importFromGallery() async {
    final file = await _picker.pickImage(source: ImageSource.gallery);
    if (file == null) return;
    final bytes = await file.readAsBytes();
    if (_batch != null) {
      _batch!.addSources([bytes]);
      return;
    }
    await _openCapture(bytes);
  }

  /// Opens the batch review. The batch itself lives in [BatchController], so
  /// coming back here to shoot more pages keeps the cleaned ones as they are.
  Future<void> reviewBatch() async {
    if (_batch == null || _batch!.pages.isEmpty) return;
    _batch!.enhancement = enhancement.value;
    await _stopStream();
    await Get.toNamed(AppRoutes.batch);
    if (!isClosed && _camera.isReady) await _startStream();
  }

  Future<void> _openCapture(Uint8List bytes) async {
    switch (mode.value) {
      case ScanMode.study:
        await Get.toNamed(
          AppRoutes.result,
          arguments: {
            'bytes': bytes,
            'mode': ScanMode.study.name,
            'enhancement': enhancement.value.name,
          },
        );
      case ScanMode.create:
        await Get.toNamed(AppRoutes.sticker, arguments: {'bytes': bytes});
      case ScanMode.board:
        await Get.toNamed(AppRoutes.boards, arguments: {'capture': bytes});
    }
  }

  @override
  void onClose() {
    unawaited(_stopStream());
    _camera.disposeCamera();
    _batch = null;
    Future.microtask(() {
      if (Get.isRegistered<BatchController>()) Get.delete<BatchController>();
    });
    super.onClose();
  }
}
