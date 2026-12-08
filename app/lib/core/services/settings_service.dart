import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';

import '../constants/app_constants.dart';
import '../models/enums.dart';

/// Typed settings persisted in GetStorage.
///
/// The controller mirrors these into reactive values; this class stays plain so
/// it can be read from isolates and tests without Flutter.
class SettingsService extends GetxService {
  final GetStorage _box = GetStorage();

  SettingsService init() {
    // Nothing to migrate yet; the getters carry the defaults.
    return this;
  }

  Map<String, dynamic> get _data =>
      (_box.read<Map<String, dynamic>>(StorageKeys.settings)) ?? <String, dynamic>{};

  Future<void> _put(String key, Object? value) async {
    final data = Map<String, dynamic>.of(_data)..[key] = value;
    await _box.write(StorageKeys.settings, data);
  }

  bool get onboarded => _box.read<bool>(StorageKeys.onboarded) ?? false;
  Future<void> setOnboarded() => _box.write(StorageKeys.onboarded, true);

  ScanMode get defaultMode => ScanMode.fromName(_data['defaultMode'] as String? ?? 'study');
  Future<void> setDefaultMode(ScanMode mode) => _put('defaultMode', mode.name);

  /// 0..1, higher captures earlier when corners are steady.
  double get autoCaptureSensitivity => (_data['autoCaptureSensitivity'] as num?)?.toDouble() ?? 0.6;
  Future<void> setAutoCaptureSensitivity(double value) =>
      _put('autoCaptureSensitivity', value.clamp(0.2, 1.0));

  bool get highQualitySaves => _data['highQualitySaves'] as bool? ?? false;
  Future<void> setHighQualitySaves(bool value) => _put('highQualitySaves', value);

  bool get haptics => _data['haptics'] as bool? ?? true;
  Future<void> setHaptics(bool value) => _put('haptics', value);

  bool get sound => _data['sound'] as bool? ?? false;
  Future<void> setSound(bool value) => _put('sound', value);

  bool get appLock => _box.read<bool>(StorageKeys.appLockEnabled) ?? false;
  Future<void> setAppLock(bool value) => _box.write(StorageKeys.appLockEnabled, value);

  int get lockAfterMinutes => (_data['lockAfterMinutes'] as num?)?.toInt() ?? 1;
  Future<void> setLockAfterMinutes(int minutes) => _put('lockAfterMinutes', minutes);

  bool get hideInAppSwitcher => _data['hideInAppSwitcher'] as bool? ?? true;
  Future<void> setHideInAppSwitcher(bool value) => _put('hideInAppSwitcher', value);

  bool get keepXrayImages => _data['keepXrayImages'] as bool? ?? true;
  Future<void> setKeepXrayImages(bool value) => _put('keepXrayImages', value);

  bool get performanceOverlay => _data['performanceOverlay'] as bool? ?? false;
  Future<void> setPerformanceOverlay(bool value) => _put('performanceOverlay', value);

  /// null follows the system.
  bool? get darkMode => _data['darkMode'] as bool?;
  Future<void> setDarkMode(bool? value) => _put('darkMode', value);
}
