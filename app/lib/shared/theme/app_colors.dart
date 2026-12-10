import 'package:flutter/material.dart';

/// The palette taken from `docs/Scribbl, first screens.pdf`.
///
/// The PDF is the source of truth: a light lavender screen, ink text, a deep
/// berry primary, a blush secondary for progress and highlights, and a black
/// dark theme that keeps the same berry accent. Green, red and amber are status
/// colours only and always travel with an icon.
abstract final class AppColors {
  // Screen (light)
  static const Color paper = Color(0xFFF1EDF2);
  static const Color ink = Color(0xFF14111A);
  static const Color inkSecondary = Color(0xFF5E5866);

  // Berry primary (buttons, active chips, selected states)
  static const Color berry = Color(0xFF7C1E56);
  static const Color berryPressed = Color(0xFF631543);
  static const Color berrySoft = Color(0xFFFBDDE6);

  /// Blush used for progress, rings, tab indicators and status dots.
  static const Color blush = Color(0xFFD93E5F);

  /// Inactive pill background (camera chips, "Before" label).
  static const Color pill = Color(0xFFE7E2EA);

  // Surfaces (light)
  static const Color card = Color(0xFFFFFFFF);
  static const Color cardBorder = Color(0xFFECE7EF);
  static const Color divider = Color(0xFFE4DFE8);

  /// Board around a phone frame in the reference artboards.
  static const Color artboard = Color(0xFFE4E0E8);

  // Status
  static const Color success = Color(0xFF22A05A);
  static const Color successSoft = Color(0xFFE3F5EA);
  static const Color error = Color(0xFFD93E5F);
  static const Color errorSoft = Color(0xFFFBE2E7);
  static const Color warning = Color(0xFFE9A33C);
  static const Color warningSoft = Color(0xFFFDF0DA);
  static const Color info = Color(0xFF2F5BEA);

  // Dark theme: black background, near-black cards, the same berry accent.
  static const Color chalkboard = Color(0xFF000000);
  static const Color chalkCard = Color(0xFF141414);
  static const Color chalkBorder = Color(0xFF2C2C2C);
  static const Color chalkText = Color(0xFFF6F1F6);
  static const Color chalkSecondary = Color(0xFFA8A1AD);
  static const Color chalkSuccess = Color(0xFF4CC38A);
  static const Color chalkError = Color(0xFFFF7A8E);

  /// Scrim used over the live camera preview.
  static const Color cameraScrim = Color(0x59000000);

  /// Camera chrome: near-black behind the controls and the live preview.
  static const Color cameraChrome = Color(0xFF14111A);

  /// Cards are flat in the reference design: 1 px border, no drop shadow.
  static const List<BoxShadow> cardShadow = [];
}
