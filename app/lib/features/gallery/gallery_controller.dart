import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../core/models/enums.dart';
import '../../core/models/scan_model.dart';
import '../../core/services/storage_service.dart';
import '../../core/utils/service_locator.dart';

/// Search, filtering and day grouping over the saved scans.
class GalleryController extends GetxController {
  final RxString query = ''.obs;
  final Rxn<ScanMode> filter = Rxn<ScanMode>();
  final RxBool loading = true.obs;

  StorageService? _storage;

  @override
  void onInit() {
    super.onInit();
    _load();
  }

  Future<void> _load() async {
    _storage = await awaitService<StorageService>();
    loading.value = false;
  }

  List<ScanModel> get scans {
    final storage = _storage;
    if (storage == null) return const [];
    final mode = filter.value;
    return [
      for (final scan in storage.search(query.value))
        if (mode == null || scan.mode == mode) scan,
    ];
  }

  /// Oldest day first is reversed so the newest day sits at the top.
  Map<String, List<ScanModel>> get grouped {
    final groups = <String, List<ScanModel>>{};
    final now = DateTime.now();
    for (final scan in scans) {
      final key = _dayLabel(scan.createdAt, now);
      groups.putIfAbsent(key, () => <ScanModel>[]).add(scan);
    }
    return groups;
  }

  String _dayLabel(DateTime date, DateTime now) {
    final day = DateTime(date.year, date.month, date.day);
    final today = DateTime(now.year, now.month, now.day);
    final difference = today.difference(day).inDays;
    if (difference == 0) return 'Today';
    if (difference == 1) return 'Yesterday';
    return DateFormat('EEEE d MMMM').format(date);
  }

  void setQuery(String value) => query.value = value;

  void setFilter(ScanMode? mode) => filter.value = mode;
}
