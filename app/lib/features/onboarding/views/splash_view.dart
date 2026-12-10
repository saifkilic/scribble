import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/routes/app_routes.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/services/settings_service.dart';
import '../../../shared/theme/app_colors.dart';
import '../../../shared/theme/app_typography.dart';

/// Brand moment under two seconds, while the app warms up.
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
    Timer(const Duration(milliseconds: 900), _continue);
  }

  void _continue() {
    if (!mounted) return;
    final settings = Get.find<SettingsService>();
    Get.offAllNamed(settings.onboarded ? AppRoutes.start : AppRoutes.onboarding);
  }

  @override
  Widget build(BuildContext context) {
    final col = context.col;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      backgroundColor: col.paper,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Column(
            children: [
              const Spacer(flex: 3),
              _Doodle(size: 104, tint: isDark ? col.ink : null),
              const SizedBox(height: 6),
              Text(
                AppConstants.appName,
                // The only hand-written text in the app.
                style: AppType.hand(72, color: col.ink),
              ),
              // The crimson stroke under the wordmark, drawn as one pen line.
              _WaveUnderline(width: 200, color: col.accent),
              const SizedBox(height: 24),
              Text(
                AppConstants.tagline,
                textAlign: TextAlign.center,
                style: AppType.body(16, color: col.secondary),
              ),
              const Spacer(flex: 4),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.lock_outline, size: 14, color: col.secondary),
                  const SizedBox(width: 6),
                  Text(AppConstants.privacyLine, style: AppType.caption(col.secondary)),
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

/// The doodle mascot from the brand art.
class _Doodle extends StatelessWidget {
  const _Doodle({required this.size, this.tint});

  final double size;

  /// In dark mode the black line art is repainted in the text colour.
  final Color? tint;

  @override
  Widget build(BuildContext context) {
    final image = Image.asset(
      'assets/mascot/doodle.png',
      width: size,
      height: size,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.medium,
    );
    if (tint == null) return image;
    return ColorFiltered(
      colorFilter: ColorFilter.mode(tint!, BlendMode.srcIn),
      child: image,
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
