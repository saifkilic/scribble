import 'package:flutter/material.dart';

/// Scribbl colour palette ("Crimson").
///
/// One crimson accent over near-white paper in light mode, and the same
/// crimson lifted to a readable red on near-black in dark mode. Green, amber
/// and red are status colours only and always travel with an icon.
///
/// The camera screens never change with the theme: a dark viewfinder is dark
/// in both modes, so their chrome lives in the `camera*` tokens.
abstract final class AppColors {
  // ---------------------------------------------------------------- light ---
  static const Color paper = Color(0xFFFAFAFB); // background
  static const Color card = Color(0xFFFFFFFF); // surface
  static const Color cardBorder = Color(0xFFE6E6EA); // outline
  static const Color divider = Color(0xFFE6E6EA);
  static const Color pill = Color(0xFFF3F3F5); // variant

  static const Color ink = Color(0xFF15151A); // text
  static const Color inkSecondary = Color(0xFF5C5C66); // secondary text
  static const Color inkTertiary = Color(0xFF8A8A94);

  static const Color berry = Color(0xFFC8102E); // primary
  static const Color berryPressed = Color(0xFFA30D26);
  static const Color berrySoft = Color(0xFFFDECEF); // tint

  /// Accent for progress, rings, tab indicators and status dots.
  static const Color blush = Color(0xFFC8102E);

  static const Color success = Color(0xFF1E8E4E);
  static const Color successSoft = Color(0xFFE3F4EA);
  static const Color warning = Color(0xFFF5A524);
  static const Color warningSoft = Color(0xFFFFF3DC);
  static const Color error = Color(0xFFD32F2F);
  static const Color errorSoft = Color(0xFFFCE8E8);
  static const Color info = Color(0xFF0288D1);

  // ----------------------------------------------------------------- dark ---
  static const Color chalkboard = Color(0xFF121214); // background
  static const Color chalkCard = Color(0xFF1C1C1F); // surface
  static const Color chalkRaised = Color(0xFF232327); // raised surface
  static const Color chalkVariant = Color(0xFF2A2A2E); // variant
  static const Color chalkBorder = Color(0xFF35353A); // outline

  static const Color chalkText = Color(0xFFF2F2F4); // text
  static const Color chalkSecondary = Color(0xFFB4B4BC); // secondary text
  static const Color chalkTertiary = Color(0xFF7A7A84); // tertiary text

  static const Color berryDark = Color(0xFFE0314B); // primary
  static const Color berryDarkPressed = Color(0xFFC4253D);
  static const Color berrySoftDark = Color(0xFF3A1A20); // tint
  static const Color blushDark = Color(0xFFE0314B);
  static const Color linkDark = Color(0xFFFF5C73);

  static const Color chalkSuccess = Color(0xFF3DDC84);
  static const Color chalkSuccessSoft = Color(0xFF173326);
  static const Color chalkWarning = Color(0xFFFFB84D);
  static const Color chalkWarningSoft = Color(0xFF3A2C10);
  static const Color chalkError = Color(0xFFFF6B6B);
  static const Color chalkErrorSoft = Color(0xFF3A1A1A);
  static const Color chalkInfo = Color(0xFF29B6F6);

  // --------------------------------------------------------------- camera ---
  /// Camera chrome is fixed: the viewfinder is dark in both themes.
  static const Color cameraChrome = Color(0xFF121214);
  static const Color cameraScrim = Color(0x59000000);
  static const Color cameraChipActive = Color(0xFFC8102E);
  static const Color cameraShutter = Color(0xFFE0314B);
  static const Color cameraGauge = Color(0xFF29B6F6); // quality gauge and dot
  static const Color cameraOutline = Color(0xFF2E9E5B); // detected page
  static const Color cameraGlare = Color(0xFFF5A524);
  static const Color cameraBlob = Color(0x73FF3B30);

  // ---------------------------------------------------------- misc / decor ---
  /// Board around a phone frame in the reference artboards.
  static const Color artboard = Color(0xFFF3F3F5);

  /// Cards are flat in the design: 1 px border, no drop shadow.
  static const List<BoxShadow> cardShadow = [];
}

/// The theme-aware view of [AppColors].
///
/// Read it as `context.col.ink`; it always matches the current brightness, so a
/// screen does not have to branch on `isDark` for its neutral colours.
@immutable
final class AppPalette {
  const AppPalette({
    required this.paper,
    required this.card,
    required this.raised,
    required this.border,
    required this.divider,
    required this.pill,
    required this.ink,
    required this.secondary,
    required this.tertiary,
    required this.primary,
    required this.primaryPressed,
    required this.primarySoft,
    required this.accent,
    required this.danger,
    required this.warning,
    required this.success,
  });

  final Color paper;
  final Color card;
  final Color raised;
  final Color border;
  final Color divider;
  final Color pill;
  final Color ink;
  final Color secondary;
  final Color tertiary;
  final Color primary;
  final Color primaryPressed;
  final Color primarySoft;
  final Color accent;
  final Color danger;
  final Color warning;
  final Color success;

  static const AppPalette light = AppPalette(
    paper: AppColors.paper,
    card: AppColors.card,
    raised: AppColors.card,
    border: AppColors.cardBorder,
    divider: AppColors.divider,
    pill: AppColors.pill,
    ink: AppColors.ink,
    secondary: AppColors.inkSecondary,
    tertiary: AppColors.inkTertiary,
    primary: AppColors.berry,
    primaryPressed: AppColors.berryPressed,
    primarySoft: AppColors.berrySoft,
    accent: AppColors.blush,
    danger: AppColors.error,
    warning: AppColors.warning,
    success: AppColors.success,
  );

  static const AppPalette dark = AppPalette(
    paper: AppColors.chalkboard,
    card: AppColors.chalkCard,
    raised: AppColors.chalkRaised,
    border: AppColors.chalkBorder,
    divider: AppColors.chalkVariant,
    pill: AppColors.chalkVariant,
    ink: AppColors.chalkText,
    secondary: AppColors.chalkSecondary,
    tertiary: AppColors.chalkTertiary,
    primary: AppColors.berryDark,
    primaryPressed: AppColors.berryDarkPressed,
    primarySoft: AppColors.berrySoftDark,
    accent: AppColors.blushDark,
    danger: AppColors.chalkError,
    warning: AppColors.chalkWarning,
    success: AppColors.chalkSuccess,
  );

  static AppPalette of(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? dark : light;
}

extension AppPaletteContext on BuildContext {
  /// The colours of the current theme: `context.col.ink`.
  AppPalette get col => AppPalette.of(this);
}
