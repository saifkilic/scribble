import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Two families only: a hand-drawn marker font for headings and mascot speech,
/// and a geometric sans for body copy, buttons, numbers and captions.
abstract final class AppType {
  static const String marker = 'Caveat';
  static const String sans = 'Inter';

  static List<FontVariation> _wght(double weight) => [FontVariation('wght', weight)];

  static TextStyle display(double size, {Color color = AppColors.ink}) => TextStyle(
        fontFamily: marker,
        fontSize: size,
        height: 1.12,
        color: color,
        fontWeight: FontWeight.w700,
        fontVariations: _wght(700),
      );

  static TextStyle body(
    double size, {
    Color color = AppColors.ink,
    double weight = 400,
    double height = 1.45,
  }) =>
      TextStyle(
        fontFamily: sans,
        fontSize: size,
        height: height,
        color: color,
        fontVariations: _wght(weight),
      );

  static TextStyle caption(Color color) => body(13, color: color, height: 1.35);

  static TextStyle button({Color color = Colors.white}) =>
      body(16, color: color, weight: 600, height: 1.1);

  static TextStyle number(double size, {Color color = AppColors.ink}) =>
      body(size, color: color, weight: 600, height: 1.0);

  static TextStyle label({Color color = AppColors.ink}) =>
      body(14, color: color, weight: 500, height: 1.2);
}
