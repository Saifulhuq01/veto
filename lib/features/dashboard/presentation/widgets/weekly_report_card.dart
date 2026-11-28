import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/veto_colors.dart';
import '../../../../core/widgets/veto_card.dart';
import '../../providers/streak_provider.dart';
import '../../../../core/widgets/animated_streak_flame.dart';

class WeeklyReportCard extends ConsumerWidget {
  const WeeklyReportCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final streak = ref.watch(streakProvider);
    final history = streak.weeklyHistory;
    
    // Calculate stats
    final totalFocusMinutes = history.values.fold(0, (sum, val) => sum + val);
    final focusDaysCount = history.values.where((m) => m > 0).length;
    
    // Scale for chart bars
    final maxMinutes = history.values.fold(0, (m, val) => max(m, val));
    const double maxBarHeight = 100.0;
    
    final daysList = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: VetoCard(
        borderRadius: 14,
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header Row
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'FOCUSED · MON–SUN',
                  style: TextStyle(
                    fontFamily: 'PlexMono',
                    fontSize: 10.5,
                    fontWeight: FontWeight.w500,
                    color: VetoColors.boneDim,
                    letterSpacing: 1.5,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: VetoColors.sageWash,
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(color: VetoColors.sage.withValues(alpha: 0.4)),
                  ),
                  child: Text(
                    '$focusDaysCount/7 DAYS',
                    style: const TextStyle(
                      fontFamily: 'PlexMono',
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 1.2,
                      color: VetoColors.sage,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Summary Stats Row
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Total Focus Time',
                        style: TextStyle(
                          fontSize: 12,
                          color: VetoColors.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Text(
                            '${totalFocusMinutes ~/ 60}',
                            style: const TextStyle(
                              fontFamily: 'BigShoulders',
                              fontSize: 36,
                              fontWeight: FontWeight.w800,
                              color: VetoColors.bone,
                            ),
                          ),
                          const Text(
                            'h ',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: VetoColors.onSurfaceVariant,
                            ),
                          ),
                          Text(
                            '${totalFocusMinutes % 60}',
                            style: const TextStyle(
                              fontFamily: 'BigShoulders',
                              fontSize: 36,
                              fontWeight: FontWeight.w800,
                              color: VetoColors.bone,
                            ),
                          ),
                          const Text(
                            'm',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: VetoColors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Container(
                  width: 1,
                  height: 40,
                  color: VetoColors.bone.withValues(alpha: 0.1),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Current Streak',
                        style: TextStyle(
                          fontSize: 12,
                          color: VetoColors.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Text(
                            '${streak.streakCount}',
                            style: const TextStyle(
                              fontFamily: 'BigShoulders',
                              fontSize: 36,
                              fontWeight: FontWeight.w800,
                              color: VetoColors.bone,
                            ),
                          ),
                          const SizedBox(width: 4),
                          const Text(
                            'days ',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: VetoColors.amber,
                            ),
                          ),
                          AnimatedStreakFlame(
                            size: 16,
                            streakCount: streak.streakCount,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),

            // Bar chart — sage = time you took back. Bars grow in one after another.
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: List.generate(daysList.length, (i) {
                final day = daysList[i];
                final mins = history[day] ?? 0;
                final double ratio = maxMinutes > 0 ? mins / maxMinutes : 0.0;
                final bool isZero = mins == 0;
                final bool isToday = DateTime.now().weekday - 1 == i;

                return Column(
                  children: [
                    Text(
                      isZero ? '·' : '$mins',
                      style: TextStyle(
                        fontFamily: 'PlexMono',
                        fontSize: 9.5,
                        fontWeight: FontWeight.w600,
                        color: isZero ? VetoColors.boneFaint : VetoColors.sage,
                      ),
                    ),
                    const SizedBox(height: 6),
                    SizedBox(
                      width: 22,
                      height: maxBarHeight,
                      child: TweenAnimationBuilder<double>(
                        tween: Tween(begin: 0, end: ratio),
                        duration: Duration(milliseconds: 700 + i * 70),
                        curve: Interval(i * 0.06, 1, curve: Curves.easeOutCubic),
                        builder: (_, r, __) => Stack(
                          alignment: Alignment.bottomCenter,
                          children: [
                            // Empty slot: a dashed column outline
                            Container(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(3),
                                border: Border.all(
                                  color: isToday ? VetoColors.boneFaint : VetoColors.rule,
                                ),
                              ),
                            ),
                            Container(
                              height: isZero ? 0 : (r * maxBarHeight).clamp(4.0, maxBarHeight),
                              decoration: BoxDecoration(
                                color: VetoColors.sage,
                                borderRadius: BorderRadius.circular(3),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      day.substring(0, 1),
                      style: TextStyle(
                        fontFamily: 'PlexMono',
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                        color: isToday ? VetoColors.bone : VetoColors.boneFaint,
                      ),
                    ),
                  ],
                );
              }),
            ),
          ],
        ),
      ),
    );
  }
}
