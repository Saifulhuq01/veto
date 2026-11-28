import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/veto_colors.dart';

/// Veto's signature mark: a rubber-stamp seal — double ring, a word struck
/// between two bars, and optional text running around the rim.
class VetoStamp extends StatelessWidget {
  const VetoStamp({
    super.key,
    this.word = 'VETO',
    this.rimText,
    this.size = 120,
    this.color = VetoColors.veto,
    this.angle = -0.14,
  });

  final String word;
  final String? rimText;
  final double size;
  final Color color;
  final double angle;

  @override
  Widget build(BuildContext context) {
    return Transform.rotate(
      angle: angle,
      child: SizedBox.square(
        dimension: size,
        child: CustomPaint(painter: StampPainter(word: word, rimText: rimText, color: color)),
      ),
    );
  }
}

class StampPainter extends CustomPainter {
  StampPainter({required this.word, this.rimText, required this.color, this.rimRotation = 0});

  final String word;
  final String? rimText;
  final Color color;
  final double rimRotation;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final c = size.center(Offset.zero);
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..color = color;

    ring.strokeWidth = s * 0.035;
    canvas.drawCircle(c, s * 0.46, ring);
    ring.strokeWidth = s * 0.012;
    canvas.drawCircle(c, s * (rimText != null ? 0.33 : 0.40), ring);

    final tp = TextPainter(
      text: TextSpan(
        text: word,
        style: TextStyle(
          fontFamily: 'BigShoulders',
          fontWeight: FontWeight.w900,
          fontSize: s * (rimText != null ? 0.2 : 0.26),
          color: color,
          letterSpacing: s * 0.008,
          height: 1,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, c - Offset(tp.width / 2, tp.height / 2));

    final bar = Paint()
      ..color = color
      ..strokeWidth = s * 0.02;
    final dy = tp.height * 0.62;
    canvas.drawLine(Offset(c.dx - tp.width / 2, c.dy - dy), Offset(c.dx + tp.width / 2, c.dy - dy), bar);
    canvas.drawLine(Offset(c.dx - tp.width / 2, c.dy + dy), Offset(c.dx + tp.width / 2, c.dy + dy), bar);

    if (rimText != null) {
      _drawRim(canvas, c, s * 0.395, rimText!, s * 0.06);
    }
  }

  void _drawRim(Canvas canvas, Offset c, double r, String text, double fontSize) {
    final style = TextStyle(
      fontFamily: 'PlexMono',
      fontWeight: FontWeight.w600,
      fontSize: fontSize,
      color: color,
    );
    // Lay glyphs out evenly around the full circle
    final chars = text.split('');
    final step = 2 * math.pi / chars.length;
    for (var i = 0; i < chars.length; i++) {
      final a = -math.pi / 2 + rimRotation + i * step;
      final tp = TextPainter(
        text: TextSpan(text: chars[i], style: style),
        textDirection: TextDirection.ltr,
      )..layout();
      canvas.save();
      canvas.translate(c.dx + r * math.cos(a), c.dy + r * math.sin(a));
      canvas.rotate(a + math.pi / 2);
      tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(StampPainter old) =>
      old.word != word || old.color != color || old.rimText != rimText || old.rimRotation != rimRotation;
}

/// Slams its child down like a stamp: drops in large and tilted, lands with
/// a small overshoot and an ink ring that spreads out from the impact.
/// Replays whenever [trigger] changes.
class StampSlam extends StatefulWidget {
  const StampSlam({
    super.key,
    required this.child,
    this.trigger,
    this.delay = Duration.zero,
    this.ringColor = VetoColors.veto,
    this.showRing = true,
    this.playOnMount = true,
  });

  /// If false, the child appears already landed and only a later change of
  /// [trigger] to a non-null value plays the slam.
  final bool playOnMount;
  final Widget child;
  final Object? trigger;
  final Duration delay;
  final Color ringColor;
  final bool showRing;

  @override
  State<StampSlam> createState() => _StampSlamState();
}

class _StampSlamState extends State<StampSlam> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 900));

  @override
  void initState() {
    super.initState();
    if (widget.playOnMount) {
      _run();
    } else {
      _c.value = 1;
    }
  }

  void _run() {
    _c.value = 0;
    Future.delayed(widget.delay, () {
      if (mounted) _c.forward();
    });
  }

  @override
  void didUpdateWidget(StampSlam old) {
    super.didUpdateWidget(old);
    if (old.trigger != widget.trigger && widget.trigger != null) _run();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      child: widget.child,
      builder: (context, child) {
        final t = _c.value;
        // 0–0.4: fall + land (overshoot), 0.35–1: ink ring spreads and fades
        final fall = Curves.easeOutBack.transform((t / 0.4).clamp(0.0, 1.0));
        final scale = 1.7 - 0.7 * fall;
        final opacity = (t / 0.12).clamp(0.0, 1.0);
        final rot = -0.28 * (1 - fall);
        final ringT = ((t - 0.35) / 0.65).clamp(0.0, 1.0);
        return Stack(
          alignment: Alignment.center,
          clipBehavior: Clip.none,
          children: [
            if (widget.showRing && ringT > 0 && ringT < 1)
              Positioned.fill(
                child: IgnorePointer(
                  child: CustomPaint(
                    painter: _ImpactRing(
                      Curves.easeOutCubic.transform(ringT),
                      widget.ringColor,
                    ),
                  ),
                ),
              ),
            Opacity(
              opacity: opacity,
              child: Transform.rotate(
                angle: rot,
                child: Transform.scale(scale: scale, child: child),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _ImpactRing extends CustomPainter {
  _ImpactRing(this.t, this.color);
  final double t;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final r = size.shortestSide / 2 * (1 + 0.45 * t);
    canvas.drawCircle(
      size.center(Offset.zero),
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3 * (1 - t) + 0.5
        ..color = color.withValues(alpha: 0.7 * (1 - t)),
    );
  }

  @override
  bool shouldRepaint(_ImpactRing old) => old.t != t;
}
