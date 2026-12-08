import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/models/enums.dart';
import '../../core/services/app_controller.dart';
import '../../core/services/gamification_service.dart';
import '../../core/services/settings_service.dart';
import '../../core/services/storage_service.dart';
import '../../core/utils/service_locator.dart';

/// Mirrors [SettingsService] into reactive values the settings screen can bind
/// to, and owns the two destructive actions (temp files, delete everything).
class SettingsController extends GetxController {
  final SettingsService settings = Get.find<SettingsService>();
  final AppController app = Get.find<AppController>();

  final Rx<ThemeMode> themeMode = ThemeMode.system.obs;
  final Rx<ScanMode> defaultMode = ScanMode.study.obs;
  final RxDouble autoCaptureSensitivity = 0.6.obs;
  final RxBool highQualitySaves = false.obs;
  final RxBool haptics = true.obs;
  final RxBool busy = false.obs;
  final RxInt usageBytes = 0.obs;

  @override
  void onInit() {
    super.onInit();
    themeMode.value = app.themeMode.value;
    defaultMode.value = settings.defaultMode;
    autoCaptureSensitivity.value = settings.autoCaptureSensitivity;
    highQualitySaves.value = settings.highQualitySaves;
    haptics.value = settings.haptics;
    refreshUsage();
  }

  Future<void> setTheme(ThemeMode mode) async {
    themeMode.value = mode;
    await app.setThemeMode(mode);
  }

  Future<void> setDefaultMode(ScanMode mode) async {
    defaultMode.value = mode;
    await settings.setDefaultMode(mode);
  }

  Future<void> setSensitivity(double value) async {
    autoCaptureSensitivity.value = value;
    await settings.setAutoCaptureSensitivity(value);
  }

  Future<void> setHighQualitySaves(bool value) async {
    highQualitySaves.value = value;
    await settings.setHighQualitySaves(value);
  }

  Future<void> setHaptics(bool value) async {
    haptics.value = value;
    await settings.setHaptics(value);
  }

  Future<void> refreshUsage() async {
    final storage = await awaitService<StorageService>();
    usageBytes.value = await storage.diskUsageBytes();
  }

  Future<void> clearTemporaryFiles() async {
    if (busy.value) return;
    busy.value = true;
    try {
      final storage = await awaitService<StorageService>();
      await storage.clearExports();
      await refreshUsage();
      Get.snackbar('Temporary files cleared', 'Exported PDFs and images are gone.');
    } finally {
      busy.value = false;
    }
  }

  /// Removes scans, boards, stickers and progress. Settings are kept on purpose:
  /// "delete my data" should not silently reset the app's preferences.
  Future<void> deleteEverything() async {
    if (busy.value) return;
    busy.value = true;
    try {
      final storage = await awaitService<StorageService>();
      await storage.deleteEverything();
      await Get.find<GamificationService>().reset();
      await refreshUsage();
      Get.snackbar('Everything deleted', 'Scans, boards, stickers and progress are gone.');
    } finally {
      busy.value = false;
    }
  }

  String get usageLabel {
    final bytes = usageBytes.value;
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(0)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
}
