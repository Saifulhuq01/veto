import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/veto_colors.dart';
import '../../../../core/widgets/veto_card.dart';
import '../../../../core/widgets/veto_toggle.dart';
import '../../providers/timer_provider.dart';
import '../../providers/blocked_apps_provider.dart';
import '../../../../core/icons/veto_glyphs.dart';
import '../../../../core/widgets/count_up.dart';
import '../../../../core/widgets/veto_stamp.dart';
import 'dart:math' as math;

/// The Seal — Veto's timer.
///
/// * 60 tick marks ring the dial; each is 1/60 of the session. As time passes
///   the spent ticks go dark and a vermilion lead tick marks "now".
/// * A fuse ring burns down the remaining time.
/// * Rim text orbits once a minute while locked — a quiet seconds hand.
/// * Engaging a lockdown slams the whole seal down like a stamp.
/// * Digits roll like an odometer and never jitter sideways.
class TimerCenterpiece extends ConsumerWidget {
  const TimerCenterpiece({super.key});

  static const double size = 300;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final blockedState = ref.watch(blockedAppsProvider);
    final blockedCount = blockedState.apps.where((app) => app.isBlocked).length;
    final t = ref.watch(timerProvider);
    final locked = t.isRunning && !t.isPaused;
    final accent = t.isWindDown ? VetoColors.amber : VetoColors.veto;

    String caption;
    if (t.isPaused) {
      caption = 'PAUSED';
    } else if (t.isRunning) {
      final end = TimeOfDay.fromDateTime(DateTime.now().add(Duration(seconds: t.remainingSeconds)));
      caption = 'LOCKED UNTIL ${MaterialLocalizations.of(context).formatTimeOfDay(end)}';
    } else {
      caption = 'TAP TIME TO CHANGE';
    }

    return StampSlam(
      trigger: t.isRunning ? true : null,
      playOnMount: false,
      ringColor: accent,
      showRing: t.isRunning,
      child: SizedBox.square(
        dimension: size,
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Dial: ticks + fuse, eased between the 1 Hz timer updates
            RepaintBoundary(
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: t.progress, end: t.progress),
                duration: const Duration(milliseconds: 950),
                builder: (_, p, __) => TweenAnimationBuilder<double>(
                  // Elapsed minutes as turns: monotonic, so it never spins back
                  tween: Tween(end: (t.totalSeconds - t.remainingSeconds) / 60),
                  duration: const Duration(milliseconds: 950),
                  builder: (_, sec, __) => CustomPaint(
                    size: const Size.square(size),
                    painter: _SealPainter(
                      progress: t.isRunning ? p : 0,
                      locked: locked,
                      running: t.isRunning,
                      accent: accent,
                      rimTurn: locked ? sec : 0,
                    ),
                  ),
                ),
              ),
            ),
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  caption,
                  style: TextStyle(
                    fontFamily: 'PlexMono',
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 1.6,
                    color: t.isRunning ? accent : VetoColors.boneFaint,
                  ),
                ),
                const SizedBox(height: 6),
                Semantics(
                  label: 'Time remaining ${t.display}',
                  button: !t.isRunning,
                  child: GestureDetector(
                    onTap: t.isRunning ? null : () => _showDurationPicker(context, ref),
                    behavior: HitTestBehavior.opaque,
                    child: RollingDigits(
                      text: t.display,
                      digitWidth: 46,
                      style: TextStyle(
                        fontFamily: 'BigShoulders',
                        fontSize: 88,
                        fontWeight: FontWeight.w800,
                        color: t.isWindDown ? VetoColors.amber : VetoColors.bone,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                GestureDetector(
                  onTap: () => _showCustomizeAppsSheet(context, ref),
                  behavior: HitTestBehavior.opaque,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const BlockedAppsRow(),
                      const SizedBox(height: 8),
                      Text(
                        '$blockedCount ${blockedCount == 1 ? "APP" : "APPS"} VETOED',
                        style: const TextStyle(
                          fontFamily: 'PlexMono',
                          fontSize: 10.5,
                          fontWeight: FontWeight.w500,
                          color: VetoColors.boneDim,
                          letterSpacing: 1.6,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _showCustomizeAppsSheet(BuildContext context, WidgetRef ref) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      barrierColor: VetoColors.ink.withValues(alpha: 0.6),
      builder: (context) => const _CustomizeAppsSheet(),
    );
  }

  void _showDurationPicker(BuildContext context, WidgetRef ref) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      barrierColor: VetoColors.ink.withValues(alpha: 0.6),
      builder: (context) => const _DurationPickerSheet(),
    );
  }
}

/// Row of blocked app icon avatars overlapping like a stack.
class BlockedAppsRow extends ConsumerWidget {
  const BlockedAppsRow({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final blockedApps = ref.watch(blockedAppsProvider).apps
        .where((app) => app.isBlocked)
        .toList();

    if (blockedApps.isEmpty) {
      return Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: VetoColors.glassWhite10,
          border: Border.all(
            color: VetoColors.ink,
            width: 2,
          ),
        ),
        child: const Icon(
          VetoGlyphs.unlock,
          color: VetoColors.bone60,
          size: 16,
        ),
      );
    }

    const maxVisible = 4;
    final displayApps = blockedApps.take(maxVisible).toList();
    final hasExtra = blockedApps.length > maxVisible;
    final visibleCount = hasExtra ? maxVisible - 1 : displayApps.length;
    final extraCount = blockedApps.length - visibleCount;

    return SizedBox(
      height: 32,
      width: 32.0 * (visibleCount + (hasExtra ? 1 : 0)) - 8.0 * (visibleCount + (hasExtra ? 1 : 0) - 1) + 16,
      child: Stack(
        children: [
          ...List.generate(visibleCount, (i) {
            final app = displayApps[i];
            return Positioned(
              left: i * 24.0,
              child: Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _getCategoryColor(app.category),
                  border: Border.all(
                    color: VetoColors.ink,
                    width: 2,
                  ),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x33000000),
                      blurRadius: 4,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
                child: Icon(
                  app.icon,
                  color: VetoColors.bone,
                  size: 16,
                ),
              ),
            );
          }),
          if (hasExtra)
            Positioned(
              left: visibleCount * 24.0,
              child: Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: VetoColors.surfaceContainerHigh,
                  border: Border.all(
                    color: VetoColors.ink,
                    width: 2,
                  ),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x33000000),
                      blurRadius: 4,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
                child: Center(
                  child: Text(
                    '+$extraCount',
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: VetoColors.bone,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Color _getCategoryColor(String category) {
    switch (category) {
      case 'education':
        return VetoColors.emeraldActive;
      case 'entertainment':
        return VetoColors.orbFuchsia;
      default:
        return VetoColors.orbIndigo;
    }
  }
}

/// Sheet to customize blocked apps
class _CustomizeAppsSheet extends ConsumerWidget {
  const _CustomizeAppsSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(blockedAppsProvider);

    if (state.isLoading) {
      return const Center(child: CircularProgressIndicator(color: VetoColors.bone));
    }

    final educationApps = state.apps.where((app) => app.category == 'education').toList();
    final entertainmentApps = state.apps.where((app) => app.category == 'entertainment').toList();
    final otherApps = state.apps.where((app) => app.category == 'other').toList();

    return Container(
        height: MediaQuery.of(context).size.height * 0.75,
        decoration: const BoxDecoration(
          color: VetoColors.sheet,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          border: Border(
            top: BorderSide(color: VetoColors.glassBorder, width: 1),
          ),
        ),
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Blocked Applications',
                      style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                            color: VetoColors.bone,
                            fontWeight: FontWeight.w900,
                          ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Select apps to block during lockdown',
                      style: TextStyle(
                        fontSize: 12,
                        color: VetoColors.bone.withValues(alpha: 0.5),
                      ),
                    ),
                  ],
                ),
                IconButton(
                  icon: const Icon(VetoGlyphs.close, color: VetoColors.bone54),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            const SizedBox(height: 24),
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (educationApps.isNotEmpty) ...[
                      const _CategoryHeader(label: 'EDUCATION / PRODUCTIVITY'),
                      const SizedBox(height: 12),
                      _AppCategoryList(apps: educationApps),
                      const SizedBox(height: 24),
                    ],
                    if (entertainmentApps.isNotEmpty) ...[
                      const _CategoryHeader(label: 'ENTERTAINMENT'),
                      const SizedBox(height: 12),
                      _AppCategoryList(apps: entertainmentApps),
                      const SizedBox(height: 24),
                    ],
                    if (otherApps.isNotEmpty) ...[
                      const _CategoryHeader(label: 'SOCIAL / OTHER'),
                      const SizedBox(height: 12),
                      _AppCategoryList(apps: otherApps),
                      const SizedBox(height: 24),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      );
  }
}

class _CategoryHeader extends StatelessWidget {
  const _CategoryHeader({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 8),
      child: Text(
        label,
        style: TextStyle(
          fontFamily: 'PlexMono',
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: VetoColors.bone.withValues(alpha: 0.5),
          letterSpacing: 1.5,
        ),
      ),
    );
  }
}

class _AppCategoryList extends ConsumerWidget {
  const _AppCategoryList({required this.apps});
  final List<BlockedApp> apps;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return VetoCard(
      borderRadius: 16,
      blurSigma: 24,
      child: Column(
        children: List.generate(apps.length, (idx) {
          final app = apps[idx];
          final isLast = idx == apps.length - 1;
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Row(
                  children: [
                    // Icon
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: _getCategoryColor(app.category).withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: _getCategoryColor(app.category).withValues(alpha: 0.3),
                        ),
                      ),
                      child: Icon(app.icon, color: VetoColors.bone, size: 18),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            app.name,
                            style: const TextStyle(
                              color: VetoColors.bone,
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            app.packageName,
                            style: TextStyle(
                              color: VetoColors.bone.withValues(alpha: 0.4),
                              fontSize: 10,
                            ),
                          ),
                        ],
                      ),
                    ),
                    VetoToggle(
                      value: app.isBlocked,
                      onChanged: (_) {
                        ref.read(blockedAppsProvider.notifier).toggleAppBlock(app.id);
                      },
                    ),
                  ],
                ),
              ),
              if (!isLast)
                Divider(
                  height: 1,
                  color: VetoColors.bone.withValues(alpha: 0.05),
                  indent: 16,
                  endIndent: 16,
                ),
            ],
          );
        }),
      ),
    );
  }

  Color _getCategoryColor(String category) {
    switch (category) {
      case 'education':
        return VetoColors.emeraldActive;
      case 'entertainment':
        return VetoColors.orbFuchsia;
      default:
        return VetoColors.orbIndigo;
    }
  }
}

/// Sheet to pick timer duration
class _DurationPickerSheet extends ConsumerWidget {
  const _DurationPickerSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final timerState = ref.watch(timerProvider);
    final currentDurationMinutes = timerState.totalSeconds ~/ 60;

    const options = [
      _DurationOption(label: '15 Minutes', minutes: 15),
      _DurationOption(label: '25 Minutes (Default)', minutes: 25),
      _DurationOption(label: '45 Minutes', minutes: 45),
      _DurationOption(label: '1 Hour', minutes: 60),
      _DurationOption(label: '2 Hours', minutes: 120),
    ];

    return Container(
        decoration: const BoxDecoration(
          color: VetoColors.sheet,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          border: Border(
            top: BorderSide(color: VetoColors.glassBorder, width: 1),
          ),
        ),
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Set Session Duration',
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                        color: VetoColors.bone,
                        fontWeight: FontWeight.w900,
                      ),
                ),
                IconButton(
                  icon: const Icon(VetoGlyphs.close, color: VetoColors.bone54),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            const SizedBox(height: 16),
            VetoCard(
              borderRadius: 16,
              blurSigma: 24,
              child: Column(
                children: List.generate(options.length, (idx) {
                  final opt = options[idx];
                  final isSelected = currentDurationMinutes == opt.minutes;
                  final isLast = idx == options.length - 1;

                  return Column(
                    children: [
                      ListTile(
                        title: Text(
                          opt.label,
                          style: TextStyle(
                            color: isSelected ? VetoColors.secondary : VetoColors.bone,
                            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                          ),
                        ),
                        trailing: isSelected
                            ? const Icon(VetoGlyphs.check, color: VetoColors.secondary)
                            : null,
                        onTap: () {
                          ref.read(timerProvider.notifier).setDuration(opt.minutes);
                          Navigator.pop(context);
                        },
                      ),
                      if (!isLast)
                        Divider(
                          height: 1,
                          color: VetoColors.bone.withValues(alpha: 0.05),
                        ),
                    ],
                  );
                }),
              ),
            ),
          ],
        ),
      );
  }
}

class _DurationOption {
  const _DurationOption({required this.label, required this.minutes});
  final String label;
  final int minutes;
}


class _SealPainter extends CustomPainter {
  _SealPainter({
    required this.progress,
    required this.locked,
    required this.running,
    required this.accent,
    required this.rimTurn,
  });

  final double progress; // 0 → 1 elapsed
  final bool locked;
  final bool running;
  final Color accent;
  final double rimTurn; // fraction of a turn

  static const _rim = 'VETO · NO EXCEPTIONS · VETO · NO EXCEPTIONS · ';

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2;
    const ticks = 60;
    final lead = (progress * ticks).floor();

    final tick = Paint()..strokeCap = StrokeCap.butt;
    for (var i = 0; i < ticks; i++) {
      final a = -math.pi / 2 + i * 2 * math.pi / ticks;
      final major = i % 5 == 0;
      final spent = running && i < lead;
      final isLead = running && i == lead;
      final len = isLead ? 20.0 : (major ? 13.0 : 7.0);
      tick
        ..strokeWidth = isLead ? 3 : (major ? 2 : 1.2)
        ..color = isLead
            ? accent
            : spent
                ? VetoColors.rule
                : (major ? VetoColors.boneDim : VetoColors.boneFaint);
      final dir = Offset(math.cos(a), math.sin(a));
      canvas.drawLine(c + dir * (r - 2), c + dir * (r - 2 - len), tick);
    }

    // Inner ring + fuse of remaining time
    final ringR = r - 36;
    canvas.drawCircle(
      c,
      ringR,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = VetoColors.rule,
    );
    if (running) {
      final start = -math.pi / 2 + progress * 2 * math.pi;
      canvas.drawArc(
        Rect.fromCircle(center: c, radius: ringR),
        start,
        (1 - progress) * 2 * math.pi,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..color = locked ? accent : VetoColors.boneFaint,
      );
      // The burning tip
      final tip = c + Offset(math.cos(start), math.sin(start)) * ringR;
      canvas.drawRect(Rect.fromCenter(center: tip, width: 7, height: 7), Paint()..color = locked ? accent : VetoColors.boneFaint);
    }

    // Rim text between the ticks and the ring
    final rimR = r - 26;
    final style = TextStyle(
      fontFamily: 'PlexMono',
      fontSize: 7.5,
      fontWeight: FontWeight.w600,
      color: locked ? accent.withValues(alpha: 0.75) : VetoColors.ruleStrong,
    );
    final chars = _rim.split('');
    final step = 2 * math.pi / chars.length;
    for (var i = 0; i < chars.length; i++) {
      final a = -math.pi / 2 + rimTurn * 2 * math.pi + i * step;
      final tp = TextPainter(text: TextSpan(text: chars[i], style: style), textDirection: TextDirection.ltr)..layout();
      canvas.save();
      canvas.translate(c.dx + rimR * math.cos(a), c.dy + rimR * math.sin(a));
      canvas.rotate(a + math.pi / 2);
      tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_SealPainter o) =>
      o.progress != progress || o.locked != locked || o.accent != accent || o.rimTurn != rimTurn || o.running != running;
}
