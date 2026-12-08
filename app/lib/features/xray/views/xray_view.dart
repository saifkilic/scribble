import 'dart:io';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../shared/theme/app_colors.dart';
import '../../../shared/theme/app_typography.dart';
import '../../../shared/widgets/app_card.dart';
import '../xray_controller.dart';

/// X-Ray Mode: step through the pipeline with the technique named at every stop.
class XRayView extends StatelessWidget {
  const XRayView({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<XRayController>();
    return Scaffold(
      appBar: AppBar(
        title: Obx(
          () => Text('X-Ray · ${controller.title.value}'),
        ),
      ),
      body: Obx(() {
        if (controller.stages.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                'This scan has no stored pipeline steps.',
                textAlign: TextAlign.center,
                style: AppType.body(15, color: AppColors.inkSecondary),
              ),
            ),
          );
        }
        final stage = controller.stages[controller.index.value.clamp(0, controller.stages.length - 1)];
        final quality = controller.quality.value;
        final isDark = Theme.of(context).brightness == Brightness.dark;
        return Column(
          children: [
            Expanded(
              child: Container(
                width: double.infinity,
                color: AppColors.cameraChrome,
                child: Center(child: _StageImage(stage: stage)),
              ),
            ),
            Container(
              decoration: BoxDecoration(
                color: isDark ? AppColors.chalkCard : AppColors.card,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
                border: Border(
                  top: BorderSide(color: isDark ? AppColors.chalkBorder : AppColors.cardBorder),
                ),
              ),
              child: SafeArea(
                top: false,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 10),
                    SizedBox(
                      height: 40,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: controller.stages.length,
                        separatorBuilder: (context, index) => const SizedBox(width: 8),
                        itemBuilder: (context, index) => PillChip(
                          label: controller.stages[index].name,
                          active: controller.index.value == index,
                          onTap: () => controller.select(index),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
                      child: Text(
                        'Step ${controller.index.value + 1} of ${controller.stages.length} · ${stage.name}',
                        style: AppType.display(24),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 6, 20, 0),
                      child: Text(
                        stage.explanation,
                        style: AppType.body(14, color: AppColors.inkSecondary),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                      child: Row(
                        children: [
                          _MetaChip(label: stage.technique),
                          const SizedBox(width: 8),
                          _MetaChip(label: '${stage.durationMs} ms'),
                        ],
                      ),
                    ),
                    if (quality != null) ...[
                      const SizedBox(height: 12),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: AppCard(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                          child: Row(
                            children: [
                              Text('${quality.total}', style: AppType.number(26)),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('Score · ${quality.grade}', style: AppType.label()),
                                    const SizedBox(height: 2),
                                    Text(quality.tip, style: AppType.caption(AppColors.inkSecondary)),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 14),
                  ],
                ),
              ),
            ),
          ],
        );
      }),
    );
  }
}

class _StageImage extends StatelessWidget {
  const _StageImage({required this.stage});

  final XRayStage stage;

  @override
  Widget build(BuildContext context) {
    if (stage.bytes != null) {
      return Padding(
        padding: const EdgeInsets.all(12),
        child: Image.memory(stage.bytes!, fit: BoxFit.contain, gaplessPlayback: true),
      );
    }
    final path = stage.path;
    if (path != null && File(path).existsSync()) {
      return Padding(
        padding: const EdgeInsets.all(12),
        child: Image.file(File(path), fit: BoxFit.contain),
      );
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.layers_clear_outlined, size: 40, color: Colors.white38),
        const SizedBox(height: 10),
        Text('No image stored for this step', style: AppType.caption(Colors.white54)),
      ],
    );
  }
}

class _MetaChip extends StatelessWidget {
  const _MetaChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: isDark ? AppColors.chalkBorder : AppColors.paper,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: AppType.caption(isDark ? AppColors.chalkSecondary : AppColors.inkSecondary),
      ),
    );
  }
}
