import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'settings_service.dart';

/// Small app-wide controller: appearance and first-run state.
class AppController extends GetxController {
  final Rx<ThemeMode> themeMode = ThemeMode.system.obs;

  @override
  void onInit() {
    super.onInit();
    final settings = Get.find<SettingsService>();
    themeMode.value = switch (settings.darkMode) {
      true => ThemeMode.dark,
      false => ThemeMode.light,
      null => ThemeMode.system,
    };
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    themeMode.value = mode;
    final settings = Get.find<SettingsService>();
    await settings.setDarkMode(switch (mode) {
      ThemeMode.dark => true,
      ThemeMode.light => false,
      ThemeMode.system => null,
    });
  }
}
