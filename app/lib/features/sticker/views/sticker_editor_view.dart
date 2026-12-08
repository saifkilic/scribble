import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../shared/theme/app_colors.dart';
import '../../../shared/theme/app_typography.dart';
import '../../../shared/widgets/app_card.dart';
import '../sticker_controller.dart';

/// Shows the cut-out on a checkerboard so transparency is obvious, with two
/// sliders over the same real parameters the pipeline uses.
class StickerEditorView extends StatelessWidget {
  const StickerEditorView({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<StickerController>();
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          onPressed: () => Get.back(),
          icon: const Icon(Icons.close),
          tooltip: 'Discard',
        ),
        title: const Text('Sticker'),
      ),
      body: Obx(() {
        final error = controller.error.value;
        if (error != null) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: AppCard(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.error_outline, color: AppColors.error, size: 40),
                    const SizedBox(height: 12),
                    Text(error, textAlign: TextAlign.center, style: AppType.body(15)),
                    const SizedBox(height: 16),
                    SecondaryButton(
                      label: 'Back to the camera',
                      icon: Icons.arrow_back,
                      onPressed: () => Get.back(),
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        final result = controller.result.value;
        return Column(
          children: [
            Expanded(
              child: ClipRRect(
                borderRadius: const BorderRadius.vertical(bottom: Radius.circular(24)),
                child: CustomPaint(
                  painter: _CheckerPainter(),
                  child: Center(
                    child: result == null
                        ? const CircularProgressIndicator(color: AppColors.berry)
                        : Padding(
                            padding: const EdgeInsets.all(20),
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                Image.memory(result.pngBytes, fit: BoxFit.contain),
                                if (controller.processing.value)
                                  const SizedBox(
                                    width: 22,
                                    height: 22,
                                    child: CircularProgressIndicator(strokeWidth: 2.2),
                                  ),
                              ],
                            ),
                          ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _SliderRow(
                    label: 'Ink cutoff',
                    value: controller.cutoff.value,
                    min: 0,
                    max: 100,
                    suffix: controller.cutoff.value.round().toString(),
                    onChanged: controller.setCutoff,
                  ),
                  _SliderRow(
                    label: 'Edge softness',
                    value: controller.softness.value,
                    min: 0,
                    max: 100,
                    suffix: controller.softness.value.round().toString(),
                    onChanged: controller.setSoftness,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    result == null
                        ? 'Cutting the drawing out…'
                        : 'Ink covers ${(result.inkRatio * 100).round()}% of the drawing.',
                    style: AppType.caption(AppColors.inkSecondary),
                  ),
                ],
              ),
            ),
            SafeArea(
              minimum: const EdgeInsets.fromLTRB(20, 6, 20, 12),
              child: Row(
                children: [
                  SecondaryButton(
                    label: 'Share',
                    icon: Icons.ios_share,
                    onPressed: result == null ? null : controller.share,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: PrimaryButton(
                      label: controller.savedPath.value == null ? 'Save sticker' : 'Saved',
                      icon: controller.savedPath.value == null ? null : Icons.check,
                      busy: controller.saving.value,
                      onPressed: result == null || controller.savedPath.value != null
                          ? null
                          : () => controller.save(),
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      }),
    );
  }
}

class _SliderRow extends StatelessWidget {
  const _SliderRow({
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.suffix,
    required this.onChanged,
  });

  final String label;
  final double value;
  final double min;
  final double max;
  final String suffix;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: Text(label, style: AppType.label())),
            Text(suffix, style: AppType.body(13, weight: 600)),
          ],
        ),
        Slider(
          value: value.clamp(min, max),
          min: min,
          max: max,
          onChanged: onChanged,
        ),
      ],
    );
  }
}

/// Grey/white checkerboard: the standard "this is transparent" backdrop.
class _CheckerPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    const cell = 16.0;
    final light = Paint()..color = const Color(0xFFF4EFF3);
    final dark = Paint()..color = const Color(0xFFE3DDE6);
    canvas.drawRect(Offset.zero & size, light);
    for (var y = 0.0; y < size.height; y += cell) {
      for (var x = 0.0; x < size.width; x += cell) {
        final odd = ((x / cell).floor() + (y / cell).floor()).isOdd;
        if (odd) canvas.drawRect(Rect.fromLTWH(x, y, cell, cell), dark);
      }
    }
  }

  @override
  bool shouldRepaint(_CheckerPainter oldDelegate) => false;
}
