import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';

import '../../../app/routes/app_routes.dart';
import '../../../core/services/camera_service.dart';
import '../../../shared/theme/app_colors.dart';
import '../../../shared/theme/app_typography.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/squig.dart';

/// Explains why the camera is needed before the system dialog appears, and
/// offers a gallery alternative if it is denied.
class PermissionView extends StatefulWidget {
  const PermissionView({super.key});

  @override
  State<PermissionView> createState() => _PermissionViewState();
}

class _PermissionViewState extends State<PermissionView> {
  bool _requesting = false;

  Future<void> _requestCamera() async {
    setState(() => _requesting = true);
    final camera = Get.find<CameraService>();
    final availability = await camera.initialize();
    setState(() => _requesting = false);
    if (availability == CameraAvailability.ready) {
      await camera.disposeCamera();
      Get.offAllNamed(AppRoutes.start);
      return;
    }
    if (mounted) setState(() {});
  }

  Future<void> _importInstead() async {
    final picker = ImagePicker();
    final file = await picker.pickImage(source: ImageSource.gallery);
    if (file == null) return;
    final bytes = await file.readAsBytes();
    if (!mounted) return;
    Get.offAllNamed(
      AppRoutes.result,
      arguments: {'bytes': bytes, 'mode': 'study'},
    );
  }

  @override
  Widget build(BuildContext context) {
    final camera = Get.find<CameraService>();
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              const Spacer(),
              const Squig(mood: SquigMood.curious, size: 120),
              const SizedBox(height: 20),
              Text('Scribbl needs your camera', style: AppType.display(32), textAlign: TextAlign.center),
              const SizedBox(height: 10),
              Text(
                'To find and flatten pages. Photos are processed on your phone and never uploaded.',
                textAlign: TextAlign.center,
                style: AppType.body(15, color: context.col.secondary),
              ),
              const SizedBox(height: 28),
              const _ReassuranceRow(icon: Icons.wifi_off, label: 'Works offline'),
              const _ReassuranceRow(icon: Icons.person_off_outlined, label: 'No account needed'),
              const _ReassuranceRow(
                icon: Icons.delete_outline,
                label: 'You can delete everything anytime',
              ),
              const Spacer(),
              PrimaryButton(
                label: 'Allow camera',
                busy: _requesting,
                onPressed: _requestCamera,
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: _importInstead,
                child: Text(
                  'Not now, import from gallery instead',
                  style: AppType.body(14, color: context.col.secondary, weight: 600),
                ),
              ),
              if (camera.availability.value == CameraAvailability.permissionDenied) ...[
                const SizedBox(height: 8),
                Text(
                  'Camera is off. Turn camera access on in Settings to scan.',
                  textAlign: TextAlign.center,
                  style: AppType.caption(context.col.danger),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _ReassuranceRow extends StatelessWidget {
  const _ReassuranceRow({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: context.col.primarySoft,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 18, color: context.col.primary),
          ),
          const SizedBox(width: 14),
          Expanded(child: Text(label, style: AppType.body(15))),
        ],
      ),
    );
  }
}
