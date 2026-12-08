import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/routes/app_routes.dart';
import '../../../core/constants/app_constants.dart';
import '../../../shared/theme/app_colors.dart';
import '../../../shared/theme/app_typography.dart';
import '../../../shared/widgets/app_card.dart';

/// Opens before the camera: pick a single shot or a whole batch first.
class StartView extends StatelessWidget {
  const StartView({super.key});

  void _open({required bool batch}) {
    Get.toNamed(AppRoutes.camera, arguments: {'batch': batch});
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final secondary = isDark ? AppColors.chalkSecondary : AppColors.inkSecondary;
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(AppConstants.appName, style: AppType.display(34)),
                  const Spacer(),
                  IconButton(
                    tooltip: 'Library',
                    onPressed: () => Get.toNamed(AppRoutes.library),
                    icon: const Icon(Icons.photo_library_outlined),
                  ),
                ],
              ),
              const Spacer(),
              Text('How are you scanning?', style: AppType.display(40)),
              const SizedBox(height: 8),
              Text(
                'Single pages keep it quick. Batch lets you shoot a stack and save one PDF.',
                style: AppType.body(15, color: secondary),
              ),
              const SizedBox(height: 24),
              _FlowCard(
                icon: Icons.crop_portrait,
                title: 'Single page',
                blurb: 'One shot, cleaned and saved on its own.',
                onTap: () => _open(batch: false),
              ),
              const SizedBox(height: 12),
              _FlowCard(
                icon: Icons.auto_stories_outlined,
                title: 'Batch pages',
                blurb: 'Shoot page after page, then save one PDF.',
                onTap: () => _open(batch: true),
              ),
              const Spacer(),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.lock_outline, size: 14, color: secondary),
                  const SizedBox(width: 6),
                  Text(AppConstants.privacyLine, style: AppType.caption(secondary)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FlowCard extends StatelessWidget {
  const _FlowCard({
    required this.icon,
    required this.title,
    required this.blurb,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String blurb;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final secondary = isDark ? AppColors.chalkSecondary : AppColors.inkSecondary;
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(18),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: const BoxDecoration(color: AppColors.berrySoft, shape: BoxShape.circle),
            child: Icon(icon, size: 24, color: AppColors.berry),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppType.body(17, weight: 600)),
                const SizedBox(height: 4),
                Text(blurb, style: AppType.caption(secondary)),
              ],
            ),
          ),
          Icon(Icons.chevron_right, color: secondary),
        ],
      ),
    );
  }
}
