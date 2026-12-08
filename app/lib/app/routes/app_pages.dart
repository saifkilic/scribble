import 'package:get/get.dart';

import '../../features/board/board_controller.dart';
import '../../features/board/views/board_sessions_view.dart';
import '../../features/board/views/timeline_player_view.dart';
import '../../features/gallery/gallery_controller.dart';
import '../../features/gallery/views/library_view.dart';
import '../../features/gallery/views/scan_detail_view.dart';
import '../../features/gamification/views/badges_view.dart';
import '../../features/onboarding/views/onboarding_view.dart';
import '../../features/onboarding/views/permission_view.dart';
import '../../features/onboarding/views/splash_view.dart';
import '../../features/scan/batch_controller.dart';
import '../../features/scan/scan_controller.dart';
import '../../features/scan/result_controller.dart';
import '../../features/scan/views/adjust_corners_view.dart';
import '../../features/scan/views/batch_review_view.dart';
import '../../features/scan/views/camera_scan_view.dart';
import '../../features/scan/views/result_view.dart';
import '../../features/scan/views/start_view.dart';
import '../../features/settings/settings_controller.dart';
import '../../features/settings/views/privacy_view.dart';
import '../../features/settings/views/settings_view.dart';
import '../../features/sticker/sticker_controller.dart';
import '../../features/sticker/views/sticker_editor_view.dart';
import '../../features/xray/xray_controller.dart';
import '../../features/xray/views/xray_view.dart';
import '../routes/app_routes.dart';

abstract final class AppPages {
  static final List<GetPage<void>> pages = [
    GetPage<void>(
      name: AppRoutes.splash,
      page: () => const SplashView(),
    ),
    GetPage<void>(
      name: AppRoutes.onboarding,
      page: () => const OnboardingView(),
    ),
    GetPage<void>(
      name: AppRoutes.permission,
      page: () => const PermissionView(),
    ),
    GetPage<void>(
      name: AppRoutes.start,
      page: () => const StartView(),
    ),
    GetPage<void>(
      name: AppRoutes.camera,
      page: () => const CameraScanView(),
      binding: BindingsBuilder(() {
        Get.lazyPut(ScanController.new);
      }),
    ),
    GetPage<void>(
      name: AppRoutes.batch,
      page: () => const BatchReviewView(),
      binding: BindingsBuilder(() {
        // The camera owns the batch session; opening review straight on reuses it.
        if (!Get.isRegistered<BatchController>()) Get.lazyPut(BatchController.new);
      }),
    ),
    GetPage<void>(
      name: AppRoutes.adjust,
      page: () => const AdjustCornersView(),
    ),
    GetPage<void>(
      name: AppRoutes.result,
      page: () => const ResultView(),
      binding: BindingsBuilder(() {
        Get.lazyPut(ResultController.new);
      }),
    ),
    GetPage<void>(
      name: AppRoutes.sticker,
      page: () => const StickerEditorView(),
      binding: BindingsBuilder(() {
        Get.lazyPut(StickerController.new);
      }),
    ),
    GetPage<void>(
      name: AppRoutes.boards,
      page: () => const BoardSessionsView(),
      binding: BindingsBuilder(() {
        Get.lazyPut(BoardController.new);
      }),
    ),
    GetPage<void>(
      name: AppRoutes.timeline,
      page: () => const TimelinePlayerView(),
      binding: BindingsBuilder(() {
        Get.lazyPut(BoardController.new);
      }),
    ),
    GetPage<void>(
      name: AppRoutes.library,
      page: () => const LibraryView(),
      binding: BindingsBuilder(() {
        Get.lazyPut(GalleryController.new);
      }),
    ),
    GetPage<void>(
      name: AppRoutes.detail,
      page: () => const ScanDetailView(),
    ),
    GetPage<void>(
      name: AppRoutes.xray,
      page: () => const XRayView(),
      binding: BindingsBuilder(() {
        Get.lazyPut(XRayController.new);
      }),
    ),
    GetPage<void>(
      name: AppRoutes.badges,
      page: () => const BadgesView(),
    ),
    GetPage<void>(
      name: AppRoutes.settings,
      page: () => const SettingsView(),
      binding: BindingsBuilder(() {
        Get.lazyPut(SettingsController.new);
      }),
    ),
    GetPage<void>(
      name: AppRoutes.privacy,
      page: () => const PrivacyView(),
    ),
  ];
}
