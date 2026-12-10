import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/models/enums.dart';
import '../../../core/models/quality_report.dart';
import '../../../shared/theme/app_colors.dart';
import '../../../shared/theme/app_typography.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/quality_ring.dart';
import '../../../shared/widgets/swipe_compare.dart';
import '../result_controller.dart';

/// One flattened page: compare, pick an enhancement, check the score, keep it.
class ResultView extends StatelessWidget {
  const ResultView({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<ResultController>();
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          onPressed: () => Get.back(),
          icon: const Icon(Icons.close),
          tooltip: 'Discard',
        ),
        title: const Text('Review'),
        actions: [
          Obx(() {
            final quality = controller.result.value?.quality;
            if (quality == null) return const SizedBox.shrink();
            return Padding(
              padding: const EdgeInsets.only(right: 16),
              child: Center(child: _ScoreChip(quality: quality)),
            );
          }),
        ],
      ),
      body: Obx(() => _body(context, controller)),
      bottomNavigationBar: Obx(() => _actions(controller)),
    );
  }

  Widget _body(BuildContext context, ResultController controller) {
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
                  label: 'Try another photo',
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
    if (result == null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(color: AppColors.berry, strokeWidth: 2.5),
            const SizedBox(height: 16),
            Text(controller.status.value, style: AppType.caption(AppColors.inkSecondary)),
          ],
        ),
      );
    }

    return Stack(
      children: [
        SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SwipeCompare(
                beforeBytes: result.originalJpeg,
                afterBytes: result.processedJpeg,
                beforePageQuad: result.corners,
                beforeLabel: 'Original',
                afterLabel: 'Cleaned',
              ),
              const SizedBox(height: 20),
              Text('Enhancement', style: AppType.display(26)),
              const SizedBox(height: 8),
              SizedBox(
                height: 46,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: EnhancementMode.values.length,
                  separatorBuilder: (context, index) => const SizedBox(width: 8),
                  itemBuilder: (context, index) {
                    final option = EnhancementMode.values[index];
                    return PillChip(
                      label: option.label,
                      active: controller.enhancement.value == option,
                      onTap: () => controller.setEnhancement(option),
                    );
                  },
                ),
              ),
              const SizedBox(height: 20),
              _QualityCard(quality: result.quality),
            ],
          ),
        ),
        if (controller.processing.value)
          Positioned.fill(
            child: ColoredBox(
              color: Colors.black.withValues(alpha: 0.35),
              child: Center(
                child: AppCard(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2.2),
                      ),
                      const SizedBox(width: 12),
                      Text(controller.status.value, style: AppType.caption(AppColors.ink)),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _actions(ResultController controller) {
    final hasResult = controller.result.value != null;
    final saved = controller.saved.value != null;
    return SafeArea(
      minimum: const EdgeInsets.fromLTRB(16, 6, 16, 10),
      child: Row(
        children: [
          _BarAction(
            icon: Icons.crop_free,
            label: 'Adjust',
            onTap: hasResult ? controller.adjustCorners : null,
          ),
          _BarAction(
            icon: Icons.visibility_outlined,
            label: 'X-Ray',
            onTap: hasResult ? controller.openXRay : null,
          ),
          _BarAction(
            icon: Icons.ios_share,
            label: 'Share',
            onTap: hasResult ? controller.share : null,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: PrimaryButton(
              label: saved ? 'Saved' : 'Save',
              icon: saved ? Icons.check : null,
              busy: controller.saving.value,
              onPressed: hasResult && !saved ? () => controller.save() : null,
            ),
          ),
        ],
      ),
    );
  }
}

class _ScoreChip extends StatelessWidget {
  const _ScoreChip({required this.quality});

  final QualityReport quality;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.berrySoft,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        '${quality.total} · ${quality.grade}',
        style: AppType.body(13, color: AppColors.ink, weight: 600),
      ),
    );
  }
}

class _QualityCard extends StatelessWidget {
  const _QualityCard({required this.quality});

  final QualityReport quality;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final secondary = isDark ? AppColors.chalkSecondary : AppColors.inkSecondary;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              QualityRing(score: quality.total),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(quality.grade, style: AppType.display(30)),
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppColors.berrySoft,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        '+${quality.xp} XP',
                        style: AppType.body(12, color: AppColors.ink, weight: 600),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              _QualityStat(label: 'Sharpness', value: quality.sharpness),
              _StatDivider(color: AppColors.divider),
              _QualityStat(label: 'Lighting', value: quality.lighting),
              _StatDivider(color: AppColors.divider),
              _QualityStat(label: 'Edges', value: quality.corners),
            ],
          ),
          const SizedBox(height: 12),
          Text(quality.tip, style: AppType.caption(secondary)),
        ],
      ),
    );
  }
}

class _QualityStat extends StatelessWidget {
  const _QualityStat({required this.label, required this.value});

  final String label;
  final double value;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Expanded(
      child: Column(
        children: [
          Text(label, style: AppType.caption(isDark ? AppColors.chalkSecondary : AppColors.inkSecondary)),
          const SizedBox(height: 3),
          Text('${value.round()}', style: AppType.number(20)),
        ],
      ),
    );
  }
}

class _StatDivider extends StatelessWidget {
  const _StatDivider({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        width: 1,
        height: 30,
        color: color,
      );
}

class _BarAction extends StatelessWidget {
  const _BarAction({required this.icon, required this.label, this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final enabled = onTap != null;
    final color = enabled
        ? (isDark ? AppColors.chalkText : AppColors.ink)
        : (isDark ? AppColors.chalkSecondary : AppColors.inkSecondary.withValues(alpha: 0.4));
    return SizedBox(
      width: 58,
      height: 62,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: isDark ? AppColors.chalkCard : AppColors.card,
                shape: BoxShape.circle,
                border: Border.all(
                  color: isDark ? AppColors.chalkBorder : AppColors.cardBorder,
                ),
              ),
              child: Icon(icon, size: 19, color: color),
            ),
            const SizedBox(height: 4),
            Text(label, style: AppType.caption(color)),
          ],
        ),
      ),
    );
  }
}
