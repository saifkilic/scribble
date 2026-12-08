abstract final class AppConstants {
  static const String appName = 'Scribbl';
  static const String tagline = 'Scan it. Clean it. Play with it.';
  static const String privacyLine = 'Private. Offline. Yours.';
  static const String version = '1.0.0';

  /// Design frame from the prompt pack; the layout is built at this width.
  static const double designWidth = 412;
  static const double designHeight = 915;

  static const double sidePadding = 20;
  static const double minTouchTarget = 48;
  static const double radiusCard = 20;
  static const double radiusButton = 16;
  static const double radiusSheet = 28;

  static const int maxPagesPerScan = 50;
  static const int maxBoardSnapshots = 40;

  /// XP needed for consecutive levels (kept simple and predictable).
  static const int xpPerLevel = 500;

  static const String defaultScanNamePrefix = 'Scan';
}

/// Storage keys for GetStorage. Changing one is a data migration.
abstract final class StorageKeys {
  static const String settings = 'settings';
  static const String onboarded = 'onboarded';
  static const String xp = 'xp';
  static const String level = 'level';
  static const String streakDays = 'streak_days';
  static const String lastScanDay = 'last_scan_day';
  static const String unlockedBadges = 'unlocked_badges';
  static const String scanIndex = 'scan_index';
  static const String boardIndex = 'board_index';
  static const String appLockEnabled = 'app_lock_enabled';
}
