import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../theme/veto_colors.dart';
import '../../features/dashboard/providers/timer_provider.dart';

/// The page everything sits on: warm ink-black paper with a faint grain.
///
/// Motion here is *state*, not decoration: the paper stays still while you're
/// idle. During a lockdown a vermilion glow rises from the bottom edge and
/// breathes slowly (one breath ≈ 6 s — a calm breathing pace); in the final
/// minutes it warms to amber, so you can feel the session ending.
class PaperBackground extends ConsumerStatefulWidget {
  const PaperBackground({super.key});

  @override
  ConsumerState<PaperBackground> createState() => _PaperBackgroundState();
}

class _PaperBackgroundState extends ConsumerState<PaperBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController _breath = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 6),
  );

  @override
  void dispose() {
    _breath.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final timer = ref.watch(timerProvider);
    final locked = timer.isRunning && !timer.isPaused;
    final tint = timer.isWindDown ? VetoColors.amber : VetoColors.veto;

    if (locked && !_breath.isAnimating) {
      _breath.repeat(reverse: true);
    } else if (!locked && _breath.isAnimating) {
      _breath.stop();
    }

    return Stack(
      fit: StackFit.expand,
      children: [
        const ColoredBox(color: VetoColors.ink),
        AnimatedOpacity(
          duration: const Duration(milliseconds: 1200),
          curve: Curves.easeInOut,
          opacity: locked ? 1 : 0,
          child: AnimatedBuilder(
            animation: _breath,
            builder: (context, _) {
              final t = Curves.easeInOut.transform(_breath.value);
              return DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: const Alignment(0, 1.35),
                    radius: 1.15 + 0.1 * t,
                    colors: [
                      tint.withValues(alpha: 0.20 + 0.08 * t),
                      tint.withValues(alpha: 0.05),
                      tint.withValues(alpha: 0),
                    ],
                    stops: const [0, 0.45, 1],
                  ),
                ),
              );
            },
          ),
        ),
        const RepaintBoundary(child: CustomPaint(painter: _GrainPainter())),
      ],
    );
  }
}

/// Static film grain — painted once and cached by the RepaintBoundary.
class _GrainPainter extends CustomPainter {
  const _GrainPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rnd = Random(7);
    final light = Paint()..color = const Color(0x0DEEE7DB);
    final dark = Paint()..color = const Color(0x14000000);
    final count = (size.width * size.height / 90).round();
    for (var i = 0; i < count; i++) {
      final o = Offset(rnd.nextDouble() * size.width, rnd.nextDouble() * size.height);
      canvas.drawRect(Rect.fromLTWH(o.dx, o.dy, 1, 1), i.isEven ? light : dark);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
