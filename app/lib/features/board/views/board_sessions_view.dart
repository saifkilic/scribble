import 'dart:io';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../../app/routes/app_routes.dart';
import '../../../core/models/board_session.dart';
import '../../../shared/theme/app_colors.dart';
import '../../../shared/theme/app_typography.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/squig.dart';
import '../board_controller.dart';

/// Named whiteboards; each one keeps its own history.
class BoardSessionsView extends StatelessWidget {
  const BoardSessionsView({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<BoardController>();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Whiteboards'),
        actions: [
          IconButton(
            tooltip: 'New board',
            icon: const Icon(Icons.add),
            onPressed: () => _create(context, controller),
          ),
        ],
      ),
      body: Obx(() {
        if (controller.loading.value) {
          return Center(child: CircularProgressIndicator(color: context.col.primary));
        }
        final boards = controller.boards;
        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: [
            if (controller.hasPendingCapture) _PendingBanner(controller: controller),
            if (boards.isEmpty)
              _EmptyBoards(onCreate: () => _create(context, controller))
            else
              for (final board in boards)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _BoardCard(board: board, controller: controller),
                ),
          ],
        );
      }),
    );
  }

  Future<void> _create(BuildContext context, BoardController controller) async {
    final title = await showDialog<String>(
      context: context,
      builder: (context) => const _NewBoardDialog(),
    );
    if (title == null) return;
    final session = await controller.createBoard(title);
    if (session == null) return;
    final capture = controller.pendingCapture;
    if (capture != null) await controller.addCapture(capture, session);
  }
}

class _PendingBanner extends StatelessWidget {
  const _PendingBanner({required this.controller});

  final BoardController controller;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: AppCard(
        color: context.col.primarySoft,
        borderColor: context.col.primary,
        child: Row(
          children: [
            Icon(Icons.photo_camera_back_outlined, color: context.col.primary),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'New snapshot ready. Add it to a board, or start a new one.',
                style: AppType.body(13, color: context.col.ink),
              ),
            ),
            IconButton(
              tooltip: 'Discard snapshot',
              icon: Icon(Icons.close, size: 18, color: context.col.ink),
              onPressed: controller.discardPending,
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyBoards extends StatelessWidget {
  const _EmptyBoards({required this.onCreate});

  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 40),
      child: Column(
        children: [
          const Squig(mood: SquigMood.curious, size: 96),
          const SizedBox(height: 12),
          Text('No boards yet', style: AppType.display(28)),
          const SizedBox(height: 6),
          Text(
            'Point the camera at a whiteboard, save the first shot, then come back as it fills up.',
            textAlign: TextAlign.center,
            style: AppType.body(14, color: context.col.secondary),
          ),
          const SizedBox(height: 20),
          PrimaryButton(label: 'Start a board', icon: Icons.add, onPressed: onCreate),
        ],
      ),
    );
  }
}

class _BoardCard extends StatelessWidget {
  const _BoardCard({required this.board, required this.controller});

  final BoardSession board;
  final BoardController controller;

  @override
  Widget build(BuildContext context) {
    final last = board.last;
    final pending = controller.pendingCapture;
    return AppCard(
      onTap: () => Get.toNamed(AppRoutes.timeline, arguments: {'sessionId': board.id}),
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: SizedBox(
              width: 64,
              height: 64,
              child: last != null && File(last.imagePath).existsSync()
                  ? Image.file(File(last.imagePath), fit: BoxFit.cover, cacheWidth: 192)
                  : Container(
                      color: context.col.primarySoft,
                      child: Icon(Icons.dashboard_outlined, color: context.col.primary),
                    ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(board.title, style: AppType.label(), maxLines: 1),
                const SizedBox(height: 3),
                Text(
                  '${board.shotCount} ${board.shotCount == 1 ? 'snapshot' : 'snapshots'}'
                  ' · ${DateFormat('d MMM, HH:mm').format(board.createdAt)}',
                  style: AppType.caption(context.col.secondary),
                ),
              ],
            ),
          ),
          if (pending != null)
            IconButton(
              tooltip: 'Add this snapshot',
              icon: Icon(Icons.add_photo_alternate_outlined, color: context.col.primary),
              onPressed: controller.busy.value ? null : () => controller.addCapture(pending, board),
            ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert, size: 20),
            onSelected: (value) {
              if (value == 'delete') controller.deleteBoard(board.id);
            },
            itemBuilder: (context) => const [
              PopupMenuItem(value: 'delete', child: Text('Delete board')),
            ],
          ),
        ],
      ),
    );
  }
}

class _NewBoardDialog extends StatefulWidget {
  const _NewBoardDialog();

  @override
  State<_NewBoardDialog> createState() => _NewBoardDialogState();
}

class _NewBoardDialogState extends State<_NewBoardDialog> {
  final TextEditingController _text = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: context.col.card,
      title: Text('Name this board', style: AppType.display(26, color: context.col.ink)),
      content: TextField(
        controller: _text,
        autofocus: true,
        style: AppType.body(15, color: context.col.ink),
        decoration: const InputDecoration(hintText: 'Physics revision'),
        onSubmitted: (value) => Navigator.of(context).pop(value),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(_text.text),
          child: const Text('Create'),
        ),
      ],
    );
  }
}
