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
    // This screen is the first thing every launch shows, for new and returning
    // users alike; it holds long enough to read, then hands over.
    Timer(const Duration(milliseconds: 1400), _continue);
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
              const _WaveUnderline(width: 186, color: AppColors.blush),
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

/// The hand-drawn wavy line under the wordmark in the reference screens.
class _WaveUnderline extends StatelessWidget {
  const _WaveUnderline({required this.width, required this.color});

  final double width;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: 10,
      child: CustomPaint(painter: _WavePainter(color)),
    );
  }
}

class _WavePainter extends CustomPainter {
  _WavePainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    const waves = 3;
    final step = (size.width - 4) / waves;
    final high = size.height * 0.18;
    final low = size.height * 0.82;
    final path = Path()..moveTo(2, low);
    for (var i = 0; i < waves; i++) {
      final start = 2 + step * i;
      path.quadraticBezierTo(start + step * 0.25, high, start + step * 0.5, low);
      path.quadraticBezierTo(start + step * 0.75, high, start + step, low);
    }
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_WavePainter oldDelegate) => oldDelegate.color != color;
}
