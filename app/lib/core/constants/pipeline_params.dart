/// Every threshold, kernel size and weight used by the pipeline.
///
/// Nothing in the app may hard-code a magic number: this file is the Dart half
/// of the contract, `app/native/include/scribbl_cv.h` is the C++ half, and
/// `prototypes/scribbl_cv/params.py` is the Python half. Keep all three in sync.
abstract final class PipelineParams {
  // --- Page detection -------------------------------------------------------
  /// Long side of the frame used for live detection (~480 px per the plan).
  static const int detectLongSide = 480;

  /// Gaussian blur applied before edge detection.
  static const int detectBlurRadius = 2;

  /// Sobel magnitude threshold, relative to the mean gradient.
  static const double detectEdgeRelThreshold = 0.45;

  /// Fraction of the frame a candidate quad must cover.
  static const double detectMinAreaRatio = 0.20;

  /// `approxPolyDP` tolerance as a fraction of the quad perimeter.
  static const double detectPolyEpsilon = 0.02;

  /// Corner motion (in detection-frame pixels) below which the quad is "steady".
  static const double detectStablePixelDelta = 2.5;

  /// Consecutive steady frames required before auto-capture fires.
  static const int detectStableFrames = 8;

  /// Exponential moving average factor for corner smoothing (0 = frozen).
  static const double cornerSmoothing = 0.35;

  /// Minimum confidence before the overlay is drawn as "locked on".
  static const double detectMinConfidence = 0.55;

  // --- Perspective warp -----------------------------------------------------
  /// Aspect ratio clamp for the warped output.
  static const double warpMinAspect = 0.25;
  static const double warpMaxAspect = 4.0;

  /// Long side of the stored warped page.
  ///
  /// A phone screen shows the page at roughly 1100 px wide, so 1600 px keeps
  /// text crisp while cutting the warp, background estimate and threshold work
  /// to about half of what a 2200 px pass costs.
  static const int warpLongSide = 1600;

  // --- Shadow removal -------------------------------------------------------
  /// Dilation passes used to erase text before estimating the background.
  static const int shadowDilatePasses = 3;
  static const int shadowDilateRadius = 3;

  /// Blur radius of the background estimate (large, smooth).
  static const int shadowBlurRadius = 16;

  /// Floor for the background divisor, avoiding division by near-zero.
  static const double shadowMinDivisor = 8.0;

  // --- Enhancement ----------------------------------------------------------
  /// Sauvola window (must be odd) and dynamic range constant.
  static const int sauvolaWindow = 25;
  static const double sauvolaK = 0.20;

  /// Soft Sauvola output: the luminance band around the threshold that ramps
  /// between ink and paper, so light pencil and grey tones survive instead of
  /// snapping to pure white.
  static const double sauvolaSoftBand = 30;

  /// Paper and ink levels of the soft ramp. Paper is deliberately just under
  /// white: 255 reads as blown out on a phone screen.
  static const double sauvolaPaperLevel = 240;
  static const double sauvolaInkLevel = 34;

  /// Share of the original (shadow-corrected) tone kept in the output.
  static const double sauvolaToneMix = 0.18;

  /// Contrast stretch percentile clip.
  static const double contrastClipFraction = 0.01;

  /// Unsharp mask amount for the Color mode (1.0 = none).
  static const double unsharpAmount = 0.6;

  /// CLAHE-ish tile strength for the Color mode.
  static const double claheStrength = 1.4;

  // --- Sticker --------------------------------------------------------------
  /// Ink mask cutoff on the 0..255 luminance scale.
  static const double stickerDefaultCutoff = 58;

  /// Edge feathering, as a fraction of the image long side.
  static const double stickerDefaultSoftness = 20;

  /// Connected components smaller than this (fraction of the quad area) are specks.
  static const double stickerMinComponentRatio = 0.00002;

  /// Padding around the exported sticker, as a fraction of the crop.
  static const double stickerPadding = 0.04;

  // --- Board registration ---------------------------------------------------
  static const int orbFeatures = 2000;
  static const double matchRatio = 0.75;
  static const double ransacReprojection = 3.0;
  static const int ransacMinInliers = 30;

  /// Absolute luminance delta that counts as changed content on a board.
  static const int boardDiffThreshold = 28;

  /// Change regions below this fraction of the board are dropped as noise.
  static const double boardMinRegionRatio = 0.00008;

  // --- Quality score --------------------------------------------------------
  /// Weights must sum to 1.0 (40/30/20/10 per the PRD).
  static const double weightSharpness = 0.40;
  static const double weightLighting = 0.30;
  static const double weightCorners = 0.20;
  static const double weightSkew = 0.10;

  /// Laplacian variance range mapped to 0..100 (log10 of the raw values).
  static const double sharpnessScoreMin = 30;
  static const double sharpnessScoreMax = 4000;

  /// Background standard deviation (relative to its mean) that scores zero.
  static const double lightingScoreZeroAt = 0.42;

  /// Degrees of residual skew that scores zero.
  static const double skewScoreZeroAtDegrees = 12;

  // --- Processing safety ----------------------------------------------------
  /// Refuse anything larger than this many pixels (100 MP).
  static const int maxInputPixels = 100000000;

  /// Long side used for the interactive preview while sliders move.
  static const int previewLongSide = 720;

  /// Long side of the stage images written for X-Ray Mode. They are only
  /// inspected on a phone, so full-resolution encodes are wasted work.
  static const int stageLongSide = 900;
}
