import 'dart:io';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../../app/routes/app_routes.dart';
import '../../../core/models/enums.dart';
import '../../../core/models/scan_model.dart';
import '../../../shared/theme/app_colors.dart';
import '../../../shared/theme/app_typography.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/squig.dart';
import '../gallery_controller.dart';

/// Everything saved on this phone, searchable, grouped by day.
class LibraryView extends StatelessWidget {
  const LibraryView({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<GalleryController>();
    return Scaffold(
      appBar: AppBar(title: const Text('Library')),
      body: Obx(() {
        if (controller.loading.value) {
          return const Center(child: CircularProgressIndicator(color: AppColors.berry));
        }
        final groups = controller.grouped;
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
              child: TextField(
                onChanged: controller.setQuery,
                style: AppType.body(15),
                decoration: InputDecoration(
                  hintText: 'Search your scans',
                  isDense: true,
                  prefixIcon: const Icon(Icons.search, size: 20),
                  filled: true,
                  fillColor: Theme.of(context).brightness == Brightness.dark
                      ? AppColors.chalkCard
                      : Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(999),
                    borderSide: BorderSide(color: Theme.of(context).dividerColor),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(999),
                    borderSide: BorderSide(color: Theme.of(context).dividerColor),
                  ),
                ),
              ),
            ),
            SizedBox(
              height: 42,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                children: [
                  PillChip(
                    label: 'All',
                    active: controller.filter.value == null,
                    onTap: () => controller.setFilter(null),
                  ),
                  for (final mode in ScanMode.values)
                    Padding(
                      padding: const EdgeInsets.only(left: 8),
                      child: PillChip(
                        label: mode.label,
                        active: controller.filter.value == mode,
                        onTap: () => controller.setFilter(mode),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: groups.isEmpty
                  ? const _EmptyLibrary()
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                      children: [
                        for (final entry in groups.entries) ...[
                          Padding(
                            padding: const EdgeInsets.fromLTRB(0, 12, 0, 10),
                            child: Text(entry.key, style: AppType.display(24)),
                          ),
                          GridView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: entry.value.length,
                            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 3,
                              mainAxisSpacing: 10,
                              crossAxisSpacing: 10,
                              childAspectRatio: 0.72,
                            ),
                            itemBuilder: (context, index) => _ScanTile(scan: entry.value[index]),
                          ),
                        ],
                      ],
                    ),
            ),
          ],
        );
      }),
    );
  }
}

class _EmptyLibrary extends StatelessWidget {
  const _EmptyLibrary();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Squig(mood: SquigMood.sleepy, size: 96),
            const SizedBox(height: 12),
            Text('Nothing saved yet', style: AppType.display(28)),
            const SizedBox(height: 6),
            Text(
              'Scanned pages and stickers show up here. They never leave your phone.',
              textAlign: TextAlign.center,
              style: AppType.body(14, color: AppColors.inkSecondary),
            ),
          ],
        ),
      ),
    );
  }
}

class _ScanTile extends StatelessWidget {
  const _ScanTile({required this.scan});

  final ScanModel scan;

  @override
  Widget build(BuildContext context) {
    final thumb = scan.thumbPath ?? scan.processedPath;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return GestureDetector(
      onTap: () => Get.toNamed(AppRoutes.detail, arguments: scan),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: isDark ? AppColors.chalkCard : AppColors.card,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: isDark ? AppColors.chalkBorder : AppColors.cardBorder),
              ),
              clipBehavior: Clip.antiAlias,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Padding(
                    padding: const EdgeInsets.all(8),
                    child: File(thumb).existsSync()
                        ? Image.file(File(thumb), fit: BoxFit.contain)
                        : const SizedBox.shrink(),
                  ),
                  if (scan.quality != null)
                    Positioned(
                      right: 6,
                      top: 6,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                        decoration: BoxDecoration(
                          color: AppColors.berrySoft,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          '${scan.score}',
                          style: AppType.body(11, color: AppColors.ink, weight: 600),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            scan.displayName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppType.body(12, weight: 500),
          ),
          Text(
            DateFormat('HH:mm').format(scan.createdAt),
            style: AppType.body(11, color: AppColors.inkSecondary),
          ),
        ],
      ),
    );
  }
}
