import 'dart:typed_data';

/// One small, single-channel frame for live page detection.
///
/// Only brightness is needed to find a page edge, so the camera frame is
/// reduced to luma here and the heavy work happens in a worker isolate.
class LumaFrame {
  const LumaFrame({required this.width, required this.height, required this.bytes});

  final int width;
  final int height;
  final Uint8List bytes;
}
