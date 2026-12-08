import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../core/services/app_controller.dart';
import '../shared/theme/app_theme.dart';
import 'bindings/initial_binding.dart';
import 'routes/app_pages.dart';
import 'routes/app_routes.dart';

class ScribblApp extends StatelessWidget {
  const ScribblApp({super.key});

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      title: 'Scribbl',
      debugShowCheckedModeBanner: false,
      initialBinding: InitialBinding(),
      initialRoute: AppRoutes.splash,
      getPages: AppPages.pages,
      defaultTransition: Transition.fadeIn,
      transitionDuration: const Duration(milliseconds: 240),
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      // Wrapped so the settings screen can change the appearance at runtime.
      builder: (context, child) {
        final appController = Get.isRegistered<AppController>()
            ? Get.find<AppController>()
            : Get.put(AppController(), permanent: true);
        return Obx(
          () => Theme(
            data: switch (appController.themeMode.value) {
              ThemeMode.dark => AppTheme.dark(),
              ThemeMode.light => AppTheme.light(),
              ThemeMode.system => MediaQuery.platformBrightnessOf(context) == Brightness.dark
                  ? AppTheme.dark()
                  : AppTheme.light(),
            },
            child: child ?? const SizedBox.shrink(),
          ),
        );
      },
    );
  }
}
