import 'package:flutter/material.dart';

/// A number that counts up to its value (and re-counts when it changes),
/// so stats feel earned rather than printed.
class CountUp extends StatelessWidget {
  const CountUp({
    super.key,
    required this.value,
    required this.style,
    this.format,
    this.duration = const Duration(milliseconds: 900),
  });

  final num value;
  final TextStyle style;
  final String Function(num v)? format;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: value.toDouble()),
      duration: duration,
      curve: Curves.easeOutCubic,
      builder: (_, v, __) => Text(
        format != null ? format!(value is int ? v.round() : v) : v.round().toString(),
        style: style,
      ),
    );
  }
}

/// Fixed-width digits for a proportional display face. Each digit sits in
/// its own cell and rolls vertically when it changes — an odometer, so the
/// countdown never jitters sideways.
class RollingDigits extends StatelessWidget {
  const RollingDigits({
    super.key,
    required this.text,
    required this.style,
    this.digitWidth,
  });

  final String text;
  final TextStyle style;
  final double? digitWidth;

  @override
  Widget build(BuildContext context) {
    final fs = style.fontSize ?? 14;
    final w = digitWidth ?? fs * 0.56;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < text.length; i++)
          _isDigit(text[i])
              ? SizedBox(
                  width: w,
                  height: fs * 1.05,
                  child: ClipRect(
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 320),
                      switchInCurve: Curves.easeOutCubic,
                      switchOutCurve: Curves.easeInCubic,
                      transitionBuilder: (child, anim) {
                        final incoming = child.key == ValueKey('$i${text[i]}');
                        final offset = Tween<Offset>(
                          begin: Offset(0, incoming ? -0.6 : 0.6),
                          end: Offset.zero,
                        ).animate(anim);
                        return SlideTransition(
                          position: offset,
                          child: FadeTransition(opacity: anim, child: child),
                        );
                      },
                      child: Center(
                        key: ValueKey('$i${text[i]}'),
                        child: Text(text[i], style: style.copyWith(height: 1)),
                      ),
                    ),
                  ),
                )
              : Padding(
                  padding: EdgeInsets.only(bottom: fs * 0.08),
                  child: Text(text[i], style: style.copyWith(height: 1)),
                ),
      ],
    );
  }

  static bool _isDigit(String c) => c.codeUnitAt(0) >= 48 && c.codeUnitAt(0) <= 57;
}
