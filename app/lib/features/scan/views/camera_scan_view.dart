import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/routes/app_routes.dart';
import '../../../core/models/enums.dart';
import '../../../core/services/camera_service.dart';
import '../../../shared/theme/app_colors.dart';
import '../../../shared/theme/app_typography.dart';
import '../../../shared/widgets/app_card.dart';
import '../scan_controller.dart';
import '../widgets/camera_overlay.dart';

/// The capture screen: one camera, three jobs (Study, Create, Board).
class CameraScanView extends StatelessWidget {
  const CameraScanView({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<ScanController>();
    return Scaffold(
      backgroundColor: AppColors.cameraChrome,
      body: SafeArea(
        child: Column(
          children: [
            _TopBar(controller: controller),
            Expanded(child: _Preview(controller: controller)),
            _Controls(controller: controller),
          ],
        ),
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.controller});

  final ScanController controller;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(6, 4, 6, 0),
      child: Row(
        children: [
          _TopIcon(
            icon: Icons.photo_library_outlined,
            tooltip: 'Library',
            onTap: () => Get.toNamed(AppRoutes.library),
          ),
          _TopIcon(
            icon: Icons.dashboard_customize_outlined,
            tooltip: 'Whiteboards',
            onTap: () => Get.toNamed(AppRoutes.boards),
          ),
          const Spacer(),
          Obx(
            () => _TopIcon(
              icon: switch (controller.flash.value) {
                FlashMode.auto => Icons.flash_auto,
                FlashMode.torch => Icons.flash_on,
                _ => Icons.flash_off,
              },
              tooltip: 'Flash',
              onTap: controller.cycleFlash,
            ),
          ),
          _TopIcon(
            icon: Icons.emoji_events_outlined,
            tooltip: 'Badges',
            onTap: () => Get.toNamed(AppRoutes.badges),
          ),
          _TopIcon(
            icon: Icons.settings_outlined,
            tooltip: 'Settings',
            onTap: () => Get.toNamed(AppRoutes.settings),
          ),
        ],
      ),
    );
  }
}

class _TopIcon extends StatelessWidget {
  const _TopIcon({required this.icon, required this.onTap, required this.tooltip});

  final IconData icon;
  final VoidCallback onTap;
  final String tooltip;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: onTap,
      tooltip: tooltip,
      icon: Icon(icon, color: Colors.white, size: 22),
    );
  }
}

class _Preview extends StatelessWidget {
  const _Preview({required this.controller});

  final ScanController controller;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final camera = controller.camera;
      if (controller.preparing.value) {
        return const Center(
          child: CircularProgressIndicator(color: AppColors.cameraShutter, strokeWidth: 2.5),
        );
      }
      if (camera == null || !camera.value.isInitialized) {
        return _CameraProblem(controller: controller);
      }

      final preview = camera.value.previewSize;
      // The plugin reports the preview size in landscape; the phone is upright.
      final width = preview?.height ?? 720;
      final height = preview?.width ?? 1280;
      final live = controller.detection.value;
      final turns = MediaQuery.of(context).orientation == Orientation.portrait ? 1 : 0;

      return ClipRect(
        child: Stack(
          fit: StackFit.expand,
          children: [
            FittedBox(
              fit: BoxFit.cover,
              child: SizedBox(
                width: width,
                height: height,
                child: CameraPreview(camera),
              ),
            ),
            CameraOverlay(
              corners: controller.quad.value,
              frameWidth: live.frameWidth == 0 ? 1 : live.frameWidth,
              frameHeight: live.frameHeight == 0 ? 1 : live.frameHeight,
              locked: controller.locked.value,
              steadyProgress: controller.steadyProgress.value,
              quarterTurns: turns,
            ),
            Positioned(
              top: 12,
              left: 0,
              right: 0,
              child: Center(child: _StatusChip(controller: controller)),
            ),
            if (controller.batch.value && controller.batchCount > 0)
              Positioned(
                top: 12,
                left: 12,
                child: _PagePill(count: controller.batchCount),
              ),
            if (controller.capturing.value)
              Container(
                color: Colors.white.withValues(alpha: 0.08),
                child: const Center(
                  child: CircularProgressIndicator(color: AppColors.cameraShutter),
                ),
              ),
          ],
        ),
      );
    });
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.controller});

  final ScanController controller;

  @override
  Widget build(BuildContext context) {
    final mode = controller.mode.value;
    final label = controller.batch.value
        ? 'Page ${controller.batchCount + 1} · tap the shutter'
        : controller.locked.value
            ? (controller.steadyProgress.value >= 1 ? 'Hold it…' : 'Page locked on')
            : mode == ScanMode.create
                ? 'Fill the frame with your drawing'
                : 'Point at a page or board';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.42),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            controller.locked.value ? Icons.check_circle : Icons.center_focus_weak,
            size: 14,
            color: controller.locked.value ? AppColors.cameraOutline : Colors.white70,
          ),
          const SizedBox(width: 6),
          Text(label, style: AppType.caption(Colors.white)),
        ],
      ),
    );
  }
}

/// How many pages the open batch already holds.
class _PagePill extends StatelessWidget {
  const _PagePill({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.cameraChipActive,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        '$count ${count == 1 ? 'page' : 'pages'}',
        style: AppType.caption(Colors.white),
      ),
    );
  }
}

class _CameraProblem extends StatelessWidget {
  const _CameraProblem({required this.controller});

  final ScanController controller;

  @override
  Widget build(BuildContext context) {
    final denied = controller.availability == CameraAvailability.permissionDenied;
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              denied ? Icons.no_photography_outlined : Icons.videocam_off_outlined,
              size: 56,
              color: Colors.white54,
            ),
            const SizedBox(height: 14),
            Text(
              denied ? 'Camera access is off' : 'The camera did not start',
              style: AppType.body(18, color: Colors.white, weight: 600),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              controller.message.value.isEmpty
                  ? 'You can still import a photo from the gallery.'
                  : controller.message.value,
              style: AppType.body(14, color: Colors.white60),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 18),
            PrimaryButton(
              label: 'Try again',
              icon: Icons.refresh,
              onPressed: controller.retry,
            ),
            const SizedBox(height: 10),
            SecondaryButton(
              label: 'Import a photo',
              icon: Icons.photo_outlined,
              onPressed: controller.importFromGallery,
            ),
          ],
        ),
      ),
    );
  }
}

class _Controls extends StatelessWidget {
  const _Controls({required this.controller});

  final ScanController controller;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [AppColors.cameraChrome, Color(0xFF221A28)],
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Enhancement filters, exactly as on the camera screen in the design.
          // Built eagerly inside the Obx: a lazy list would read the observable
          // after the builder returned, which GetX reports as improper use.
          Obx(() {
            final selected = controller.enhancement.value;
            return SizedBox(
              height: 40,
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final option in EnhancementMode.values)
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: PillChip(
                          label: option.label,
                          active: selected == option,
                          onCamera: true,
                          onTap: () => controller.setEnhancement(option),
                        ),
                      ),
                  ],
                ),
              ),
            );
          }),
          const SizedBox(height: 6),
          // A batch is pages only: Create and Board have their own flow.
          Obx(
            () => controller.batch.value
                ? const SizedBox.shrink()
                : _ModeSwitcher(controller: controller, mode: controller.mode.value),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              const SizedBox(width: 8),
              _RoundAction(
                icon: Icons.photo_library_outlined,
                tooltip: 'Import a photo',
                onTap: controller.importFromGallery,
              ),
              const Spacer(),
              _Shutter(controller: controller),
              const Spacer(),
              Obx(
                () => controller.batch.value
                    ? _RoundAction(
                        icon: Icons.check,
                        tooltip: 'Review batch',
                        highlighted: controller.batchCount > 0,
                        badge: controller.batchCount,
                        onTap: controller.batchCount == 0 ? null : controller.reviewBatch,
                      )
                    : _RoundAction(
                        icon: controller.autoCapture.value
                            ? Icons.motion_photos_on
                            : Icons.motion_photos_off,
                        tooltip: 'Auto-capture',
                        highlighted: controller.autoCapture.value,
                        onTap: () => controller.autoCapture.value = !controller.autoCapture.value,
                      ),
              ),
              const SizedBox(width: 8),
            ],
          ),
        ],
      ),
    );
  }
}

/// "Study | Create | Board" text switcher with an active dot underneath.
class _ModeSwitcher extends StatelessWidget {
  const _ModeSwitcher({required this.controller, required this.mode});

  final ScanController controller;
  final ScanMode mode;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (final option in ScanMode.values)
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => controller.setMode(option),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 4),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    option.label,
                    style: AppType.body(
                      16,
                      color: option == mode ? Colors.white : Colors.white60,
                      weight: option == mode ? 600 : 400,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: option == mode ? AppColors.cameraShutter : Colors.transparent,
                      shape: BoxShape.circle,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _RoundAction extends StatelessWidget {
  const _RoundAction({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.highlighted = false,
    this.badge,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onTap;
  final bool highlighted;
  final int? badge;

  @override
  Widget build(BuildContext context) {
    final circle = InkWell(
      onTap: onTap,
      customBorder: const CircleBorder(),
      child: Container(
        width: 50,
        height: 50,
        decoration: BoxDecoration(
          color: highlighted
              ? AppColors.cameraChipActive
              : Colors.white.withValues(alpha: 0.18),
          shape: BoxShape.circle,
        ),
        child: Icon(icon, size: 22, color: Colors.white),
      ),
    );
    final count = badge ?? 0;
    return Tooltip(
      message: tooltip,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          circle,
          if (count > 0)
            Positioned(
              right: -2,
              top: -2,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '$count',
                  style: AppType.caption(AppColors.berry),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Shutter extends StatelessWidget {
  const _Shutter({required this.controller});

  final ScanController controller;

  @override
  Widget build(BuildContext context) {
    return Obx(
      () => GestureDetector(
        onTap: () => controller.capture(),
        child: Container(
          width: 76,
          height: 76,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 3),
          ),
          padding: const EdgeInsets.all(6),
          child: DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: controller.capturing.value ? Colors.white54 : AppColors.cameraShutter,
            ),
            child: controller.capturing.value
                ? const Padding(
                    padding: EdgeInsets.all(10),
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                  )
                : null,
          ),
        ),
      ),
    );
  }
}
