import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../../core/models/board_session.dart';
import '../../../shared/theme/app_colors.dart';
import '../../../shared/theme/app_typography.dart';
import '../board_controller.dart';

/// Replays one board: every snapshot, in order, with the change overlay.
class TimelinePlayerView extends StatefulWidget {
  const TimelinePlayerView({super.key});

  @override
  State<TimelinePlayerView> createState() => _TimelinePlayerViewState();
}

class _TimelinePlayerViewState extends State<TimelinePlayerView> {
  int _index = 0;
  bool _showDiff = false;
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _togglePlay(BoardSession session) {
    if (_timer != null) {
      _timer!.cancel();
      setState(() => _timer = null);
      return;
    }
    setState(() {
      _timer = Timer.periodic(const Duration(milliseconds: 900), (timer) {
        if (!mounted) {
          timer.cancel();
          return;
        }
        setState(() {
          _index = (_index + 1) % session.shotCount;
          _showDiff = false;
        });
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<BoardController>();
    return Scaffold(
      appBar: AppBar(
        title: Obx(() => Text(controller.active.value?.title ?? 'Board')),
      ),
      body: Obx(() {
        final session = controller.active.value;
        if (session == null) {
          return const Center(child: Text('That board was not found.'));
        }
        final shots = session.snapshots;
        if (shots.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                'No snapshots yet. Capture the board from the camera to start the story.',
                textAlign: TextAlign.center,
                style: AppType.body(15, color: context.col.secondary),
              ),
            ),
          );
        }
        final index = _index.clamp(0, shots.length - 1);
        final shot = shots[index];
        final diffPath = shot.diffPath;
        final showDiff = _showDiff && diffPath != null && File(diffPath).existsSync();

        return Column(
          children: [
            Expanded(
              child: Container(
                width: double.infinity,
                color: AppColors.cameraChrome,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Center(child: Image.file(File(shot.imagePath), fit: BoxFit.contain)),
                    if (showDiff)
                      Center(child: Image.file(File(diffPath), fit: BoxFit.contain)),
                    Positioned(
                      top: 12,
                      left: 12,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.45),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          'Shot ${index + 1} of ${shots.length}'
                          ' · ${DateFormat('d MMM, HH:mm').format(shot.capturedAt)}',
                          style: AppType.caption(Colors.white),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Container(
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surface,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
                border: Border(top: BorderSide(color: Theme.of(context).dividerColor)),
              ),
              child: SafeArea(
                top: false,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      height: 88,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                        itemCount: shots.length,
                        separatorBuilder: (context, index) => const SizedBox(width: 8),
                        itemBuilder: (context, position) {
                          final thumb = shots[position];
                          final selected = position == index;
                          return GestureDetector(
                            onTap: () => setState(() {
                              _index = position;
                              _showDiff = false;
                            }),
                            child: Container(
                              width: 64,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: selected ? context.col.primary : Colors.transparent,
                                  width: 2,
                                ),
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: Image.file(
                                  File(thumb.imagePath),
                                  fit: BoxFit.cover,
                                  cacheWidth: 160,
                                  errorBuilder: (context, error, stack) => Container(
                                    color: context.col.primarySoft,
                                    child: const Icon(Icons.broken_image_outlined, size: 16),
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                      child: Row(
                        children: [
                          IconButton(
                            tooltip: _timer == null ? 'Play the changes' : 'Stop',
                            onPressed: () => _togglePlay(session),
                            icon: Icon(
                              _timer == null ? Icons.play_circle_outline : Icons.stop_circle_outlined,
                              color: context.col.primary,
                              size: 30,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              '+${shot.addedCount} added · ${shot.erasedCount} erased',
                              style: AppType.body(13, color: context.col.secondary),
                            ),
                          ),
                          if (diffPath != null)
                            TextButton(
                              onPressed: () => setState(() => _showDiff = !_showDiff),
                              child: Text(
                                _showDiff ? 'Hide changes' : 'Show changes',
                                style: AppType.body(13, color: context.col.primary, weight: 600),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      }),
    );
  }
}
