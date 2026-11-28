import 'package:flutter/material.dart';
import 'veto_colors.dart';

/// Veto type system — three voices, all bundled (no runtime font downloads):
///
/// * **Big Shoulders** — condensed civic display face for headlines and big
///   numbers. Loud, like a stamp or a public notice.
/// * **Plex** (IBM Plex Sans) — calm body copy.
/// * **PlexMono** — small uppercase labels, metadata and receipts.
class VetoTypography {
  VetoTypography._();

  static const String display = 'BigShoulders';
  static const String body = 'Plex';
  static const String mono = 'PlexMono';

  /// Big headline, e.g. screen titles.
  static const TextStyle headline = TextStyle(
    fontFamily: display,
    fontSize: 40,
    height: 1.0,
    fontWeight: FontWeight.w900,
    color: VetoColors.bone,
    letterSpacing: 0.2,
  );

  /// Card / sheet titles.
  static const TextStyle title = TextStyle(
    fontFamily: display,
    fontSize: 26,
    height: 1.05,
    fontWeight: FontWeight.w800,
    color: VetoColors.bone,
    letterSpacing: 0.3,
  );

  /// Uppercase mono label: "01 — FOCUS PROFILES".
  static const TextStyle label = TextStyle(
    fontFamily: mono,
    fontSize: 11,
    height: 1.3,
    fontWeight: FontWeight.w500,
    color: VetoColors.boneDim,
    letterSpacing: 1.6,
  );

  static const TextStyle bodyText = TextStyle(
    fontFamily: body,
    fontSize: 15,
    height: 1.45,
    fontWeight: FontWeight.w400,
    color: VetoColors.boneDim,
  );

  static const TextStyle bodyStrong = TextStyle(
    fontFamily: body,
    fontSize: 15,
    height: 1.35,
    fontWeight: FontWeight.w600,
    color: VetoColors.bone,
  );

  /// Numbers in stats tiles.
  static const TextStyle figure = TextStyle(
    fontFamily: display,
    fontSize: 34,
    height: 1.0,
    fontWeight: FontWeight.w800,
    color: VetoColors.bone,
  );

  static TextTheme get textTheme {
    return const TextTheme(
      displayLarge: TextStyle(fontFamily: display, fontSize: 56, fontWeight: FontWeight.w900, height: 1.0),
      displayMedium: TextStyle(fontFamily: display, fontSize: 44, fontWeight: FontWeight.w900, height: 1.0),
      displaySmall: TextStyle(fontFamily: display, fontSize: 36, fontWeight: FontWeight.w800, height: 1.05),
      headlineLarge: TextStyle(fontFamily: display, fontSize: 34, fontWeight: FontWeight.w800, height: 1.05),
      headlineMedium: TextStyle(fontFamily: display, fontSize: 28, fontWeight: FontWeight.w800, height: 1.1, letterSpacing: 0.3),
      headlineSmall: TextStyle(fontFamily: display, fontSize: 24, fontWeight: FontWeight.w800, height: 1.1, letterSpacing: 0.3),
      titleLarge: TextStyle(fontFamily: body, fontSize: 20, fontWeight: FontWeight.w600, height: 1.3),
      titleMedium: TextStyle(fontFamily: body, fontSize: 16, fontWeight: FontWeight.w600, height: 1.35),
      titleSmall: TextStyle(fontFamily: body, fontSize: 14, fontWeight: FontWeight.w600, height: 1.35),
      bodyLarge: TextStyle(fontFamily: body, fontSize: 17, fontWeight: FontWeight.w400, height: 1.5),
      bodyMedium: TextStyle(fontFamily: body, fontSize: 15, fontWeight: FontWeight.w400, height: 1.45),
      bodySmall: TextStyle(fontFamily: body, fontSize: 13, fontWeight: FontWeight.w400, height: 1.4),
      labelLarge: TextStyle(fontFamily: body, fontSize: 15, fontWeight: FontWeight.w600, height: 1.3),
      labelMedium: TextStyle(fontFamily: mono, fontSize: 12, fontWeight: FontWeight.w500, height: 1.3, letterSpacing: 1.2),
      labelSmall: TextStyle(fontFamily: mono, fontSize: 11, fontWeight: FontWeight.w500, height: 1.3, letterSpacing: 1.4),
    );
  }
}
