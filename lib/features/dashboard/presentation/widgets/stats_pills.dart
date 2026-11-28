import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/veto_colors.dart';
import '../../../../core/widgets/animated_streak_flame.dart';
import '../../../../core/widgets/count_up.dart';
import '../../providers/usage_stats_provider.dart';
import '../../providers/streak_provider.dart';

/// Today at a glance — a three-column receipt: screen time (amber),
/// focused time (sage), streak (vermilion). Numbers count up when they change.
class StatsPills extends ConsumerWidget {
  const StatsPills({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final usage = ref.watch(usageStatsProvider);
    final streak = ref.watch(streakProvider);

    return Container(
      decoration: BoxDecoration(
        color: VetoColors.inkRaised,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: VetoColors.rule),
      ),
      child: IntrinsicHeight(
        child: Row(
          children: [
            Expanded(
              child: _Cell(
                label: 'Screen',
                color: VetoColors.amber,
                minutes: usage.todayUsageMinutes,
              ),
            ),
            const VerticalDivider(width: 1, color: VetoColors.rule),
            Expanded(
              child: _Cell(
                label: 'Focused',
                color: VetoColors.sage,
                minutes: usage.focusMinutes,
              ),
            ),
            const VerticalDivider(width: 1, color: VetoColors.rule),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const _Label('Streak', VetoColors.veto),
                    const SizedBox(height: 6),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        CountUp(value: streak.streakCount, style: _figure),
                        const SizedBox(width: 4),
                        const Padding(
                          padding: EdgeInsets.only(bottom: 3),
                          child: Text('d', style: _unit),
                        ),
                        const Spacer(),
                        Padding(
                          padding: const EdgeInsets.only(bottom: 3),
                          child: AnimatedStreakFlame(size: 14, streakCount: streak.streakCount),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

const _figure = TextStyle(
  fontFamily: 'BigShoulders',
  fontSize: 28,
  height: 1,
  fontWeight: FontWeight.w800,
  color: VetoColors.bone,
);

const _unit = TextStyle(
  fontFamily: 'PlexMono',
  fontSize: 11,
  fontWeight: FontWeight.w500,
  color: VetoColors.boneFaint,
);

class _Label extends StatelessWidget {
  const _Label(this.text, this.color);
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(width: 6, height: 6, color: color),
        const SizedBox(width: 6),
        Text(
          text.toUpperCase(),
          style: const TextStyle(
            fontFamily: 'PlexMono',
            fontSize: 9.5,
            fontWeight: FontWeight.w500,
            letterSpacing: 1.4,
            color: VetoColors.boneDim,
          ),
        ),
      ],
    );
  }
}

/// Minutes shown as "2h 05" / "45m", with hours and minutes counting up together.
class _Cell extends StatelessWidget {
  const _Cell({required this.label, required this.color, required this.minutes});
  final String label;
  final Color color;
  final int minutes;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Label(label, color),
          const SizedBox(height: 6),
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: minutes.toDouble()),
            duration: const Duration(milliseconds: 900),
            curve: Curves.easeOutCubic,
            builder: (_, v, __) {
              final m = v.round();
              final h = m ~/ 60;
              return Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  if (h > 0) ...[
                    Text('$h', style: _figure),
                    const Padding(padding: EdgeInsets.only(bottom: 3, left: 2, right: 4), child: Text('h', style: _unit)),
                    Text((m % 60).toString().padLeft(2, '0'), style: _figure),
                  ] else ...[
                    Text('$m', style: _figure),
                    const Padding(padding: EdgeInsets.only(bottom: 3, left: 2), child: Text('m', style: _unit)),
                  ],
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}
