import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../shared/theme/app_colors.dart';
import '../../../shared/theme/app_typography.dart';
import '../../../shared/widgets/app_card.dart';
import '../batch_controller.dart';

/// Every page of the batch: drop the bad ones, add more, save one PDF.
class BatchReviewView extends StatelessWidget {
  const BatchReviewView({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<BatchController>();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Batch'),
        actions: [
          Obx(
            () => IconButton(
              tooltip: 'Add pages',
              onPressed: controller.saving.value
                  ? null
                  : () => _showAddPages(context, controller),
              icon: const Icon(Icons.add_photo_alternate_outlined),
            ),
          ),
        ],
      ),
      body: Obx(() {
        // Read everything the tiles need here: a lazy grid builder runs after
        // the reactive builder returns, and GetX reports observables read there.
        final pages = controller.pages.toList();
        final saving = controller.saving.value;
        final processing = controller.processing.value;
        final status = controller.status.value;
        final ready = controller.readyCount;
        final failed = pages.where((page) => page.failed).length;

        if (pages.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'There are no pages in this batch.',
                    textAlign: TextAlign.center,
                    style: AppType.body(15, color: AppColors.inkSecondary),
                  ),
                  const SizedBox(height: 16),
                  SecondaryButton(
                    label: 'Take photos',
                    icon: Icons.photo_camera_outlined,
                    onPressed: () => Get.back(),
                  ),
                ],
              ),
            ),
          );
        }

        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
              child: Row(
                children: [
                  Text(
                    '${pages.length} ${pages.length == 1 ? 'page' : 'pages'}',
                    style: AppType.display(28),
                  ),
                  const Spacer(),
                  Text(status, style: AppType.caption(AppColors.inkSecondary)),
                ],
              ),
            ),
            if (processing)
              const LinearProgressIndicator(
                minHeight: 3,
                color: AppColors.blush,
                backgroundColor: AppColors.berrySoft,
              ),
            Expanded(
              child: GridView.builder(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 10,
                  childAspectRatio: 0.74,
                ),
                itemCount: pages.length,
                itemBuilder: (context, index) {
                  final page = pages[index];
                  final bytes = page.result?.processedJpeg ?? page.source;
                  return ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        ColoredBox(
                          color: AppColors.pill,
                          child: Image.memory(bytes, fit: BoxFit.cover),
                        ),
                        if (page.pending)
                          const ColoredBox(
                            color: Colors.black38,
                            child: Center(
                              child: SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                        if (page.failed)
                          const ColoredBox(
                            color: Colors.black54,
                            child: Center(
                              child: Icon(
                                Icons.broken_image_outlined,
                                color: Colors.white70,
                                size: 22,
                              ),
                            ),
                          ),
                        Positioned(
                          left: 6,
                          top: 6,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.5),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              '${index + 1}',
                              style: AppType.caption(Colors.white),
                            ),
                          ),
                        ),
                        Positioned(
                          right: 4,
                          top: 4,
                          child: Material(
                            color: Colors.black.withValues(alpha: 0.55),
                            shape: const CircleBorder(),
                            child: InkWell(
                              customBorder: const CircleBorder(),
                              onTap: saving ? null : () => controller.removePage(index),
                              child: const Padding(
                                padding: EdgeInsets.all(4),
                                child: Icon(Icons.close, size: 14, color: Colors.white),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            SafeArea(
              top: false,
              minimum: const EdgeInsets.fromLTRB(20, 6, 20, 12),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (failed > 0 && !processing)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Text(
                        'Tap × to drop a page. Pages that could not be cleaned stay out of the PDF.',
                        textAlign: TextAlign.center,
                        style: AppType.caption(AppColors.inkSecondary),
                      ),
                    ),
                  SecondaryButton(
                    label: 'Add pages',
                    icon: Icons.add_photo_alternate_outlined,
                    onPressed: saving ? null : () => _showAddPages(context, controller),
                  ),
                  const SizedBox(height: 8),
                  PrimaryButton(
                    label: controller.saved.value
                        ? 'Saved'
                        : 'Save $ready ${ready == 1 ? 'page' : 'pages'} as PDF',
                    icon: controller.saved.value ? Icons.check : Icons.picture_as_pdf_outlined,
                    busy: saving,
                    onPressed: processing || ready == 0 ? null : controller.save,
                  ),
                ],
              ),
            ),
          ],
        );
      }),
    );
  }

  void _showAddPages(BuildContext context, BatchController controller) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Take more photos'),
              subtitle: const Text('Pages already cleaned stay as they are.'),
              onTap: () {
                Navigator.of(sheetContext).pop();
                // Back to the camera that owns this batch.
                Get.back();
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Choose from gallery'),
              onTap: () {
                Navigator.of(sheetContext).pop();
                controller.addFromGallery();
              },
            ),
            const SizedBox(height: 10),
          ],
        ),
      ),
    );
  }
}
