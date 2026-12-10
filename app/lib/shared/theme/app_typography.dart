import 'package:flutter/material.dart';

/// Two families: Giphurs for everything on screen, and the hand-written Caveat
/// for the splash wordmark only.
abstract final class AppType {
  static const String sans = 'Giphurs';
  static const String handwriting = 'Caveat';

  static List<FontVariation> _wght(double weight) => [FontVariation('wght', weight)];

  /// Headings: Giphurs at its bold weight, slightly tightened.
  static TextStyle display(double size, {Color? color}) => TextStyle(
        fontFamily: sans,
        fontSize: size,
        height: 1.1,
        letterSpacing: size >= 26 ? -0.6 : -0.3,
        color: color,
        fontWeight: FontWeight.w700,
        fontVariations: _wght(700),
      );

  static TextStyle body(
    double size, {
    Color? color,
    double weight = 400,
    double height = 1.45,
  }) =>
      TextStyle(
        fontFamily: sans,
        fontSize: size,
        height: height,
        color: color,
        fontWeight: FontWeight.w400,
        fontVariations: _wght(weight),
      );

  static TextStyle caption(Color? color) => body(13, color: color, height: 1.35);

  static TextStyle button({Color color = Colors.white}) =>
      body(16, color: color, weight: 600, height: 1.1);

  static TextStyle number(double size, {Color? color}) =>
      body(size, color: color, weight: 600, height: 1.0);

  static TextStyle label({Color? color}) =>
      body(14, color: color, weight: 500, height: 1.2);

  /// The hand-written style. Splash screen only.
  static TextStyle hand(double size, {Color? color}) => TextStyle(
        fontFamily: handwriting,
        fontSize: size,
        height: 1.1,
        color: color,
        fontWeight: FontWeight.w700,
      );
}
