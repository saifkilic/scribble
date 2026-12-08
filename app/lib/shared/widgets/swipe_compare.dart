import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_typography.dart';

/// Before/after comparison: drag the orange divider to reveal the clean result.
///
/// The frame takes the original capture's aspect ratio and both images are
/// fitted whole, so the cleaned page is never cropped or blown up past the
/// original's size.
class SwipeCompare extends StatefulWidget {
  const SwipeCompare({
    super.key,
    this.beforeBytes,
    this.afterBytes,
    this.beforeProvider,
    this.afterProvider,
    this.beforeLabel = 'Before',
    this.afterLabel = 'After',
    this.height,
    this.aspectRatio,
  });

  final Uint8List? beforeBytes;
  final Uint8List? afterBytes;
  final ImageProvider? beforeProvider;
  final ImageProvider? afterProvider;
  final String beforeLabel;
  final String afterLabel;
  final double? height;

  /// Width / height to use for the frame. Resolved from the before image when
  /// omitted.
  final double? aspectRatio;

  @override
  State<SwipeCompare> createState() => _SwipeCompareState();
}

class _SwipeCompareState extends State<SwipeCompare> {
  double _position = 0.5;

  double? _resolvedAspect;
  ImageStream? _stream;
  ImageStreamListener? _listener;

  ImageProvider? get _before =>
      widget.beforeProvider ?? (widget.beforeBytes == null ? null : MemoryImage(widget.beforeBytes!));

  ImageProvider? get _after =>
      widget.afterProvider ?? (widget.afterBytes == null ? null : MemoryImage(widget.afterBytes!));

  @override
  void initState() {
    super.initState();
    _resolveAspect();
  }

  @override
  void didUpdateWidget(SwipeCompare oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.beforeBytes != widget.beforeBytes ||
        oldWidget.beforeProvider != widget.beforeProvider ||
        oldWidget.aspectRatio != widget.aspectRatio) {
      _resolveAspect();
    }
  }

  void _resolveAspect() {
    _detachListener();
    if (widget.aspectRatio != null) return;
    final provider = _before;
    if (provider == null) return;
    final stream = provider.resolve(const ImageConfiguration());
    final listener = ImageStreamListener(
      (info, synchronousCall) {
        if (!mounted) return;
        final ratio = info.image.width / info.image.height;
        if (!ratio.isFinite || ratio <= 0) return;
        if ((_resolvedAspect ?? 0) - ratio.abs() < 0.001) return;
        setState(() => _resolvedAspect = ratio);
      },
      onError: (error, stackTrace) {},
    );
    stream.addListener(listener);
    _stream = stream;
    _listener = listener;
  }

  void _detachListener() {
    final stream = _stream;
    final listener = _listener;
    if (stream != null && listener != null) stream.removeListener(listener);
    _stream = null;
    _listener = null;
  }

  @override
  void dispose() {
    _detachListener();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final backdrop = isDark ? AppColors.chalkCard : AppColors.ink.withValues(alpha: 0.04);
    return LayoutBuilder(
      builder: (context, constraints) {
        final ratio = (widget.aspectRatio ?? _resolvedAspect ?? 0.75).clamp(0.3, 3.0);
        final height = widget.height ?? constraints.maxWidth / ratio;
        return SizedBox(
          height: height,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onHorizontalDragUpdate: (details) {
                setState(() {
                  _position = (details.localPosition.dx / constraints.maxWidth).clamp(0.02, 0.98);
                });
              },
              onTapDown: (details) {
                setState(() {
                  _position = (details.localPosition.dx / constraints.maxWidth).clamp(0.02, 0.98);
                });
              },
              child: ColoredBox(
                color: backdrop,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    // Both sides are fitted whole so the page is shown at its
                    // true size instead of being scaled up to fill the frame.
                    if (_after != null) Image(image: _after!, fit: BoxFit.contain),
                    if (_before != null)
                      ClipRect(
                        clipper: _LeftClipper(_position),
                        child: Image(image: _before!, fit: BoxFit.contain),
                      ),
                    Positioned(
                      left: constraints.maxWidth * _position - 1,
                      top: 0,
                      bottom: 0,
                      child: Container(width: 3, color: AppColors.blush),
                    ),
                    Positioned(
                      left: constraints.maxWidth * _position - 22,
                      top: height / 2 - 22,
                      child: Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: AppColors.card,
                          shape: BoxShape.circle,
                          border: Border.all(color: AppColors.ink, width: 1.4),
                        ),
                        child: const Icon(Icons.compare_arrows, color: AppColors.ink, size: 22),
                      ),
                    ),
                    Positioned(
                      left: 12,
                      top: 12,
                      child: _label(widget.beforeLabel),
                    ),
                    Positioned(
                      right: 12,
                      top: 12,
                      child: _label(widget.afterLabel, filled: true),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _label(String text, {bool filled = false}) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: filled ? AppColors.berry : AppColors.pill,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          text,
          style: AppType.body(13, color: filled ? Colors.white : AppColors.ink, weight: 500),
        ),
      );
}

class _LeftClipper extends CustomClipper<Rect> {
  _LeftClipper(this.fraction);

  final double fraction;

  @override
  Rect getClip(Size size) => Rect.fromLTRB(0, 0, size.width * fraction, size.height);

  @override
  bool shouldReclip(_LeftClipper oldClipper) => oldClipper.fraction != fraction;
}
