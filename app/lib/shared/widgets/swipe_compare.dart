import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../core/dip/geometry.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';

/// Before/after comparison: drag the blush divider to reveal the clean result.
///
/// The frame takes the original capture's aspect ratio. When [beforePageQuad]
/// is given the cleaned page is drawn at the exact size the page has inside the
/// original, so the result never looks blown up next to the photo it came from.
class SwipeCompare extends StatefulWidget {
  const SwipeCompare({
    super.key,
    this.beforeBytes,
    this.afterBytes,
    this.beforeProvider,
    this.afterProvider,
    this.beforePageQuad,
    this.beforeLabel = 'Before',
    this.afterLabel = 'After',
    this.height,
    this.aspectRatio,
  });

  final Uint8List? beforeBytes;
  final Uint8List? afterBytes;
  final ImageProvider? beforeProvider;
  final ImageProvider? afterProvider;

  /// Detected page outline, in pixels of the before image.
  final Quad? beforePageQuad;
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

  Size? _beforeSize;
  Size? _afterSize;

  ImageStream? _beforeStream;
  ImageStream? _afterStream;
  ImageStreamListener? _beforeListener;
  ImageStreamListener? _afterListener;

  ImageProvider? get _before =>
      widget.beforeProvider ?? (widget.beforeBytes == null ? null : MemoryImage(widget.beforeBytes!));

  ImageProvider? get _after =>
      widget.afterProvider ?? (widget.afterBytes == null ? null : MemoryImage(widget.afterBytes!));

  @override
  void initState() {
    super.initState();
    _resolveSizes();
  }

  @override
  void didUpdateWidget(SwipeCompare oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.beforeBytes != widget.beforeBytes ||
        oldWidget.beforeProvider != widget.beforeProvider ||
        oldWidget.afterBytes != widget.afterBytes ||
        oldWidget.afterProvider != widget.afterProvider) {
      _resolveSizes();
    }
  }

  void _resolveSizes() {
    _detach();
    _watch(_before, isBefore: true);
    _watch(_after, isBefore: false);
  }

  void _watch(ImageProvider? provider, {required bool isBefore}) {
    if (provider == null) return;
    final stream = provider.resolve(const ImageConfiguration());
    final listener = ImageStreamListener(
      (info, synchronousCall) {
        if (!mounted) return;
        final size = Size(info.image.width.toDouble(), info.image.height.toDouble());
        if (isBefore ? _beforeSize == size : _afterSize == size) return;
        setState(() {
          if (isBefore) {
            _beforeSize = size;
          } else {
            _afterSize = size;
          }
        });
      },
      onError: (error, stackTrace) {},
    );
    stream.addListener(listener);
    if (isBefore) {
      _beforeStream = stream;
      _beforeListener = listener;
    } else {
      _afterStream = stream;
      _afterListener = listener;
    }
  }

  void _detach() {
    final beforeStream = _beforeStream;
    final beforeListener = _beforeListener;
    if (beforeStream != null && beforeListener != null) beforeStream.removeListener(beforeListener);
    final afterStream = _afterStream;
    final afterListener = _afterListener;
    if (afterStream != null && afterListener != null) afterStream.removeListener(afterListener);
    _beforeStream = null;
    _beforeListener = null;
    _afterStream = null;
    _afterListener = null;
  }

  @override
  void dispose() {
    _detach();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final backdrop = isDark ? AppColors.chalkCard : AppColors.ink.withValues(alpha: 0.04);
    return LayoutBuilder(
      builder: (context, constraints) {
        final beforeSize = _beforeSize;
        final ratio = (widget.aspectRatio ??
                (beforeSize == null ? 0.75 : beforeSize.width / beforeSize.height))
            .clamp(0.3, 3.0);
        final height = widget.height ?? constraints.maxWidth / ratio;
        final pageRect = _pageRect(constraints.maxWidth, height);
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
                    // The cleaned page keeps the size it has inside the photo.
                    if (_after != null)
                      if (pageRect == null)
                        Image(image: _after!, fit: BoxFit.contain)
                      else
                        Positioned.fromRect(
                          rect: pageRect,
                          child: Image(image: _after!, fit: BoxFit.fill),
                        ),
                    if (_before != null)
                      ClipRect(
                        clipper: _LeftClipper(_position),
                        child: Image(image: _before!, fit: BoxFit.contain),
                      ),
                    Positioned(
                      left: constraints.maxWidth * _position - 1,
                      top: 0,
                      bottom: 0,
                      child: Container(width: 2.5, color: AppColors.blush),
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

  /// Where the detected page sits inside the frame, or null without a quad.
  Rect? _pageRect(double frameWidth, double frameHeight) {
    final quad = widget.beforePageQuad;
    final beforeSize = _beforeSize;
    if (quad == null || beforeSize == null) return null;
    if (beforeSize.width <= 0 || beforeSize.height <= 0) return null;

    var minX = double.infinity;
    var minY = double.infinity;
    var maxX = -double.infinity;
    var maxY = -double.infinity;
    for (final corner in quad.corners) {
      minX = corner.x < minX ? corner.x : minX;
      minY = corner.y < minY ? corner.y : minY;
      maxX = corner.x > maxX ? corner.x : maxX;
      maxY = corner.y > maxY ? corner.y : maxY;
    }
    final left = (minX / beforeSize.width).clamp(0.0, 1.0) * frameWidth;
    final top = (minY / beforeSize.height).clamp(0.0, 1.0) * frameHeight;
    final right = (maxX / beforeSize.width).clamp(0.0, 1.0) * frameWidth;
    final bottom = (maxY / beforeSize.height).clamp(0.0, 1.0) * frameHeight;
    if (right - left < 8 || bottom - top < 8) return null;
    return Rect.fromLTRB(left, top, right, bottom);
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
