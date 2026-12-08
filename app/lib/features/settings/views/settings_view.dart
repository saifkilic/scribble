import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/routes/app_routes.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/models/enums.dart';
import '../../../shared/theme/app_colors.dart';
import '../../../shared/theme/app_typography.dart';
import '../../../shared/widgets/app_card.dart';
import '../settings_controller.dart';

class SettingsView extends StatelessWidget {
  const SettingsView({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<SettingsController>();
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: Obx(
        () => ListView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
          children: [
            const _SectionLabel('Appearance'),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Theme', style: AppType.label()),
                  const SizedBox(height: 10),
                  SegmentedButton<ThemeMode>(
                    segments: const [
                      ButtonSegment(value: ThemeMode.system, label: Text('System')),
                      ButtonSegment(value: ThemeMode.light, label: Text('Light')),
                      ButtonSegment(value: ThemeMode.dark, label: Text('Chalkboard')),
                    ],
                    selected: {controller.themeMode.value},
                    showSelectedIcon: false,
                    onSelectionChanged: (selection) => controller.setTheme(selection.first),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'The chalkboard theme is the dark palette from the design system.',
                    style: AppType.caption(AppColors.inkSecondary),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            const _SectionLabel('Scanning'),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Opening mode', style: AppType.label()),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final mode in ScanMode.values)
                        PillChip(
                          label: mode.label,
                          active: controller.defaultMode.value == mode,
                          onTap: () => controller.setDefaultMode(mode),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(child: Text('Auto-capture eagerness', style: AppType.label())),
                      Text(
                        '${(controller.autoCaptureSensitivity.value * 100).round()}%',
                        style: AppType.body(13, weight: 600),
                      ),
                    ],
                  ),
                  Slider(
                    value: controller.autoCaptureSensitivity.value.clamp(0.2, 1.0),
                    min: 0.2,
                    max: 1.0,
                    onChanged: controller.setSensitivity,
                  ),
                  Text(
                    'Higher values shoot sooner once the page stops moving.',
                    style: AppType.caption(AppColors.inkSecondary),
                  ),
                  const SizedBox(height: 8),
                  _SwitchRow(
                    label: 'High quality saves',
                    description: 'Keep the 2200 px flattened page instead of the preview size.',
                    value: controller.highQualitySaves.value,
                    onChanged: controller.setHighQualitySaves,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            const _SectionLabel('Feel'),
            AppCard(
              child: _SwitchRow(
                label: 'Haptics',
                description: 'A short tap when the shutter fires.',
                value: controller.haptics.value,
                onChanged: controller.setHaptics,
              ),
            ),
            const SizedBox(height: 18),
            const _SectionLabel('Storage'),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.sd_storage_outlined, size: 18, color: AppColors.berry),
                      const SizedBox(width: 8),
                      Text('Used on this phone', style: AppType.label()),
                      const Spacer(),
                      Text(controller.usageLabel, style: AppType.body(13, weight: 600)),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Scans, boards and stickers live in the app-private folder. Nothing is uploaded.',
                    style: AppType.caption(AppColors.inkSecondary),
                  ),
                  const SizedBox(height: 12),
                  SecondaryButton(
                    label: 'Clear temporary files',
                    icon: Icons.cleaning_services_outlined,
                    onPressed: controller.busy.value ? null : controller.clearTemporaryFiles,
                  ),
                  const SizedBox(height: 10),
                  TextButton.icon(
                    onPressed: controller.busy.value
                        ? null
                        : () => _confirmDelete(context, controller),
                    icon: const Icon(Icons.delete_forever_outlined, color: AppColors.error, size: 18),
                    label: Text(
                      'Delete everything',
                      style: AppType.body(14, color: AppColors.error, weight: 600),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            const _SectionLabel('Privacy'),
            AppCard(
              onTap: () => Get.toNamed(AppRoutes.privacy),
              child: Row(
                children: [
                  const Icon(Icons.lock_outline, color: AppColors.berry, size: 22),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('How Scribbl handles your data', style: AppType.label()),
                        const SizedBox(height: 2),
                        Text(AppConstants.privacyLine, style: AppType.caption(AppColors.inkSecondary)),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right, color: AppColors.inkSecondary),
                ],
              ),
            ),
            const SizedBox(height: 18),
            Center(
              child: Text(
                '${AppConstants.appName} ${AppConstants.version}',
                style: AppType.caption(AppColors.inkSecondary),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context, SettingsController controller) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete everything?'),
        content: const Text(
          'Every scan, whiteboard and sticker is removed from this phone. This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete', style: TextStyle(color: AppColors.error)),
          ),
        ],
      ),
    );
    if (confirmed == true) await controller.deleteEverything();
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(2, 12, 2, 8),
      child: Text(text, style: AppType.display(24)),
    );
  }
}

class _SwitchRow extends StatelessWidget {
  const _SwitchRow({
    required this.label,
    required this.description,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final String description;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: AppType.label()),
              const SizedBox(height: 2),
              Text(description, style: AppType.caption(AppColors.inkSecondary)),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Switch(value: value, onChanged: onChanged),
      ],
    );
  }
}
