import 'package:flutter/painting.dart';

/// Veto's palette — "red ink on black paper".
///
/// A veto is a refusal you stamp. The whole app is built from three things:
/// warm ink-black paper, bone-white type, and one signal vermilion that only
/// ever means *vetoed / locked / stop*. Three quieter inks tag the other kinds
/// of data so each screen reads at a glance:
///
///   veto    vermilion  — lockdowns, blocks, primary actions
///   amber   ochre      — time & schedules (planner, limits, coins)
///   sage    green      — reclaimed time, completed, success
///   lilac   violet     — night & calm (bedtime, sounds)
class VetoColors {
  VetoColors._();

  // ── Paper (surfaces) ──
  static const Color ink = Color(0xFF0C0B0A);
  static const Color inkRaised = Color(0xFF151311);
  static const Color inkHigh = Color(0xFF1D1A17);
  static const Color inkHigher = Color(0xFF27231F);
  static const Color rule = Color(0xFF2B2723); // hairlines
  static const Color ruleStrong = Color(0xFF3B3631);

  // ── Type ──
  static const Color bone = Color(0xFFEEE7DB);
  static const Color boneDim = Color(0xFFA39B8F);
  static const Color boneFaint = Color(0xFF6B645B);
  static const Color bone70 = Color(0xB3EEE7DB);
  static const Color bone60 = Color(0x99EEE7DB);
  static const Color bone54 = Color(0x8AEEE7DB);
  static const Color bone38 = Color(0x61EEE7DB);
  static const Color bone30 = Color(0x4DEEE7DB);
  static const Color bone24 = Color(0x3DEEE7DB);
  static const Color bone10 = Color(0x1AEEE7DB);

  // ── Signal inks ──
  static const Color veto = Color(0xFFFF4D2E);
  static const Color vetoDeep = Color(0xFFC7321A);
  static const Color vetoWash = Color(0x1FFF4D2E); // 12% tint for fills
  static const Color amber = Color(0xFFF5B841);
  static const Color amberWash = Color(0x1FF5B841);
  static const Color sage = Color(0xFF8FD5A6);
  static const Color sageWash = Color(0x1F8FD5A6);
  static const Color lilac = Color(0xFFA99BFF);
  static const Color lilacWash = Color(0x1FA99BFF);

  // ─────────────────────────────────────────────────────────────────────────
  // Semantic aliases. Older screens were written against a Material-style
  // token set; these map those names onto the new palette so every screen
  // speaks the same language.
  // ─────────────────────────────────────────────────────────────────────────
  static const Color canvasBase = ink;

  static const Color surface = inkRaised;
  static const Color surfaceDim = ink;
  static const Color surfaceBright = inkHigher;
  static const Color surfaceContainerLowest = ink;
  static const Color surfaceContainerLow = inkRaised;
  static const Color surfaceContainer = inkRaised;
  static const Color surfaceContainerHigh = inkHigh;
  static const Color surfaceContainerHighest = inkHigher;
  static const Color surfaceVariant = inkHigh;

  static const Color onSurface = bone;
  static const Color onSurfaceVariant = boneDim;
  static const Color inverseSurface = bone;
  static const Color inverseOnSurface = ink;

  static const Color primary = bone;
  static const Color onPrimary = ink;
  static const Color primaryContainer = inkHigh;
  static const Color onPrimaryContainer = bone;
  static const Color inversePrimary = ink;

  /// The accent. Historically "secondary" was the app's highlight colour.
  static const Color secondary = veto;
  static const Color onSecondary = ink;
  static const Color secondaryContainer = vetoDeep;
  static const Color onSecondaryContainer = bone;
  static const Color secondaryFixedDim = veto;

  static const Color tertiary = lilac;
  static const Color onTertiary = ink;
  static const Color tertiaryContainer = lilacWash;
  static const Color onTertiaryContainer = lilac;

  static const Color error = veto;
  static const Color onError = ink;
  static const Color errorContainer = vetoWash;
  static const Color onErrorContainer = veto;

  static const Color outline = boneFaint;
  static const Color outlineVariant = rule;

  static const Color orbIndigo = lilac;
  static const Color orbFuchsia = amber;

  static const Color glassWhite5 = inkRaised;
  static const Color glassWhite10 = inkHigh;
  static const Color glassWhite15 = inkHigher;
  static const Color glassWhite20 = ruleStrong;
  static const Color glassBorder = rule;
  static const Color glassInnerGlow = Color(0x00000000);

  static const Color emeraldActive = veto;
  static const Color fuchsiaTag = amberWash;
  static const Color fuchsiaTagText = amber;
  static const Color emeraldTag = vetoWash;
  static const Color emeraldTagText = veto;

  /// Bottom-sheet paper.
  static const Color sheet = Color(0xFF12100E);
}
