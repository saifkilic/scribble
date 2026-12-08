import 'dart:isolate';
import 'dart:typed_data';

import 'package:image/image.dart' as img;

/// Long side of the image the pipeline works on.
///
/// `DartPipeline.process` caps the source at this size before detecting corners,
/// and returns corner coordinates in that capped space. Captures are normalised
/// to the same size here so a corner dragged in the UI maps 1:1 to what the
/// pipeline receives.
const int workingLongSide = 1800;

/// Downscales a capture to [workingLongSide] and re-encodes it as JPEG.
///
/// Runs in a worker isolate: a 12 MP photo takes long enough to decode and
/// re-encode that the result screen would visibly stall on the UI isolate.
Future<Uint8List> normalizeCapture(
  Uint8List bytes, {
  int longSide = workingLongSide,
}) =>
    Isolate.run(() => _normalize(bytes, longSide));

Uint8List _normalize(Uint8List bytes, int longSide) {
  final decoded = img.decodeImage(bytes);
  if (decoded == null) return bytes;
  final longest = decoded.width > decoded.height ? decoded.width : decoded.height;
  final scaled = longest <= longSide
      ? decoded
      : img.copyResize(
          decoded,
          width: decoded.width >= decoded.height ? longSide : null,
          height: decoded.height > decoded.width ? longSide : null,
          interpolation: img.Interpolation.linear,
        );
  return img.encodeJpg(scaled, quality: 92);
}

/// Pixel size of an encoded image, without keeping the decoded pixels around.
({int width, int height}) imageSizeOf(Uint8List bytes) {
  final decoded = img.decodeImage(bytes);
  if (decoded == null) return (width: 1, height: 1);
  return (width: decoded.width, height: decoded.height);
}
