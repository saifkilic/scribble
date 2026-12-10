import 'dart:typed_data';

import 'package:camera/camera.dart';

import '../models/luma_frame.dart';

/// Reduces one [CameraImage] to a small brightness-only frame.
///
/// Android delivers YUV420 (three planes), where the Y plane already is
/// brightness; iOS delivers one BGRA plane. Sub-sampling happens on the copy, so
/// a 720p preview becomes roughly 480 px on the long side for a few milliseconds
/// of work instead of a full colour conversion.
LumaFrame? frameToLuma(CameraImage frame, {int targetLongSide = 480}) {
  if (frame.planes.isEmpty) return null;
  final width = frame.width;
  final height = frame.height;
  if (width <= 0 || height <= 0) return null;

  final step = _step(width, height, targetLongSide);
  final outWidth = (width / step).ceil();
  final outHeight = (height / step).ceil();
  final out = Uint8List(outWidth * outHeight);

  if (frame.planes.length >= 3) {
    final yPlane = frame.planes[0];
    final yBytes = yPlane.bytes;
    final rowStride = yPlane.bytesPerRow;
    for (var y = 0; y < outHeight; y++) {
      final row = y * step * rowStride;
      final outRow = y * outWidth;
      for (var x = 0; x < outWidth; x++) {
        final index = row + x * step;
        out[outRow + x] = index < yBytes.length ? yBytes[index] : 128;
      }
    }
    return LumaFrame(width: outWidth, height: outHeight, bytes: out);
  }

  // Single BGRA plane (Apple platforms).
  final plane = frame.planes.first;
  final bytes = plane.bytes;
  final rowStride = plane.bytesPerRow;
  final pixelStride = plane.bytesPerPixel ?? 4;
  for (var y = 0; y < outHeight; y++) {
    final row = y * step * rowStride;
    final outRow = y * outWidth;
    for (var x = 0; x < outWidth; x++) {
      final index = row + x * step * pixelStride;
      if (index + 2 >= bytes.length) {
        out[outRow + x] = 128;
        continue;
      }
      final b = bytes[index];
      final g = bytes[index + 1];
      final r = bytes[index + 2];
      out[outRow + x] = (0.299 * r + 0.587 * g + 0.114 * b).round().clamp(0, 255);
    }
  }
  return LumaFrame(width: outWidth, height: outHeight, bytes: out);
}

int _step(int width, int height, int targetLongSide) {
  final longest = width > height ? width : height;
  if (longest <= targetLongSide) return 1;
  return (longest / targetLongSide).ceil();
}
