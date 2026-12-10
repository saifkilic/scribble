import 'dart:math' as math;
import 'dart:typed_data';

import 'package:image/image.dart' as img;

/// A single-channel floating point image buffer (0..255 convention).
///
/// All algorithms operate on these buffers instead of `img.Image` so the hot
/// loops touch `Float32List` directly. Converting once per stage keeps the
/// colour handling in one place.
class Plane {
  Plane(this.width, this.height, [Float32List? data])
      : values = data ?? Float32List(width * height);

  Plane.filled(this.width, this.height, double value)
      : values = Float32List(width * height)..fillRange(0, width * height, value);

  final int width;
  final int height;
  final Float32List values;

  int get length => width * height;

  double at(int x, int y) => values[y * width + x];

  void set(int x, int y, double value) => values[y * width + x] = value;

  Plane clone() => Plane(width, height, Float32List.fromList(values));

  /// Bilinear sample with edge clamping.
  double sample(double x, double y) {
    final clampedX = x.clamp(0.0, (width - 1).toDouble());
    final clampedY = y.clamp(0.0, (height - 1).toDouble());
    final x0 = clampedX.floor();
    final y0 = clampedY.floor();
    final x1 = math.min(x0 + 1, width - 1);
    final y1 = math.min(y0 + 1, height - 1);
    final fx = clampedX - x0;
    final fy = clampedY - y0;
    final top = at(x0, y0) * (1 - fx) + at(x1, y0) * fx;
    final bottom = at(x0, y1) * (1 - fx) + at(x1, y1) * fx;
    return top * (1 - fy) + bottom * fy;
  }

  Map<String, dynamic> stats() {
    var sum = 0.0;
    for (final value in values) {
      sum += value;
    }
    final mean = sum / values.length;
    var variance = 0.0;
    for (final value in values) {
      final delta = value - mean;
      variance += delta * delta;
    }
    return {
      'mean': mean,
      'stdDev': math.sqrt(variance / values.length),
      'min': values.reduce(math.min),
      'max': values.reduce(math.max),
    };
  }
}

/// Rec. 601 luma of an RGB image.
Plane lumaPlane(img.Image image) {
  final plane = Plane(image.width, image.height);
  final values = plane.values;
  final data = image.data;
  if (data is img.ImageDataUint8 && image.numChannels == 1) {
    final bytes = data.data;
    for (var i = 0; i < values.length; i++) {
      values[i] = bytes[i].toDouble();
    }
    return plane;
  }
  if (data is img.ImageDataUint8 && image.numChannels >= 3) {
    final bytes = data.data;
    final channels = image.numChannels;
    var byteIndex = 0;
    for (var i = 0; i < values.length; i++) {
      values[i] = 0.299 * bytes[byteIndex] +
          0.587 * bytes[byteIndex + 1] +
          0.114 * bytes[byteIndex + 2];
      byteIndex += channels;
    }
    return plane;
  }
  var index = 0;
  for (var y = 0; y < image.height; y++) {
    for (var x = 0; x < image.width; x++) {
      final pixel = image.getPixel(x, y);
      values[index++] = 0.299 * pixel.r + 0.587 * pixel.g + 0.114 * pixel.b;
    }
  }
  return plane;
}

/// Separable box blur with an integral image (O(1) per pixel).
Plane boxBlur(Plane source, int radius) {
  if (radius <= 0) return source.clone();
  final w = source.width;
  final h = source.height;
  final stride = w + 1;
  final integral = Float64List(stride * (h + 1));
  for (var y = 0; y < h; y++) {
    var rowSum = 0.0;
    for (var x = 0; x < w; x++) {
      rowSum += source.values[y * w + x];
      integral[(y + 1) * stride + (x + 1)] = integral[y * stride + (x + 1)] + rowSum;
    }
  }
  final out = Plane(w, h);
  for (var y = 0; y < h; y++) {
    final y0 = math.max(0, y - radius);
    final y1 = math.min(h - 1, y + radius);
    for (var x = 0; x < w; x++) {
      final x0 = math.max(0, x - radius);
      final x1 = math.min(w - 1, x + radius);
      final area = (x1 - x0 + 1) * (y1 - y0 + 1);
      final sum = integral[(y1 + 1) * stride + (x1 + 1)] -
          integral[y0 * stride + (x1 + 1)] -
          integral[(y1 + 1) * stride + x0] +
          integral[y0 * stride + x0];
      out.values[y * w + x] = sum / area;
    }
  }
  return out;
}

/// Separable grayscale dilation (bright features grow).
Plane dilate(Plane source, int radius) => _rankFilter(source, radius, grow: true);

/// Separable grayscale erosion (dark features grow).
Plane erode(Plane source, int radius) => _rankFilter(source, radius, grow: false);

Plane _rankFilter(Plane source, int radius, {required bool grow}) {
  if (radius <= 0) return source.clone();
  final w = source.width;
  final h = source.height;
  final horizontal = Plane(w, h);
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      var best = grow ? -1.0 : 256.0;
      final from = math.max(0, x - radius);
      final to = math.min(w - 1, x + radius);
      for (var k = from; k <= to; k++) {
        final value = source.values[y * w + k];
        best = grow ? math.max(best, value) : math.min(best, value);
      }
      horizontal.values[y * w + x] = best;
    }
  }
  final out = Plane(w, h);
  for (var y = 0; y < h; y++) {
    final from = math.max(0, y - radius);
    final to = math.min(h - 1, y + radius);
    for (var x = 0; x < w; x++) {
      var best = grow ? -1.0 : 256.0;
      for (var k = from; k <= to; k++) {
        final value = horizontal.values[k * w + x];
        best = grow ? math.max(best, value) : math.min(best, value);
      }
      out.values[y * w + x] = best;
    }
  }
  return out;
}

/// 3x3 median filter: removes salt-and-pepper speckle while keeping edges.
Plane median3(Plane source) {
  final w = source.width;
  final h = source.height;
  final out = Plane(w, h);
  final window = Float32List(9);
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      var count = 0;
      for (var dy = -1; dy <= 1; dy++) {
        final sy = (y + dy).clamp(0, h - 1);
        for (var dx = -1; dx <= 1; dx++) {
          final sx = (x + dx).clamp(0, w - 1);
          window[count++] = source.values[sy * w + sx];
        }
      }
      window.sort();
      out.values[y * w + x] = window[4];
    }
  }
  return out;
}

/// Variance of the 4-neighbour Laplacian, the sharpness metric (PRD F5.1).
///
/// Sampled on a grid so a 12 MP capture does not stall the isolate.
double laplacianVariance(Plane source, {int step = 2}) {
  final w = source.width;
  final h = source.height;
  if (w < 3 || h < 3) return 0;
  var sum = 0.0;
  var sumSquares = 0.0;
  var count = 0;
  for (var y = 1; y < h - 1; y += step) {
    for (var x = 1; x < w - 1; x += step) {
      final center = source.values[y * w + x];
      final laplacian = 4 * center -
          source.values[y * w + x - 1] -
          source.values[y * w + x + 1] -
          source.values[(y - 1) * w + x] -
          source.values[(y + 1) * w + x];
      sum += laplacian;
      sumSquares += laplacian * laplacian;
      count++;
    }
  }
  if (count == 0) return 0;
  final mean = sum / count;
  return math.max(0, sumSquares / count - mean * mean);
}

/// Value at [fraction] (0..1) of the histogram, sampled for speed.
double percentile(Plane source, double fraction) {
  final values = <double>[];
  final step = math.max(1, source.values.length ~/ 60000);
  for (var i = 0; i < source.values.length; i += step) {
    values.add(source.values[i]);
  }
  values.sort();
  final index = ((values.length - 1) * fraction).round().clamp(0, values.length - 1);
  return values[index];
}

/// Otsu's threshold: the split that maximises between-class variance.
int otsuThreshold(Plane source) {
  final histogram = List<int>.filled(256, 0);
  for (final value in source.values) {
    histogram[value.round().clamp(0, 255)]++;
  }
  final total = source.values.length;
  var sumAll = 0.0;
  for (var i = 0; i < 256; i++) {
    sumAll += i * histogram[i];
  }
  var sumBackground = 0.0;
  var weightBackground = 0;
  var bestVariance = -1.0;
  var bestThreshold = 128;
  for (var t = 0; t < 256; t++) {
    weightBackground += histogram[t];
    if (weightBackground == 0) continue;
    final weightForeground = total - weightBackground;
    if (weightForeground == 0) break;
    sumBackground += t * histogram[t];
    final meanBackground = sumBackground / weightBackground;
    final meanForeground = (sumAll - sumBackground) / weightForeground;
    final variance = weightBackground *
        weightForeground *
        (meanBackground - meanForeground) *
        (meanBackground - meanForeground);
    if (variance > bestVariance) {
      bestVariance = variance;
      bestThreshold = t;
    }
  }
  return bestThreshold;
}

/// Sauvola local adaptive threshold (used by the Document and Handwriting modes).
///
/// Returns 255 for paper and 0 for ink, so the result is already paper-white.
Plane sauvola(Plane source, {required int window, required double k}) {
  final radius = math.max(1, window ~/ 2);
  final mean = boxBlur(source, radius);
  final squares = Plane(source.width, source.height);
  for (var i = 0; i < source.values.length; i++) {
    final value = source.values[i];
    squares.values[i] = value * value;
  }
  final meanSquares = boxBlur(squares, radius);
  final out = Plane(source.width, source.height);
  for (var i = 0; i < source.values.length; i++) {
    final localMean = mean.values[i];
    final variance = math.max(0.0, meanSquares.values[i] - localMean * localMean);
    final localStd = math.sqrt(variance);
    // Sauvola: T = m * (1 + k * (s / R - 1)), R = 128 for 8-bit input.
    final threshold = localMean * (1 + k * (localStd / 128 - 1));
    out.values[i] = source.values[i] > threshold ? 255 : 0;
  }
  return out;
}

/// Soft Sauvola: same local threshold, but the result ramps between ink and
/// paper over a luminance band instead of snapping to 0/255.
///
/// Hard thresholding throws away everything within a few grey levels of the
/// threshold, which is exactly where faint pencil, thin pen and paper tone live:
/// the page comes out as flat glaring white with half the writing missing. The
/// ramp keeps those midtones while still pushing the paper clean.
Plane sauvolaSoft(
  Plane source, {
  required int window,
  required double k,
  double band = 30,
  double paper = 240,
  double ink = 34,
  double toneMix = 0.18,
}) {
  final radius = math.max(1, window ~/ 2);
  final mean = boxBlur(source, radius);
  final squares = Plane(source.width, source.height);
  for (var i = 0; i < source.values.length; i++) {
    final value = source.values[i];
    squares.values[i] = value * value;
  }
  final meanSquares = boxBlur(squares, radius);
  final span = math.max(1.0, band * 2);
  final out = Plane(source.width, source.height);
  for (var i = 0; i < source.values.length; i++) {
    final localMean = mean.values[i];
    final variance = math.max(0.0, meanSquares.values[i] - localMean * localMean);
    final localStd = math.sqrt(variance);
    final threshold = localMean * (1 + k * (localStd / 128 - 1));
    final ramp = ((source.values[i] - (threshold - band)) / span).clamp(0.0, 1.0);
    final smooth = ramp * ramp * (3 - 2 * ramp);
    final level = ink + (paper - ink) * smooth;
    out.values[i] = (level * (1 - toneMix) + source.values[i] * toneMix).clamp(0.0, 255.0);
  }
  return out;
}

/// Linear contrast stretch between two percentiles.
Plane contrastStretch(Plane source, {double clipFraction = 0.01}) {
  final low = percentile(source, clipFraction);
  final high = percentile(source, 1 - clipFraction);
  final range = math.max(1.0, high - low);
  final out = Plane(source.width, source.height);
  for (var i = 0; i < source.values.length; i++) {
    out.values[i] = ((source.values[i] - low) / range * 255).clamp(0.0, 255.0);
  }
  return out;
}

/// Unsharp mask: `source + amount * (source - blur)`.
Plane unsharpMask(Plane source, {required double amount, int radius = 2}) {
  final blurred = boxBlur(source, radius);
  final out = Plane(source.width, source.height);
  for (var i = 0; i < source.values.length; i++) {
    final value = source.values[i] + amount * (source.values[i] - blurred.values[i]);
    out.values[i] = value.clamp(0.0, 255.0);
  }
  return out;
}

/// Local contrast boost (a cheap stand-in for CLAHE on the luminance channel).
Plane localContrast(Plane source, {required double strength, required int window}) {
  final radius = math.max(1, window ~/ 2);
  final mean = boxBlur(source, radius);
  final out = Plane(source.width, source.height);
  for (var i = 0; i < source.values.length; i++) {
    final local = mean.values[i];
    final delta = source.values[i] - local;
    out.values[i] = (local + delta * strength).clamp(0.0, 255.0);
  }
  return out;
}

/// Writes a single-channel plane into a fresh grayscale RGB image.
img.Image planeToImage(Plane plane) {
  final image = img.Image(width: plane.width, height: plane.height, numChannels: 3);
  final data = image.data;
  if (data is img.ImageDataUint8) {
    final bytes = data.data;
    var byteIndex = 0;
    for (final value in plane.values) {
      final level = value.clamp(0.0, 255.0).round();
      bytes[byteIndex++] = level;
      bytes[byteIndex++] = level;
      bytes[byteIndex++] = level;
    }
    return image;
  }
  for (var y = 0; y < plane.height; y++) {
    for (var x = 0; x < plane.width; x++) {
      final value = plane.values[y * plane.width + x].clamp(0.0, 255.0).round();
      image.setPixelRgb(x, y, value, value, value);
    }
  }
  return image;
}
