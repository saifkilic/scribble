import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_typography.dart';

abstract final class AppTheme {
  static ThemeData light() {
    const scheme = ColorScheme(
      brightness: Brightness.light,
      primary: AppColors.berry,
      onPrimary: Colors.white,
      secondary: AppColors.ink,
      onSecondary: Colors.white,
      error: AppColors.error,
      onError: Colors.white,
      surface: AppColors.paper,
      onSurface: AppColors.ink,
      surfaceContainerHighest: AppColors.card,
      outline: AppColors.cardBorder,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: AppColors.paper,
      canvasColor: AppColors.paper,
      splashFactory: InkSparkle.splashFactory,
      dividerColor: AppColors.divider,
      textTheme: _textTheme(AppColors.ink, AppColors.inkSecondary),
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.paper,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        iconTheme: const IconThemeData(color: AppColors.ink, size: 22),
        titleTextStyle: AppType.display(27, color: AppColors.ink),
      ),
      tabBarTheme: const TabBarThemeData(
        labelColor: AppColors.ink,
        unselectedLabelColor: AppColors.inkSecondary,
        indicatorColor: AppColors.blush,
        indicatorSize: TabBarIndicatorSize.label,
        dividerColor: Colors.transparent,
        labelStyle: TextStyle(fontFamily: AppType.sans, fontSize: 14, fontWeight: FontWeight.w600),
        unselectedLabelStyle: TextStyle(fontFamily: AppType.sans, fontSize: 14),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          backgroundColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.selected) ? AppColors.berry : AppColors.berrySoft,
          ),
          foregroundColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.selected) ? Colors.white : AppColors.ink,
          ),
          side: const WidgetStatePropertyAll(BorderSide(color: Colors.transparent)),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.ink,
        contentTextStyle: AppType.body(14, color: Colors.white),
        behavior: SnackBarBehavior.floating,
        shape: const StadiumBorder(),
        insetPadding: const EdgeInsets.all(16),
      ),
      sliderTheme: SliderThemeData(
        trackHeight: 4,
        activeTrackColor: AppColors.blush,
        inactiveTrackColor: AppColors.berrySoft,
        thumbColor: Colors.white,
        overlayColor: AppColors.berrySoft,
        thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 9, elevation: 0),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: const WidgetStatePropertyAll(Colors.white),
        trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected) ? AppColors.berry : AppColors.pill,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.berry,
          textStyle: AppType.body(15, color: AppColors.berry, weight: 600),
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
      ),
      dialogTheme: const DialogThemeData(
        backgroundColor: AppColors.card,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(24))),
      ),
    );
  }

  static ThemeData dark() {
    const scheme = ColorScheme(
      brightness: Brightness.dark,
      primary: AppColors.berryDark,
      onPrimary: Colors.white,
      secondary: AppColors.chalkText,
      onSecondary: AppColors.chalkboard,
      error: AppColors.chalkError,
      onError: AppColors.chalkboard,
      surface: AppColors.chalkboard,
      onSurface: AppColors.chalkText,
      surfaceContainerHighest: AppColors.chalkCard,
      outline: AppColors.chalkBorder,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: AppColors.chalkboard,
      canvasColor: AppColors.chalkboard,
      dividerColor: AppColors.chalkVariant,
      textTheme: _textTheme(AppColors.chalkText, AppColors.chalkSecondary),
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.chalkboard,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        iconTheme: const IconThemeData(color: AppColors.chalkText, size: 22),
        titleTextStyle: AppType.display(27, color: AppColors.chalkText),
      ),
      tabBarTheme: const TabBarThemeData(
        labelColor: AppColors.chalkText,
        unselectedLabelColor: AppColors.chalkSecondary,
        indicatorColor: AppColors.blushDark,
        indicatorSize: TabBarIndicatorSize.label,
        dividerColor: Colors.transparent,
        labelStyle: TextStyle(fontFamily: AppType.sans, fontSize: 14, fontWeight: FontWeight.w600),
        unselectedLabelStyle: TextStyle(fontFamily: AppType.sans, fontSize: 14),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          backgroundColor: WidgetStateProperty.resolveWith(
            (states) =>
                states.contains(WidgetState.selected) ? AppColors.berryDark : AppColors.chalkVariant,
          ),
          foregroundColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.selected) ? Colors.white : AppColors.chalkText,
          ),
          side: const WidgetStatePropertyAll(BorderSide(color: Colors.transparent)),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.chalkText,
        contentTextStyle: AppType.body(14, color: AppColors.chalkboard),
        behavior: SnackBarBehavior.floating,
        shape: const StadiumBorder(),
        insetPadding: const EdgeInsets.all(16),
      ),
      sliderTheme: SliderThemeData(
        trackHeight: 4,
        activeTrackColor: AppColors.blushDark,
        inactiveTrackColor: AppColors.chalkVariant,
        thumbColor: AppColors.chalkText,
        overlayColor: AppColors.chalkVariant,
        thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 9),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.berryDark,
          textStyle: AppType.body(15, color: AppColors.berryDark, weight: 600),
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.chalkCard,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      ),
      dialogTheme: const DialogThemeData(
        backgroundColor: AppColors.chalkCard,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(24))),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: const WidgetStatePropertyAll(Colors.white),
        trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected) ? AppColors.berryDark : AppColors.chalkVariant,
        ),
      ),
    );
  }

  static TextTheme _textTheme(Color primary, Color secondary) => TextTheme(
        displayLarge: AppType.display(40, color: primary),
        displayMedium: AppType.display(32, color: primary),
        headlineSmall: AppType.body(22, color: primary, weight: 600),
        titleMedium: AppType.body(17, color: primary, weight: 600),
        bodyLarge: AppType.body(16, color: primary),
        bodyMedium: AppType.body(14, color: secondary),
        labelLarge: AppType.button(),
        labelSmall: AppType.caption(secondary),
      );
}
