import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'bridge/veto_method_channel.dart';
import 'core/theme/veto_theme.dart';
import 'core/theme/veto_colors.dart';
import 'core/widgets/paper_background.dart';
import 'core/widgets/veto_nav_bar.dart';
import 'features/dashboard/presentation/dashboard_screen.dart';
import 'features/dashboard/providers/timer_provider.dart';
import 'features/directives/presentation/directives_screen.dart';
import 'features/planner/presentation/planner_screen.dart';
import 'features/dashboard/providers/streak_provider.dart';
import 'features/dashboard/providers/subscription_provider.dart';
import 'features/directives/providers/accessibility_provider.dart';
import 'features/onboarding/presentation/onboarding_screen.dart';
import 'features/onboarding/providers/onboarding_provider.dart';
import 'core/widgets/veto_card.dart';
import 'core/widgets/paywall_sheet.dart';
import 'core/widgets/veto_button.dart';
import 'features/analytics/presentation/analytics_screen.dart';
import 'features/rewards/presentation/rewards_sheet.dart';
import 'features/bedtime/presentation/bedtime_settings.dart';
import 'features/bedtime/providers/bedtime_provider.dart';
import 'features/sounds/presentation/ambient_sound_panel.dart';
import 'features/settings/providers/backup_provider.dart';
import 'features/directives/presentation/widgets/block_screen_customizer.dart';
import 'core/icons/veto_glyphs.dart';
import 'core/widgets/veto_stamp.dart';
import 'core/widgets/veto_sheet.dart';


/// Veto app shell — theme, paper background, top bar, docked nav and pages.
class VetoApp extends StatelessWidget {
  const VetoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Veto',
      debugShowCheckedModeBanner: false,
      theme: VetoTheme.dark,
      home: const _VetoEntryPoint(),
    );
  }
}

/// Entry point that routes to Onboarding or VetoShell based on first-launch status.
class _VetoEntryPoint extends ConsumerWidget {
  const _VetoEntryPoint();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final onboarding = ref.watch(onboardingProvider);

    if (onboarding.isLoading) {
      return const Scaffold(
        backgroundColor: VetoColors.ink,
        body: Center(child: VetoStamp(size: 96)),
      );
    }

    if (onboarding.isCompleted) {
      return const VetoShell();
    }

    return OnboardingScreen(
      onComplete: () {
        // Force rebuild to show VetoShell
        ref.invalidate(onboardingProvider);
      },
    );
  }
}

/// Main shell: paper background, page content, top bar and docked nav.
class VetoShell extends ConsumerStatefulWidget {
  const VetoShell({super.key});

  @override
  ConsumerState<VetoShell> createState() => _VetoShellState();
}

class _VetoShellState extends ConsumerState<VetoShell> {
  int _currentIndex = 0;
  int _direction = 1;

  static const _pages = [
    DashboardScreen(),
    PlannerScreen(),
    DirectivesScreen(),
    AnalyticsScreen(),
  ];

  void _go(int index) {
    if (index == _currentIndex) return;
    setState(() {
      _direction = index > _currentIndex ? 1 : -1;
      _currentIndex = index;
    });
  }

  @override
  void initState() {
    super.initState();
    SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: VetoColors.ink,
      systemNavigationBarIconBrightness: Brightness.light,
    ));
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);

    // Register native trigger lockdown callback
    VetoMethodChannel().registerTriggerCallback(() {
      ref.read(timerProvider.notifier).start();
      if (mounted) _go(0);
    });

    // Restore timer state after process death — if a lockdown was active
    // when Android killed the process, resume the countdown from the
    // persisted end-time.
    ref.read(timerProvider.notifier).restoreIfNeeded();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: VetoColors.ink,
      body: Stack(
        children: [
          const Positioned.fill(child: PaperBackground()),

          // Pages slide a few pixels in the direction you navigated and fade.
          Positioned.fill(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 340),
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeInCubic,
              transitionBuilder: (child, animation) {
                final incoming = child.key == ValueKey(_currentIndex);
                final dx = (incoming ? 0.06 : -0.06) * _direction;
                return FadeTransition(
                  opacity: animation,
                  child: SlideTransition(
                    position: Tween(begin: Offset(dx, 0), end: Offset.zero).animate(animation),
                    child: child,
                  ),
                );
              },
              child: KeyedSubtree(
                key: ValueKey(_currentIndex),
                child: _pages[_currentIndex],
              ),
            ),
          ),

          const _TopBar(),

          VetoNavBar(currentIndex: _currentIndex, onTap: _go),
        ],
      ),
    );
  }
}

/// Top bar: wordmark, a live status tag, achievements and control panel.
/// Content scrolls *under* it and fades out through an ink gradient.
class _TopBar extends ConsumerWidget {
  const _TopBar();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final top = MediaQuery.of(context).padding.top;
    final timer = ref.watch(timerProvider);
    final locked = timer.isRunning && !timer.isPaused;
    final guarded = ref.watch(accessibilityProvider).isEnabled;
    final bedtime = ref.watch(bedtimeProvider).isCurrentlyActive;
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: IgnorePointer(
        ignoring: false,
        child: Container(
          padding: EdgeInsets.fromLTRB(20, top + 6, 12, 14),
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [VetoColors.ink, Color(0xE60C0B0A), Color(0x000C0B0A)],
              stops: [0, 0.7, 1],
            ),
          ),
          child: SizedBox(
            height: 48,
            child: Row(
              children: [
                const Text(
                  'VETO',
                  style: TextStyle(
                    fontFamily: 'BigShoulders',
                    fontWeight: FontWeight.w900,
                    fontSize: 30,
                    height: 1,
                    letterSpacing: 2,
                    color: VetoColors.bone,
                  ),
                ),
                const SizedBox(width: 12),
                _StatusTag(
                  locked: locked || bedtime,
                  windDown: timer.isWindDown,
                  unguarded: (locked || bedtime) && !guarded,
                  bedtime: bedtime && !locked,
                ),
                const Spacer(),
                _NavButton(
                  icon: VetoGlyphs.medal,
                  tooltip: 'Achievements',
                  onTap: () => _showAchievementsSheet(context, ref),
                ),
                const SizedBox(width: 6),
                _NavButton(
                  icon: VetoGlyphs.sliders,
                  tooltip: 'Control panel',
                  onTap: () => _showSettingsSheet(context, ref),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

}

/// Small mono tag next to the wordmark: READY, or a blinking LOCKED.
class _StatusTag extends StatefulWidget {
  const _StatusTag({
    required this.locked,
    required this.windDown,
    this.unguarded = false,
    this.bedtime = false,
  });
  final bool locked;
  final bool windDown;

  /// Locked, but Android switched Veto's accessibility service off.
  final bool unguarded;
  final bool bedtime;

  @override
  State<_StatusTag> createState() => _StatusTagState();
}

class _StatusTagState extends State<_StatusTag> with SingleTickerProviderStateMixin {
  late final AnimationController _blink =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1000));

  @override
  void didUpdateWidget(_StatusTag old) {
    super.didUpdateWidget(old);
    _sync();
  }

  @override
  void initState() {
    super.initState();
    _sync();
  }

  void _sync() {
    if (widget.locked && !_blink.isAnimating) _blink.repeat(reverse: true);
    if (!widget.locked && _blink.isAnimating) {
      _blink.stop();
      _blink.value = 1;
    }
  }

  @override
  void dispose() {
    _blink.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = !widget.locked
        ? VetoColors.boneFaint
        : widget.unguarded || widget.windDown
            ? VetoColors.amber
            : widget.bedtime
                ? VetoColors.lilac
                : VetoColors.veto;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        border: Border.all(color: color.withValues(alpha: 0.6)),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          FadeTransition(
            opacity: widget.locked ? _blink : const AlwaysStoppedAnimation(1),
            child: Container(width: 5, height: 5, color: color),
          ),
          const SizedBox(width: 6),
          Text(
            !widget.locked
                ? 'READY'
                : widget.unguarded
                    ? 'UNGUARDED'
                    : widget.bedtime
                        ? 'BEDTIME'
                        : widget.windDown
                            ? 'ENDING'
                            : 'LOCKED',
            style: TextStyle(
              fontFamily: 'PlexMono',
              fontSize: 9.5,
              fontWeight: FontWeight.w600,
              letterSpacing: 1.4,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

void _showAchievementsSheet(BuildContext context, WidgetRef ref) {
    final streak = ref.read(streakProvider);
    final streakCount = streak.streakCount;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      barrierColor: VetoColors.ink.withValues(alpha: 0.75),
      builder: (context) => Container(
          decoration: const BoxDecoration(
            color: VetoColors.sheet,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
            border: Border(
              top: BorderSide(color: VetoColors.glassBorder, width: 1.5),
            ),
          ),
          padding: EdgeInsets.fromLTRB(24, 16, 24, MediaQuery.of(context).padding.bottom + 24),
          child: _CelebrationOverlay(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
              Center(
                child: Container(
                  width: 48,
                  height: 4,
                  decoration: BoxDecoration(
                    color: VetoColors.bone.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              const SheetEmblem(icon: VetoGlyphs.medal, color: VetoColors.amber),
              const SizedBox(height: 16),
              const Text(
                'FOCUS ACHIEVEMENTS',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'BigShoulders',
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  color: VetoColors.bone,
                  letterSpacing: 0.6,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Engage lockdown daily to unlock badges and protect your streak.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  color: VetoColors.bone.withValues(alpha: 0.6),
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 24),

              // Badges Grid
              _BadgeRow(
                icon: VetoGlyphs.star,
                title: 'Focus Apprentice',
                subtitle: 'Maintain a 3-day focus streak',
                isUnlocked: streakCount >= 3,
                requiredDays: 3,
                currentCount: streakCount,
              ),
              const SizedBox(height: 12),
              _BadgeRow(
                icon: VetoGlyphs.bolt,
                title: 'Flow State Master',
                subtitle: 'Maintain a 7-day focus streak',
                isUnlocked: streakCount >= 7,
                requiredDays: 7,
                currentCount: streakCount,
              ),
              const SizedBox(height: 12),
              _BadgeRow(
                icon: VetoGlyphs.shield,
                title: 'Distraction Exorcist',
                subtitle: 'Maintain a 14-day focus streak',
                isUnlocked: streakCount >= 14,
                requiredDays: 14,
                currentCount: streakCount,
              ),
              const SizedBox(height: 12),
              _BadgeRow(
                icon: VetoGlyphs.leaf,
                title: 'Productivity Zen',
                subtitle: 'Maintain a 30-day focus streak',
                isUnlocked: streakCount >= 30,
                requiredDays: 30,
                currentCount: streakCount,
              ),
              const SizedBox(height: 24),
              VetoButton(
                label: 'Done',
                onPressed: () => Navigator.pop(context),
                isExpanded: true,
              ),
            ],
          ),
        ),
      ),
    );
  }

void _showSettingsSheet(BuildContext context, WidgetRef ref) {
    final accessibility = ref.watch(accessibilityProvider);

    showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      barrierColor: VetoColors.ink.withValues(alpha: 0.75),
      builder: (sheetContext) => Container(
          decoration: const BoxDecoration(
            color: VetoColors.sheet,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
            border: Border(
              top: BorderSide(color: VetoColors.glassBorder, width: 1.5),
            ),
          ),
          padding: EdgeInsets.fromLTRB(24, 16, 24, MediaQuery.of(sheetContext).padding.bottom + 24),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
              Center(
                child: Container(
                  width: 48,
                  height: 4,
                  decoration: BoxDecoration(
                    color: VetoColors.bone.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              const SheetEmblem(icon: VetoGlyphs.sliders, color: VetoColors.bone),
              const SizedBox(height: 16),
              const Text(
                'VETO CONTROL PANEL',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'BigShoulders',
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  color: VetoColors.bone,
                  letterSpacing: 0.6,
                ),
              ),
              const SizedBox(height: 24),

              // ── Pro status (live) — unlocking goes through the paywall ──
              Consumer(builder: (context, ref, _) {
                final isPro = ref.watch(subscriptionProvider);
                return VetoCard(
                  borderRadius: 16,
                  padding: const EdgeInsets.all(16),
                  borderColor: isPro ? VetoColors.amber.withValues(alpha: 0.45) : VetoColors.rule,
                  child: Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: isPro ? VetoColors.amberWash : VetoColors.bone10,
                        ),
                        child: Icon(
                          isPro ? VetoGlyphs.crown : VetoGlyphs.person,
                          color: isPro ? VetoColors.amber : VetoColors.bone60,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              isPro ? 'Veto Pro · early access' : 'Veto Free',
                              style: const TextStyle(fontWeight: FontWeight.bold, color: VetoColors.bone, fontSize: 14),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              isPro
                                  ? 'All profiles and website blocking unlocked, free during beta.'
                                  : 'Pro is free while Veto is in beta.',
                              style: TextStyle(fontSize: 11, color: VetoColors.bone.withValues(alpha: 0.5)),
                            ),
                          ],
                        ),
                      ),
                      if (!isPro)
                        TextButton(
                          onPressed: () => PaywallSheet.show(context),
                          child: const Text('Unlock', style: TextStyle(color: VetoColors.amber)),
                        ),
                    ],
                  ),
                );
              }),
              const SizedBox(height: 20),

              const Text(
                'DIAGNOSTICS & SYSTEM',
                style: TextStyle(fontFamily: 'PlexMono', fontSize: 11, fontWeight: FontWeight.w600, color: VetoColors.onSurfaceVariant, letterSpacing: 1.5),
              ),
              const SizedBox(height: 12),

              VetoCard(
                borderRadius: 16,
                blurSigma: 16,
                padding: const EdgeInsets.all(8),
                child: Column(
                  children: [
                    ListTile(
                      dense: true,
                      leading: Icon(
                        VetoGlyphs.person,
                        color: accessibility.isEnabled ? VetoColors.secondary : VetoColors.amber,
                        size: 20,
                      ),
                      title: const Text('Accessibility Permission', style: TextStyle(color: VetoColors.bone)),
                      subtitle: Text(
                        accessibility.isEnabled ? 'Service active' : 'Service disabled',
                        style: TextStyle(color: VetoColors.bone.withValues(alpha: 0.4), fontSize: 11),
                      ),
                      trailing: Icon(VetoGlyphs.chevronRight, color: VetoColors.bone.withValues(alpha: 0.3)),
                      onTap: () => ref.read(accessibilityProvider.notifier).openSettings(),
                    ),
                    Divider(color: VetoColors.bone.withValues(alpha: 0.05), height: 1, indent: 48),
                    ListTile(
                      dense: true,
                      leading: const Icon(
                        VetoGlyphs.unlock,
                        color: VetoColors.secondary,
                        size: 20,
                      ),
                      title: const Text('App Overlay Permission', style: TextStyle(color: VetoColors.bone)),
                      subtitle: const Text(
                        'Required to draw block page overlays',
                        style: TextStyle(color: VetoColors.bone24, fontSize: 11),
                      ),
                      trailing: Icon(VetoGlyphs.chevronRight, color: VetoColors.bone.withValues(alpha: 0.3)),
                      onTap: () async {
                        await VetoMethodChannel().requestOverlayPermission();
                      },
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              const Text(
                'FEATURES',
                style: TextStyle(fontFamily: 'PlexMono', fontSize: 11, fontWeight: FontWeight.w600, color: VetoColors.onSurfaceVariant, letterSpacing: 1.5),
              ),
              const SizedBox(height: 12),

              VetoCard(
                borderRadius: 16,
                blurSigma: 16,
                padding: const EdgeInsets.all(8),
                child: Column(
                  children: [
                    ListTile(
                      dense: true,
                      leading: const Icon(VetoGlyphs.coin, color: VetoColors.amber, size: 20),
                      title: const Text('Focus Coins & Rewards', style: TextStyle(color: VetoColors.bone)),
                      subtitle: Text('Earn coins for focus sessions', style: TextStyle(color: VetoColors.bone.withValues(alpha: 0.4), fontSize: 11)),
                      trailing: Icon(VetoGlyphs.chevronRight, color: VetoColors.bone.withValues(alpha: 0.3)),
                      onTap: () {
                        Navigator.pop(sheetContext, 'rewards');
                      },
                    ),
                    Divider(color: VetoColors.bone.withValues(alpha: 0.05), height: 1, indent: 48),
                    ListTile(
                      dense: true,
                      leading: const Icon(VetoGlyphs.moon, color: VetoColors.orbIndigo, size: 20),
                      title: const Text('Bedtime Mode', style: TextStyle(color: VetoColors.bone)),
                      subtitle: Text('Auto-block at night', style: TextStyle(color: VetoColors.bone.withValues(alpha: 0.4), fontSize: 11)),
                      trailing: Icon(VetoGlyphs.chevronRight, color: VetoColors.bone.withValues(alpha: 0.3)),
                      onTap: () {
                        Navigator.pop(sheetContext, 'bedtime');
                      },
                    ),
                    Divider(color: VetoColors.bone.withValues(alpha: 0.05), height: 1, indent: 48),
                    ListTile(
                      dense: true,
                      leading: const Icon(VetoGlyphs.music, color: VetoColors.orbFuchsia, size: 20),
                      title: const Text('Ambient Sounds', style: TextStyle(color: VetoColors.bone)),
                      subtitle: Text('Background sounds for focus', style: TextStyle(color: VetoColors.bone.withValues(alpha: 0.4), fontSize: 11)),
                      trailing: Icon(VetoGlyphs.chevronRight, color: VetoColors.bone.withValues(alpha: 0.3)),
                      onTap: () {
                        Navigator.pop(sheetContext, 'sounds');
                      },
                    ),
                    Divider(color: VetoColors.bone.withValues(alpha: 0.05), height: 1, indent: 48),
                    ListTile(
                      dense: true,
                      leading: const Icon(VetoGlyphs.brush, color: VetoColors.secondary, size: 20),
                      title: const Text('Block Screen Style', style: TextStyle(color: VetoColors.bone)),
                      subtitle: Text('Customize what blocked apps show', style: TextStyle(color: VetoColors.bone.withValues(alpha: 0.4), fontSize: 11)),
                      trailing: Icon(VetoGlyphs.chevronRight, color: VetoColors.bone.withValues(alpha: 0.3)),
                      onTap: () {
                        Navigator.pop(sheetContext, 'style');
                      },
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              const Text(
                'DATA & PRIVACY',
                style: TextStyle(fontFamily: 'PlexMono', fontSize: 11, fontWeight: FontWeight.w600, color: VetoColors.onSurfaceVariant, letterSpacing: 1.5),
              ),
              const SizedBox(height: 12),

              VetoCard(
                borderRadius: 16,
                blurSigma: 16,
                padding: const EdgeInsets.all(8),
                child: Column(
                  children: [
                    ListTile(
                      dense: true,
                      leading: const Icon(VetoGlyphs.download, color: VetoColors.secondary, size: 20),
                      title: const Text('Export Backup', style: TextStyle(color: VetoColors.bone)),
                      subtitle: Text('Save all settings as JSON', style: TextStyle(color: VetoColors.bone.withValues(alpha: 0.4), fontSize: 11)),
                      trailing: Icon(VetoGlyphs.chevronRight, color: VetoColors.bone.withValues(alpha: 0.3)),
                      onTap: () async {
                        Navigator.pop(sheetContext);
                        final success = await ref.read(backupProvider.notifier).exportData();
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(success ? 'Backup exported!' : 'Export failed'),
                              backgroundColor: success ? VetoColors.emeraldActive : VetoColors.error,
                            ),
                          );
                        }
                      },
                    ),
                    Divider(color: VetoColors.bone.withValues(alpha: 0.05), height: 1, indent: 48),
                    ListTile(
                      dense: true,
                      leading: const Icon(VetoGlyphs.upload, color: VetoColors.amber, size: 20),
                      title: const Text('Import Backup', style: TextStyle(color: VetoColors.bone)),
                      subtitle: Text('Restore from JSON file', style: TextStyle(color: VetoColors.bone.withValues(alpha: 0.4), fontSize: 11)),
                      trailing: Icon(VetoGlyphs.chevronRight, color: VetoColors.bone.withValues(alpha: 0.3)),
                      onTap: () async {
                        Navigator.pop(sheetContext);
                        final success = await ref.read(backupProvider.notifier).importData();
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(success ? 'Backup restored! Restart app.' : 'Import failed'),
                              backgroundColor: success ? VetoColors.emeraldActive : VetoColors.error,
                            ),
                          );
                        }
                      },
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              // ── Privacy & Policy Details ──
              VetoButton(
                label: 'Privacy Policy & Disclosures',
                variant: VetoButtonVariant.secondary,
                onPressed: () => _showPrivacyPolicyDialog(context),
                isExpanded: true,
              ),
              const SizedBox(height: 12),
              VetoButton(
                label: 'Close',
                onPressed: () => Navigator.pop(sheetContext),
                isExpanded: true,
              ),
            ],
          ),
          ),
        ),
    ).then((action) {
      if (action != null && context.mounted) {
        switch (action) {
          case 'rewards':
            RewardsSheet.show(context);
            break;
          case 'bedtime':
            BedtimeSettingsPanel.show(context);
            break;
          case 'sounds':
            AmbientSoundPanel.show(context);
            break;
          case 'style':
            BlockScreenCustomizer.show(context);
            break;
        }
      }
    });
  }

void _showPrivacyPolicyDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
          backgroundColor: VetoColors.sheet,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: const BorderSide(color: VetoColors.glassBorder),
          ),
          title: const Row(
            children: [
              Icon(VetoGlyphs.shield, color: VetoColors.secondary),
              SizedBox(width: 12),
              Text(
                'Disclosures & Policy',
                style: TextStyle(color: VetoColors.bone, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          content: const SizedBox(
            width: double.maxFinite,
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Veto strictly respects your privacy. All processing runs entirely on-device; no data is ever uploaded or transmitted over the internet.',
                    style: TextStyle(color: VetoColors.bone, fontSize: 13, height: 1.4),
                  ),
                  SizedBox(height: 16),
                  Text(
                    '1. Scoped Accessibility Service',
                    style: TextStyle(color: VetoColors.secondary, fontWeight: FontWeight.bold, fontSize: 13),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'The Accessibility Service is used solely to detect when a blacklisted application or distracting node is active, blocking target settings edits to ensure lockdown rules remain strictly enforced.',
                    style: TextStyle(color: VetoColors.bone70, fontSize: 12, height: 1.4),
                  ),
                  SizedBox(height: 12),
                  Text(
                    '2. Local VPN Blocking Service',
                    style: TextStyle(color: VetoColors.secondary, fontWeight: FontWeight.bold, fontSize: 13),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'The local VPN runs a lightweight DNS proxy on 127.0.0.1 to intercept domain lookups, redirecting distracting websites (e.g. social media) to NXDOMAIN. No actual device traffic is sent through external proxies.',
                    style: TextStyle(color: VetoColors.bone70, fontSize: 12, height: 1.4),
                  ),
                  SizedBox(height: 12),
                  Text(
                    '3. Foreground Service & UsageStats',
                    style: TextStyle(color: VetoColors.secondary, fontWeight: FontWeight.bold, fontSize: 13),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'UsageStatsManager checks daily foreground active durations. When a configured app exceeds its daily limit, a system overlay locks interaction and guides the user back to the home launcher.',
                    style: TextStyle(color: VetoColors.bone70, fontSize: 12, height: 1.4),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('I Understand', style: TextStyle(color: VetoColors.secondary, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
    );
  }

class _NavButton extends StatelessWidget {
  const _NavButton({required this.icon, required this.onTap, this.tooltip});
  final IconData icon;
  final VoidCallback onTap;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip ?? '',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(10),
          child: Ink(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: VetoColors.rule),
            ),
            child: Icon(icon, color: VetoColors.bone, size: 20),
          ),
        ),
      ),
    );
  }
}

class _BadgeRow extends StatefulWidget {
  const _BadgeRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.isUnlocked,
    required this.requiredDays,
    required this.currentCount,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool isUnlocked;
  final int requiredDays;
  final int currentCount;

  @override
  State<_BadgeRow> createState() => _BadgeRowState();
}

class _BadgeRowState extends State<_BadgeRow> {
  @override
  Widget build(BuildContext context) {
    final w = widget;
    final color = w.isUnlocked ? VetoColors.amber : VetoColors.boneFaint;
    return VetoCard(
      color: w.isUnlocked ? VetoColors.inkHigh : VetoColors.inkRaised,
      borderColor: w.isUnlocked ? VetoColors.amber.withValues(alpha: 0.45) : VetoColors.rule,
      padding: const EdgeInsets.fromLTRB(14, 14, 16, 14),
      child: Row(
        children: [
          // Earned badges are stamped in amber; locked ones stay a faint outline
          w.isUnlocked
              ? StampSlam(
                  ringColor: VetoColors.amber,
                  child: _BadgeSeal(icon: w.icon, color: color, filled: true),
                )
              : _BadgeSeal(icon: w.icon, color: color, filled: false),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  w.title,
                  style: TextStyle(
                    fontFamily: 'BigShoulders',
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.4,
                    color: w.isUnlocked ? VetoColors.bone : VetoColors.boneDim,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  w.subtitle,
                  style: const TextStyle(fontSize: 12, color: VetoColors.boneFaint),
                ),
                const SizedBox(height: 8),
                // Punch card: one notch per day of the streak
                _PunchCard(total: w.requiredDays, filled: w.currentCount.clamp(0, w.requiredDays), color: color),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Text(
            w.isUnlocked ? 'EARNED' : '${w.currentCount.clamp(0, w.requiredDays)}/${w.requiredDays}',
            style: TextStyle(
              fontFamily: 'PlexMono',
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
              letterSpacing: 1.2,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _BadgeSeal extends StatelessWidget {
  const _BadgeSeal({required this.icon, required this.color, required this.filled});
  final IconData icon;
  final Color color;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 46,
      height: 46,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: filled ? color.withValues(alpha: 0.12) : Colors.transparent,
        border: Border.all(color: color, width: filled ? 2 : 1),
      ),
      child: Icon(icon, color: color, size: 22),
    );
  }
}

class _PunchCard extends StatelessWidget {
  const _PunchCard({required this.total, required this.filled, required this.color});
  final int total;
  final int filled;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: filled.toDouble()),
      duration: Duration(milliseconds: 300 + 40 * filled),
      curve: Curves.easeOutCubic,
      builder: (_, v, __) => Row(
        children: List.generate(total, (i) {
          final on = i < v.round();
          return Expanded(
            child: Container(
              height: 5,
              margin: EdgeInsets.only(right: i == total - 1 ? 0 : (total > 20 ? 1.5 : 3)),
              decoration: BoxDecoration(
                color: on ? color : VetoColors.inkHigher,
                borderRadius: BorderRadius.circular(1),
              ),
            ),
          );
        }),
      ),
    );
  }
}

/// Wrapper kept for the achievements sheet layout (Rive celebration removed —
/// the asset never shipped and the dependency required a native NDK build).
class _CelebrationOverlay extends StatelessWidget {
  const _CelebrationOverlay({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => child;
}
