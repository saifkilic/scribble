import 'package:get/get.dart';

import '../../core/services/app_controller.dart';
import '../../core/services/camera_service.dart';
import '../../core/services/dart_pipeline_service.dart';
import '../../core/services/gamification_service.dart';
import '../../core/services/image_pipeline_service.dart';
import '../../core/services/ocr_service.dart';
import '../../core/services/pdf_service.dart';
import '../../core/services/settings_service.dart';
import '../../core/services/storage_service.dart';

/// Long-lived singletons. Everything else is created lazily by route bindings.
class InitialBinding extends Bindings {
  @override
  void dependencies() {
    Get.put(SettingsService().init(), permanent: true);
    Get.put(GamificationService().init(), permanent: true);
    Get.put(CameraService(), permanent: true);
    Get.put<ImagePipelineService>(DartPipelineService(), permanent: true);
    Get.put(const PdfService(), permanent: true);
    Get.put<OcrService>(const UnavailableOcrService(), permanent: true);
    Get.put(AppController(), permanent: true);
    Get.putAsync<StorageService>(() => StorageService().init(), permanent: true);
  }
}
