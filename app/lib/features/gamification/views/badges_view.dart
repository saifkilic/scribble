import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/services/gamification_service.dart';
import '../../../shared/theme/app_colors.dart';
import '../../../shared/theme/app_typography.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/squig.dart';

/// Level, streak and badges. Purely motivational: it never blocks a scan.
class BadgesView extends StatelessWidget {
  const BadgesView({super.key});

  @override
  Widget build(BuildContext context) {
    final game = Get.find<GamificationService>();
    return Scaffold(
      appBar: AppBar(title: const Text('Progress')),
      body: Obx(() {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        final unlocked = game.badges.where((badge) => badge.isUnlocked).length;
        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
          children: [
            AppCard(
              child: Column(
                children: [
                  Row(
                    children: [
                      Container(
                        width: 64,
                        height: 64,
                        decoration: const BoxDecoration(
                          color: AppColors.berry,
                          shape: BoxShape.circle,
                        ),
                        child: Center(
                          child: Text(
                            '${game.level.value}',
                            style: AppType.number(26, color: Colors.white),
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Level ${game.level.value}', style: AppType.display(28)),
                            const SizedBox(height: 4),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(999),
                              child: LinearProgressIndicator(
                                value: game.levelProgress,
                                minHeight: 8,
                                backgroundColor: isDark ? AppColors.chalkBorder : AppColors.divider,
                                color: AppColors.berry,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              '${game.xpIntoLevel} / ${AppConstants.xpPerLevel} XP to the next level',
                              style: AppType.caption(AppColors.inkSecondary),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      const Icon(Icons.local_fire_department_outlined, size: 18, color: AppColors.berry),
                      const SizedBox(width: 6),
                      Text(
                        game.streak.value <= 1
                            ? 'Scan tomorrow to start a streak'
                            : '${game.streak.value}-day streak',
                        style: AppType.body(13, color: AppColors.inkSecondary),
                      ),
                      const Spacer(),
                      Text('${game.xp.value} XP total', style: AppType.caption(AppColors.inkSecondary)),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Text('Badges', style: AppType.display(26)),
                const Spacer(),
                Text('$unlocked / ${game.badges.length}', style: AppType.caption(AppColors.inkSecondary)),
              ],
            ),
            const SizedBox(height: 8),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 0.92,
              children: [
                for (final badge in game.badges)
                  _BadgeTile(
                    name: badge.name,
                    description: badge.description,
                    unlocked: badge.isUnlocked,
                    progress: game.progressLabel(badge),
                  ),
              ],
            ),
            const SizedBox(height: 18),
            Center(child: Squig(mood: SquigMood.proud, size: 72, color: isDark ? AppColors.chalkText : AppColors.ink)),
          ],
        );
      }),
    );
  }
}

class _BadgeTile extends StatelessWidget {
  const _BadgeTile({
    required this.name,
    required this.description,
    required this.unlocked,
    required this.progress,
  });

  final String name;
  final String description;
  final bool unlocked;
  final String progress;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Opacity(
      opacity: unlocked ? 1 : 0.55,
      child: AppCard(
        padding: const EdgeInsets.all(12),
        color: unlocked
            ? (isDark ? AppColors.chalkCard : Colors.white)
            : (isDark ? AppColors.chalkCard : AppColors.paper),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              unlocked ? Icons.military_tech : Icons.lock_outline,
              color: unlocked ? AppColors.berry : AppColors.inkSecondary,
              size: 24,
            ),
            const SizedBox(height: 8),
            Text(name, style: AppType.label(), maxLines: 1),
            const SizedBox(height: 4),
            Expanded(
              child: Text(
                unlocked ? description : progress,
                style: AppType.caption(AppColors.inkSecondary),
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
