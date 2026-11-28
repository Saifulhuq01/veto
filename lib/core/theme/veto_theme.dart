import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'veto_colors.dart';
import 'veto_typography.dart';

/// Material theme tuned to Veto's ink-and-stamp identity.
class VetoTheme {
  VetoTheme._();

  static ThemeData get dark {
    const scheme = ColorScheme.dark(
      surface: VetoColors.inkRaised,
      onSurface: VetoColors.bone,
      surfaceContainerLowest: VetoColors.ink,
      surfaceContainerLow: VetoColors.inkRaised,
      surfaceContainer: VetoColors.inkRaised,
      surfaceContainerHigh: VetoColors.inkHigh,
      surfaceContainerHighest: VetoColors.inkHigher,
      primary: VetoColors.veto,
      onPrimary: VetoColors.ink,
      secondary: VetoColors.veto,
      onSecondary: VetoColors.ink,
      tertiary: VetoColors.lilac,
      error: VetoColors.veto,
      onError: VetoColors.ink,
      outline: VetoColors.ruleStrong,
      outlineVariant: VetoColors.rule,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: scheme,
      scaffoldBackgroundColor: VetoColors.ink,
      canvasColor: VetoColors.ink,
      fontFamily: VetoTypography.body,
      textTheme: VetoTypography.textTheme.apply(
        bodyColor: VetoColors.bone,
        displayColor: VetoColors.bone,
      ),
      iconTheme: const IconThemeData(color: VetoColors.bone, size: 22),
      dividerColor: VetoColors.rule,
      dividerTheme: const DividerThemeData(color: VetoColors.rule, thickness: 1, space: 1),
      splashFactory: InkRipple.splashFactory,
      splashColor: VetoColors.bone10,
      highlightColor: Colors.transparent,
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        systemOverlayStyle: SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: Brightness.light,
          systemNavigationBarColor: VetoColors.ink,
          systemNavigationBarIconBrightness: Brightness.light,
        ),
      ),
      listTileTheme: const ListTileThemeData(
        iconColor: VetoColors.boneDim,
        textColor: VetoColors.bone,
        titleTextStyle: TextStyle(fontFamily: VetoTypography.body, fontSize: 15, fontWeight: FontWeight.w600, color: VetoColors.bone),
        subtitleTextStyle: TextStyle(fontFamily: VetoTypography.body, fontSize: 12.5, color: VetoColors.boneDim),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((s) =>
            s.contains(WidgetState.selected) ? VetoColors.ink : VetoColors.boneDim),
        trackColor: WidgetStateProperty.resolveWith((s) =>
            s.contains(WidgetState.selected) ? VetoColors.veto : VetoColors.inkHigher),
        trackOutlineColor: WidgetStateProperty.resolveWith((s) =>
            s.contains(WidgetState.selected) ? VetoColors.veto : VetoColors.ruleStrong),
      ),
      sliderTheme: const SliderThemeData(
        activeTrackColor: VetoColors.veto,
        inactiveTrackColor: VetoColors.inkHigher,
        thumbColor: VetoColors.bone,
        overlayColor: VetoColors.vetoWash,
        trackHeight: 3,
      ),
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: VetoColors.bone,
        contentTextStyle: TextStyle(fontFamily: VetoTypography.body, color: VetoColors.ink, fontWeight: FontWeight.w600),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(10))),
      ),
      dialogTheme: const DialogThemeData(
        backgroundColor: VetoColors.sheet,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(18)),
          side: BorderSide(color: VetoColors.rule),
        ),
        titleTextStyle: TextStyle(fontFamily: VetoTypography.display, fontSize: 26, fontWeight: FontWeight.w800, color: VetoColors.bone),
        contentTextStyle: TextStyle(fontFamily: VetoTypography.body, fontSize: 14.5, height: 1.45, color: VetoColors.boneDim),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: VetoColors.bone,
          textStyle: const TextStyle(fontFamily: VetoTypography.body, fontWeight: FontWeight.w600),
        ),
      ),
      inputDecorationTheme: const InputDecorationTheme(
        filled: true,
        fillColor: VetoColors.inkRaised,
        hintStyle: TextStyle(color: VetoColors.boneFaint),
        labelStyle: TextStyle(color: VetoColors.boneDim),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(12)),
          borderSide: BorderSide(color: VetoColors.rule),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(12)),
          borderSide: BorderSide(color: VetoColors.rule),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(12)),
          borderSide: BorderSide(color: VetoColors.veto, width: 1.5),
        ),
      ),
      textSelectionTheme: const TextSelectionThemeData(
        cursorColor: VetoColors.veto,
        selectionColor: Color(0x55FF4D2E),
        selectionHandleColor: VetoColors.veto,
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(color: VetoColors.veto),
      datePickerTheme: const DatePickerThemeData(
        backgroundColor: VetoColors.sheet,
        headerBackgroundColor: VetoColors.inkRaised,
        headerForegroundColor: VetoColors.bone,
      ),
      timePickerTheme: const TimePickerThemeData(
        backgroundColor: VetoColors.sheet,
        dialHandColor: VetoColors.veto,
        dialBackgroundColor: VetoColors.inkHigh,
      ),
      pageTransitionsTheme: const PageTransitionsTheme(builders: {
        TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
      }),
    );
  }
}
