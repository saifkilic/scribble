import 'dart:typed_data';

import 'package:camera/camera.dart';
import 'package:image/image.dart' as img;

/// Converts one [CameraImage] into a small RGB image for live detection.
///
/// Android delivers YUV420 (three planes); iOS delivers a single BGRA plane.
/// Only luminance is needed for detection, but an RGB image keeps the detector
/// and the X-Ray edge preview on one code path.
img.Image? frameToImage(CameraImage frame, {int targetLongSide = 480}) {
  if (frame.planes.isEmpty) return null;

  final isSinglePlane = frame.planes.length == 1;
  if (isSinglePlane) {
    return _fromSinglePlane(frame, targetLongSide);
  }
  if (frame.planes.length >= 3) {
    return _fromYuv420(frame, targetLongSide);
  }
  return null;
}

img.Image? _fromYuv420(CameraImage frame, int targetLongSide) {
  final width = frame.width;
  final height = frame.height;
  final yPlane = frame.planes[0];
  final uPlane = frame.planes[1];
  final vPlane = frame.planes[2];
  // Stride can be larger than the width (row padding).
  final yRowStride = yPlane.bytesPerRow;
  final uvRowStride = uPlane.bytesPerRow;
  final uvPixelStride = uPlane.bytesPerPixel ?? 1;

  final step = _step(width, height, targetLongSide);
  final outWidth = (width / step).ceil();
  final outHeight = (height / step).ceil();
  final out = img.Image(width: outWidth, height: outHeight, numChannels: 3);

  final yBytes = yPlane.bytes;
  final uBytes = uPlane.bytes;
  final vBytes = vPlane.bytes;

  for (var y = 0; y < outHeight; y++) {
    final sourceY = y * step;
    final yRow = sourceY * yRowStride;
    for (var x = 0; x < outWidth; x++) {
      final sourceX = x * step;
      final yValue = yBytes[yRow + sourceX];
      final uvX = sourceX >> 1;
      final uvY = sourceY >> 1;
      final uvIndex = uvY * uvRowStride + uvX * uvPixelStride;
      final uValue = uvIndex < uBytes.length ? uBytes[uvIndex] : 128;
      final vValue = uvIndex < vBytes.length ? vBytes[uvIndex] : 128;

      // BT.601 full-range YUV -> RGB.
      final yScaled = (yValue - 16).clamp(0, 255);
      final uScaled = uValue - 128;
      final vScaled = vValue - 128;
      final r = (1.164 * yScaled + 1.596 * vScaled).round().clamp(0, 255);
      final g = (1.164 * yScaled - 0.813 * vScaled - 0.391 * uScaled).round().clamp(0, 255);
      final b = (1.164 * yScaled + 2.018 * uScaled).round().clamp(0, 255);
      out.setPixelRgb(x, y, r, g, b);
    }
  }
  return out;
}

img.Image? _fromSinglePlane(CameraImage frame, int targetLongSide) {
  final plane = frame.planes.first;
  final width = frame.width;
  final height = frame.height;
  final bytes = plane.bytes;
  final rowStride = plane.bytesPerRow;
  final pixelStride = plane.bytesPerPixel ?? 4;
  final step = _step(width, height, targetLongSide);
  final outWidth = (width / step).ceil();
  final outHeight = (height / step).ceil();
  final out = img.Image(width: outWidth, height: outHeight, numChannels: 3);

  for (var y = 0; y < outHeight; y++) {
    final sourceY = y * step;
    final row = sourceY * rowStride;
    for (var x = 0; x < outWidth; x++) {
      final index = row + x * step * pixelStride;
      if (index + 3 >= bytes.length) continue;
      // BGRA byte order on Apple platforms.
      final b = bytes[index];
      final g = bytes[index + 1];
      final r = bytes[index + 2];
      out.setPixelRgb(x, y, r, g, b);
    }
  }
  return out;
}

int _step(int width, int height, int targetLongSide) {
  final longest = width > height ? width : height;
  if (longest <= targetLongSide) return 1;
  return (longest / targetLongSide).ceil();
}

/// JPEG-encodes a frame for the detection service (used when detection is
/// pushed off the UI isolate).
Uint8List encodeFrame(img.Image image) => img.encodeJpg(image, quality: 70);
