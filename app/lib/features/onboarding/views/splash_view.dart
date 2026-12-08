import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/routes/app_routes.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/services/settings_service.dart';
import '../../../shared/theme/app_colors.dart';
import '../../../shared/theme/app_typography.dart';
import '../../../shared/widgets/squig.dart';

/// Brand moment under one second, while the app warms up.
class SplashView extends StatefulWidget {
  const SplashView({super.key});

  @override
  State<SplashView> createState() => _SplashViewState();
}

class _SplashViewState extends State<SplashView> {
  @override
  void initState() {
    super.initState();
    // Pre-warm the pipeline isolate while the splash is on screen.
    Timer(const Duration(milliseconds: 900), _continue);
  }

  void _continue() {
    if (!mounted) return;
    final settings = Get.find<SettingsService>();
    Get.offAllNamed(settings.onboarded ? AppRoutes.start : AppRoutes.onboarding);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      backgroundColor: isDark ? AppColors.chalkboard : AppColors.paper,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Column(
            children: [
              const Spacer(flex: 3),
              Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    AppConstants.appName,
                    style: AppType.display(64, color: isDark ? AppColors.chalkText : AppColors.ink),
                  ),
                  Transform.translate(
                    offset: const Offset(-6, -6),
                    child: Squig(
                      mood: SquigMood.happy,
                      size: 62,
                      color: isDark ? AppColors.chalkText : AppColors.ink,
                    ),
                  ),
                ],
              ),
              // The blush stroke under the wordmark, drawn as one pen line.
              Container(
                height: 5,
                width: 176,
                decoration: BoxDecoration(
                  color: AppColors.blush,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              const SizedBox(height: 28),
              Text(
                AppConstants.tagline,
                style: AppType.body(16, color: isDark ? AppColors.chalkSecondary : AppColors.inkSecondary),
              ),
              const Spacer(flex: 4),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.lock_outline,
                    size: 14,
                    color: isDark ? AppColors.chalkSecondary : AppColors.inkSecondary,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    AppConstants.privacyLine,
                    style: AppType.caption(
                      isDark ? AppColors.chalkSecondary : AppColors.inkSecondary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}
