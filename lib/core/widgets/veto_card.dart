import 'package:flutter/material.dart';
import '../theme/veto_colors.dart';

/// The basic container: a flat sheet of raised ink with a hairline edge.
///
/// No blur, no glow — Veto's surfaces read like printed paper, which also
/// keeps scrolling smooth on mid-range phones (the old glass panels each ran
/// a full-screen BackdropFilter).
///
/// `blurSigma` / `fillOpacity` are accepted for compatibility with older call
/// sites; `fillOpacity` > 0.07 renders as the higher "selected" ink.
class VetoCard extends StatelessWidget {
  const VetoCard({
    super.key,
    required this.child,
    this.borderRadius = 14.0,
    this.blurSigma = 0,
    this.fillOpacity = 0.05,
    this.padding,
    this.margin,
    this.width,
    this.height,
    this.isCircle = false,
    this.borderColor,
    this.color,
  });

  final Widget child;
  final double borderRadius;
  final double blurSigma;
  final double fillOpacity;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final double? width;
  final double? height;
  final bool isCircle;
  final Color? borderColor;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final fill = color ??
        (fillOpacity >= 0.07
            ? VetoColors.inkHigh
            : fillOpacity <= 0.03
                ? VetoColors.ink
                : VetoColors.inkRaised);
    return Container(
      width: width,
      height: height,
      margin: margin,
      padding: padding,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: fill,
        shape: isCircle ? BoxShape.circle : BoxShape.rectangle,
        borderRadius: isCircle ? null : BorderRadius.circular(borderRadius),
        border: Border.all(color: borderColor ?? VetoColors.rule, width: 1),
      ),
      child: child,
    );
  }
}

/// Mono, uppercase section label with an optional index number:
/// `01 — FOCUS PROFILES`. Gives every screen the feel of a numbered form.
class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key, this.index, this.color, this.trailing});

  final String text;
  final int? index;
  final Color? color;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        if (index != null) ...[
          Text(
            index!.toString().padLeft(2, '0'),
            style: TextStyle(
              fontFamily: 'PlexMono',
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: color ?? VetoColors.veto,
              letterSpacing: 1.2,
            ),
          ),
          Container(
            width: 14,
            height: 1,
            margin: const EdgeInsets.symmetric(horizontal: 8),
            color: VetoColors.ruleStrong,
          ),
        ],
        Expanded(
          child: Text(
            text.toUpperCase(),
            style: const TextStyle(
              fontFamily: 'PlexMono',
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: VetoColors.boneDim,
              letterSpacing: 1.6,
            ),
          ),
        ),
        if (trailing != null) trailing!,
      ],
    );
  }
}

/// A dashed hairline, like the perforation on a ticket or a form.
class PerforatedRule extends StatelessWidget {
  const PerforatedRule({super.key, this.color = VetoColors.ruleStrong, this.dash = 4, this.gap = 4});

  final Color color;
  final double dash;
  final double gap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 1,
      width: double.infinity,
      child: CustomPaint(painter: _DashPainter(color, dash, gap)),
    );
  }
}

class _DashPainter extends CustomPainter {
  _DashPainter(this.color, this.dash, this.gap);
  final Color color;
  final double dash;
  final double gap;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = color
      ..strokeWidth = 1;
    for (double x = 0; x < size.width; x += dash + gap) {
      canvas.drawLine(Offset(x, 0.5), Offset((x + dash).clamp(0, size.width), 0.5), p);
    }
  }

  @override
  bool shouldRepaint(_DashPainter old) => old.color != color;
}
