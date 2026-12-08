import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

/// Why the camera is (not) usable, so the UI can show the right screen.
enum CameraAvailability { ready, noCamera, permissionDenied, error }

/// Thin wrapper around the `camera` plugin.
///
/// Controllers never import the plugin directly: only one controller may own the
/// camera at a time, and this service enforces that by disposing before init.
class CameraService extends GetxService {
  CameraController? controller;
  CameraDescription? description;
  final Rx<CameraAvailability> availability = CameraAvailability.ready.obs;
  final RxString failureMessage = ''.obs;

  bool get isReady => controller?.value.isInitialized ?? false;

  Future<CameraAvailability> initialize({
    ResolutionPreset resolution = ResolutionPreset.high,
    CameraLensDirection preferred = CameraLensDirection.back,
  }) async {
    await disposeCamera();
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        availability.value = CameraAvailability.noCamera;
        failureMessage.value = 'No camera found on this device.';
        return availability.value;
      }
      final selected = cameras.firstWhere(
        (camera) => camera.lensDirection == preferred,
        orElse: () => cameras.first,
      );
      description = selected;
      final cameraController = CameraController(
        selected,
        resolution,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.yuv420,
      );
      await cameraController.initialize();
      controller = cameraController;
      availability.value = CameraAvailability.ready;
      failureMessage.value = '';
      return availability.value;
    } on CameraException catch (error) {
      debugPrint('Camera init failed: ${error.code} ${error.description}');
      availability.value = error.code == 'CameraAccessDenied'
          ? CameraAvailability.permissionDenied
          : CameraAvailability.error;
      failureMessage.value = error.description ?? 'The camera could not be started.';
      return availability.value;
    } catch (error) {
      debugPrint('Camera init failed: $error');
      availability.value = CameraAvailability.error;
      failureMessage.value = 'The camera could not be started.';
      return availability.value;
    }
  }

  Future<void> disposeCamera() async {
    final existing = controller;
    controller = null;
    if (existing != null) {
      if (existing.value.isStreamingImages) {
        await existing.stopImageStream();
      }
      await existing.dispose();
    }
  }

  /// Takes a full-resolution still, returning its bytes.
  Future<Uint8List?> capture() async {
    final active = controller;
    if (active == null || !active.value.isInitialized) return null;
    try {
      final file = await active.takePicture();
      return await file.readAsBytes();
    } on CameraException catch (error) {
      debugPrint('Capture failed: ${error.code}');
      return null;
    }
  }

  Future<void> setFlash(FlashMode mode) async {
    final active = controller;
    if (active == null || !active.value.isInitialized) return;
    await active.setFlashMode(mode);
  }

  Future<void> setFocus(FocusMode mode) async {
    final active = controller;
    if (active == null || !active.value.isInitialized) return;
    await active.setFocusMode(mode);
  }

  @override
  void onClose() {
    disposeCamera();
    super.onClose();
  }
}
