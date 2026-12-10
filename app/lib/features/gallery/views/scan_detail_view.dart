import 'dart:io';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';

import '../../../app/routes/app_routes.dart';
import '../../../core/models/scan_model.dart';
import '../../../core/services/pdf_service.dart';
import '../../../core/services/storage_service.dart';
import '../../../core/utils/service_locator.dart';
import '../../../shared/theme/app_colors.dart';
import '../../../shared/theme/app_typography.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/swipe_compare.dart';

/// One stored page: original vs cleaned, its text, and the export options.
class ScanDetailView extends StatefulWidget {
  const ScanDetailView({super.key});

  @override
  State<ScanDetailView> createState() => _ScanDetailViewState();
}

class _ScanDetailViewState extends State<ScanDetailView> {
  ScanModel? _scan;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    final argument = Get.arguments;
    if (argument is ScanModel) _scan = argument;
  }

  Future<void> _rename() async {
    final scan = _scan;
    if (scan == null) return;
    final text = await showDialog<String>(
      context: context,
      builder: (context) => _RenameDialog(initial: scan.displayName),
    );
    if (text == null || !mounted) return;
    final storage = await awaitService<StorageService>();
    final updated = await storage.renameScan(scan.id, text);
    setState(() => _scan = updated);
  }

  Future<void> _exportPdf() async {
    final scan = _scan;
    if (scan == null || _busy) return;
    setState(() => _busy = true);
    try {
      final bytes = await Get.find<PdfService>().build([scan], title: scan.displayName);
      final storage = await awaitService<StorageService>();
      final file = await storage.writeExport('${scan.id}.pdf', bytes);
      await SharePlus.instance.share(
        ShareParams(files: [XFile(file.path)], text: scan.displayName),
      );
    } catch (failure) {
      Get.snackbar('PDF failed', 'That page could not be exported.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _shareImage() async {
    final scan = _scan;
    if (scan == null) return;
    try {
      await SharePlus.instance.share(
        ShareParams(files: [XFile(scan.processedPath)], text: scan.displayName),
      );
    } catch (failure) {
      Get.snackbar('Share failed', 'That page could not be shared.');
    }
  }

  Future<void> _delete() async {
    final scan = _scan;
    if (scan == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete this scan?'),
        content: const Text('The page and its pipeline steps are removed from this phone.'),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Keep')),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text('Delete', style: TextStyle(color: context.col.danger)),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    final storage = await awaitService<StorageService>();
    await storage.deleteScan(scan.id);
    Get.back();
  }

  @override
  Widget build(BuildContext context) {
    final scan = _scan;
    if (scan == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Scan')),
        body: const Center(child: Text('That scan was not found.')),
      );
    }
    return Scaffold(
      appBar: AppBar(
        title: Text(scan.displayName, overflow: TextOverflow.ellipsis),
        actions: [
          IconButton(
            tooltip: 'Share',
            icon: const Icon(Icons.ios_share),
            onPressed: _shareImage,
          ),
          PopupMenuButton<String>(
            onSelected: (value) => switch (value) {
              'rename' => _rename(),
              'delete' => _delete(),
              _ => null,
            },
            itemBuilder: (context) => const [
              PopupMenuItem(value: 'rename', child: Text('Rename')),
              PopupMenuItem(value: 'delete', child: Text('Delete')),
            ],
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
        children: [
          SwipeCompare(
            beforeProvider: FileImage(File(scan.originalPath)),
            afterProvider: FileImage(File(scan.processedPath)),
            beforeLabel: 'Original',
            afterLabel: 'Cleaned',
          ),
          const SizedBox(height: 16),
          AppCard(
            child: Column(
              children: [
                _InfoRow(
                  label: 'Captured',
                  value: DateFormat('d MMM yyyy, HH:mm').format(scan.createdAt),
                ),
                _InfoRow(label: 'Mode', value: scan.mode.label),
                _InfoRow(label: 'Enhancement', value: scan.enhancement.label),
                if (scan.quality != null) ...[
                  _InfoRow(label: 'Quality', value: '${scan.score} · ${scan.quality!.grade}'),
                  const SizedBox(height: 4),
                  Text(
                    scan.quality!.tip,
                    style: AppType.caption(context.col.secondary),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.text_snippet_outlined, size: 18, color: context.col.primary),
                    const SizedBox(width: 8),
                    Text('Text', style: AppType.label()),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  scan.ocrText.trim().isEmpty
                      ? 'No text layer yet. On-device text recognition is not wired up in this build.'
                      : scan.ocrText,
                  style: AppType.body(14, color: context.col.secondary),
                  maxLines: 8,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          if (scan.stages.isNotEmpty) ...[
            const SizedBox(height: 12),
            AppCard(
              onTap: () => Get.toNamed(AppRoutes.xray, arguments: {'scan': scan}),
              child: Row(
                children: [
                  Icon(Icons.visibility_outlined, color: context.col.primary, size: 22),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('X-Ray mode', style: AppType.label()),
                        const SizedBox(height: 2),
                        Text(
                          'Revisit the ${scan.stages.length} steps behind this page.',
                          style: AppType.caption(context.col.secondary),
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.chevron_right, color: context.col.secondary),
                ],
              ),
            ),
          ],
          const SizedBox(height: 16),
          PrimaryButton(
            label: 'Export as PDF',
            icon: Icons.picture_as_pdf_outlined,
            busy: _busy,
            onPressed: _exportPdf,
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(child: Text(label, style: AppType.caption(context.col.secondary))),
          Text(value, style: AppType.body(13, weight: 500)),
        ],
      ),
    );
  }
}

class _RenameDialog extends StatefulWidget {
  const _RenameDialog({required this.initial});

  final String initial;

  @override
  State<_RenameDialog> createState() => _RenameDialogState();
}

class _RenameDialogState extends State<_RenameDialog> {
  late final TextEditingController _text = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Rename scan'),
      content: TextField(
        controller: _text,
        autofocus: true,
        style: AppType.body(15),
        onSubmitted: (value) => Navigator.of(context).pop(value),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancel')),
        TextButton(
          onPressed: () => Navigator.of(context).pop(_text.text),
          child: const Text('Save'),
        ),
      ],
    );
  }
}
