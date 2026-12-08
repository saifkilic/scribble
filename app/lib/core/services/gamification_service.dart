import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';

import '../constants/app_constants.dart';
import '../models/badge_model.dart';
import '../models/enums.dart';
import '../models/quality_report.dart';

/// Result of recording a scan: XP gained, level, and badges unlocked.
class ScanReward {
  const ScanReward({
    required this.xpGained,
    required this.totalXp,
    required this.level,
    required this.leveledUp,
    required this.newBadges,
    required this.streak,
  });

  final int xpGained;
  final int totalXp;
  final int level;
  final bool leveledUp;
  final List<BadgeModel> newBadges;
  final int streak;
}

/// XP, levels, streaks and badges. Never blocks the scan flow (PRD F5.8).
class GamificationService extends GetxService {
  final GetStorage _box = GetStorage();

  final RxInt xp = 0.obs;
  final RxInt level = 1.obs;
  final RxInt streak = 0.obs;
  final RxList<BadgeModel> badges = <BadgeModel>[].obs;

  int _scans = 0;
  int _doodles = 0;
  int _boards = 0;
  int _shadows = 0;
  int _highScores = 0;

  GamificationService init() {
    xp.value = _box.read<int>(StorageKeys.xp) ?? 0;
    level.value = _box.read<int>(StorageKeys.level) ?? 1;
    streak.value = _box.read<int>(StorageKeys.streakDays) ?? 0;
    _scans = _box.read<int>('count_scans') ?? 0;
    _doodles = _box.read<int>('count_doodles') ?? 0;
    _boards = _box.read<int>('count_boards') ?? 0;
    _shadows = _box.read<int>('count_shadows') ?? 0;
    _highScores = _box.read<int>('count_high_scores') ?? 0;

    final stored = _box.read<List<dynamic>>(StorageKeys.unlockedBadges) ?? const [];
    final unlocked = {
      for (final entry in stored) entry as String,
    };
    badges.assignAll([
      for (final badge in BadgeModel.catalogue)
        unlocked.contains(badge.id) ? badge.copyWith(unlockedAt: DateTime.now()) : badge,
    ]);
    return this;
  }

  /// Fraction towards the next level, 0..1.
  double get levelProgress => (xp.value % AppConstants.xpPerLevel) / AppConstants.xpPerLevel;

  int get xpIntoLevel => xp.value % AppConstants.xpPerLevel;

  /// Awards XP for a scan and returns anything newly unlocked.
  Future<ScanReward> recordScan({
    required ScanMode mode,
    QualityReport? quality,
  }) async {
    final gained = quality?.xp ?? 12;
    final previousLevel = level.value;
    xp.value += gained;
    level.value = 1 + xp.value ~/ AppConstants.xpPerLevel;

    _scans++;
    if (mode == ScanMode.create) _doodles++;
    if (quality != null && quality.total >= 90) _highScores++;
    if (quality != null && quality.lighting >= 60) _shadows++;

    _updateStreak();

    final newBadges = _evaluateBadges();
    await _persist();
    return ScanReward(
      xpGained: gained,
      totalXp: xp.value,
      level: level.value,
      leveledUp: level.value > previousLevel,
      newBadges: newBadges,
      streak: streak.value,
    );
  }

  Future<void> recordBoardSession() async {
    _boards++;
    await _persist();
  }

  void _updateStreak() {
    final today = DateTime.now();
    final todayKey = _dayKey(today);
    final lastKey = _box.read<String>(StorageKeys.lastScanDay);
    if (lastKey == todayKey) return;
    if (lastKey == _dayKey(today.subtract(const Duration(days: 1)))) {
      streak.value++;
    } else {
      streak.value = 1;
    }
    _box.write(StorageKeys.lastScanDay, todayKey);
  }

  String _dayKey(DateTime date) =>
      '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

  List<BadgeModel> _evaluateBadges() {
    final unlocked = <BadgeModel>[];
    for (var i = 0; i < badges.length; i++) {
      final badge = badges[i];
      if (badge.isUnlocked) continue;
      final progress = switch (badge.rule) {
        BadgeRule.firstScan => _scans,
        BadgeRule.tenScans => _scans,
        BadgeRule.tenShadows => _shadows,
        BadgeRule.tenDoodles => _doodles,
        BadgeRule.fiveBoards => _boards,
        BadgeRule.highScore => _highScores,
        BadgeRule.streakWeek => streak.value,
      };
      if (progress >= badge.target) {
        final now = DateTime.now();
        badges[i] = badge.copyWith(unlockedAt: now);
        unlocked.add(badges[i]);
      }
    }
    return unlocked;
  }

  /// Progress for a locked badge, e.g. "7 / 10 scans".
  String progressLabel(BadgeModel badge) {
    final progress = switch (badge.rule) {
      BadgeRule.firstScan || BadgeRule.tenScans => _scans,
      BadgeRule.tenShadows => _shadows,
      BadgeRule.tenDoodles => _doodles,
      BadgeRule.fiveBoards => _boards,
      BadgeRule.highScore => _highScores,
      BadgeRule.streakWeek => streak.value,
    };
    final unit = switch (badge.rule) {
      BadgeRule.tenShadows => 'shadows',
      BadgeRule.tenDoodles => 'stickers',
      BadgeRule.fiveBoards => 'boards',
      BadgeRule.highScore => 'great scans',
      BadgeRule.streakWeek => 'days',
      _ => 'scans',
    };
    return '${progress.clamp(0, badge.target)} / ${badge.target} $unit';
  }

  Future<void> _persist() async {
    await _box.write(StorageKeys.xp, xp.value);
    await _box.write(StorageKeys.level, level.value);
    await _box.write(StorageKeys.streakDays, streak.value);
    await _box.write('count_scans', _scans);
    await _box.write('count_doodles', _doodles);
    await _box.write('count_boards', _boards);
    await _box.write('count_shadows', _shadows);
    await _box.write('count_high_scores', _highScores);
    await _box.write(
      StorageKeys.unlockedBadges,
      [for (final badge in badges) if (badge.isUnlocked) badge.id],
    );
  }

  /// Clears progress only. Settings and the onboarding flag stay, so deleting
  /// data does not silently reset the app's preferences.
  Future<void> reset() async {
    xp.value = 0;
    level.value = 1;
    streak.value = 0;
    _scans = 0;
    _doodles = 0;
    _boards = 0;
    _shadows = 0;
    _highScores = 0;
    badges.assignAll(BadgeModel.catalogue);
    for (final key in const [
      StorageKeys.xp,
      StorageKeys.level,
      StorageKeys.streakDays,
      StorageKeys.lastScanDay,
      StorageKeys.unlockedBadges,
      'count_scans',
      'count_doodles',
      'count_boards',
      'count_shadows',
      'count_high_scores',
    ]) {
      await _box.remove(key);
    }
  }
}
