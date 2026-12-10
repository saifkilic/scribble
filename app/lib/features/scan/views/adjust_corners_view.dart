import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/dip/geometry.dart';
import '../../../core/utils/capture_utils.dart';
import '../../../shared/theme/app_colors.dart';
import '../../../shared/theme/app_typography.dart';
import '../../../shared/widgets/app_card.dart';

/// Manual corner placement, for the cases where detection picks the wrong page.
///
/// Pops with the edited [Quad] in image-pixel coordinates, which is exactly what
/// `ImagePipelineService.processPage(corners:)` expects.
class AdjustCornersView extends StatefulWidget {
  const AdjustCornersView({super.key});

  @override
  State<AdjustCornersView> createState() => _AdjustCornersViewState();
}

class _AdjustCornersViewState extends State<AdjustCornersView> {
  static const List<Offset> _insetCorners = [
    Offset(0.06, 0.06),
    Offset(0.94, 0.06),
    Offset(0.94, 0.94),
    Offset(0.06, 0.94),
  ];

  Uint8List? _bytes;
  int _width = 1;
  int _height = 1;
  List<Offset> _points = _insetCorners;

  @override
  void initState() {
    super.initState();
    final args = Get.arguments;
    Uint8List? bytes;
    List<double>? flat;
    if (args is Map) {
      final value = args['bytes'];
      if (value is Uint8List) bytes = value;
      final corners = args['corners'];
      if (corners is List) {
        flat = [for (final entry in corners) (entry as num).toDouble()];
      }
    }
    _bytes = bytes;
    if (bytes != null) {
      final size = imageSizeOf(bytes);
      _width = size.width <= 0 ? 1 : size.width;
      _height = size.height <= 0 ? 1 : size.height;
    }
    if (flat != null && flat.length == 8) {
      _points = [
        for (var i = 0; i < 8; i += 2)
          Offset((flat[i] / _width).clamp(0.0, 1.0), (flat[i + 1] / _height).clamp(0.0, 1.0)),
      ];
    }
  }

  void _reset() => setState(() => _points = _insetCorners);

  void _done() {
    Get.back(
      result: Quad([
        for (final point in _points) Pt(point.dx * _width, point.dy * _height),
      ]),
    );
  }

  Size _fit(Size available, double aspect) {
    if (available.width / available.height > aspect) {
      return Size(available.height * aspect, available.height);
    }
    return Size(available.width, available.width / aspect);
  }

  @override
  Widget build(BuildContext context) {
    final bytes = _bytes;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Adjust edges'),
        actions: [
          TextButton(
            onPressed: bytes == null ? null : _reset,
            child: Text('Reset', style: AppType.body(14, color: context.col.primary, weight: 600)),
          ),
        ],
      ),
      body: bytes == null
          ? const Center(child: Text('Nothing to adjust.'))
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                  child: Text(
                    'Drag each handle onto a corner of the page.',
                    style: AppType.body(14, color: context.col.secondary),
                  ),
                ),
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final size = _fit(constraints.biggest, _width / _height);
                      return Center(
                        child: SizedBox(
                          width: size.width,
                          height: size.height,
                          child: Stack(
                            clipBehavior: Clip.none,
                            children: [
                              Positioned.fill(
                                child: Image.memory(bytes, fit: BoxFit.fill, gaplessPlayback: true),
                              ),
                              Positioned.fill(
                                child: CustomPaint(
                                  painter: _QuadPainter([
                                    for (final point in _points)
                                      Offset(point.dx * size.width, point.dy * size.height),
                                  ]),
                                ),
                              ),
                              for (var i = 0; i < _points.length; i++)
                                _handle(i, size),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: PrimaryButton(
                    label: 'Use these corners',
                    icon: Icons.check,
                    onPressed: _done,
                  ),
                ),
              ],
            ),
    );
  }

  Widget _handle(int index, Size size) {
    final point = _points[index];
    return Positioned(
      left: point.dx * size.width - 24,
      top: point.dy * size.height - 24,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onPanUpdate: (details) {
          setState(() {
            final current = _points[index];
            _points[index] = Offset(
              (current.dx + details.delta.dx / size.width).clamp(0.0, 1.0),
              (current.dy + details.delta.dy / size.height).clamp(0.0, 1.0),
            );
          });
        },
        child: SizedBox(
          width: 48,
          height: 48,
          child: Center(
            child: Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.berry, width: 3),
                boxShadow: AppColors.cardShadow,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _QuadPainter extends CustomPainter {
  _QuadPainter(this.points);

  final List<Offset> points;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.length != 4) return;
    final path = Path()..addPolygon(points, true);
    canvas.drawPath(path, Paint()..color = AppColors.berry.withValues(alpha: 0.12));
    canvas.drawPath(
      path,
      Paint()
        ..color = AppColors.berry
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }

  @override
  bool shouldRepaint(_QuadPainter oldDelegate) => oldDelegate.points != points;
}
