import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/veto_colors.dart';
import '../../../core/widgets/veto_button.dart';
import '../../../core/widgets/veto_card.dart';
import '../../../core/widgets/paywall_sheet.dart';
import '../../directives/providers/accessibility_provider.dart';
import '../providers/timer_provider.dart';
import '../providers/profiles_provider.dart';
import '../providers/blocked_apps_provider.dart';
import '../providers/subscription_provider.dart';
import 'widgets/stats_pills.dart';
import 'widgets/timer_centerpiece.dart';
import 'widgets/emergency_bypass_sheet.dart';
import 'widgets/weekly_report_card.dart';
import 'widgets/session_complete_sheet.dart';
import 'widgets/create_profile_sheet.dart';
import '../../../core/icons/veto_glyphs.dart';

/// Focus Dashboard — the main screen of Veto.
class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  bool _sheetShowing = false;

  @override
  Widget build(BuildContext context) {
    final accessibility = ref.watch(accessibilityProvider);
    final timerState = ref.watch(timerProvider);

    // Listen for session completion and show celebration sheet
    ref.listen<TimerState>(timerProvider, (prev, next) {
      if (next.sessionJustCompleted && !_sheetShowing) {
        _sheetShowing = true;
        ref.read(timerProvider.notifier).clearSessionComplete();
        SessionCompleteSheet.show(
          context,
          completedMinutes: next.completedSessionMinutes,
        ).then((startAnother) {
          _sheetShowing = false;
          if (startAnother == true) {
            ref.read(timerProvider.notifier).reset();
            ref.read(timerProvider.notifier).start();
          }
        });
      }
    });

    if (timerState.isRunning) {
      return SafeArea(
        child: Column(
          children: [
            const SizedBox(height: 80), // Space for floating top nav
            
            // ── Accessibility Permission Required Banner ──
            if (!accessibility.isEnabled) ...[
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
                child: VetoCard(
                  borderRadius: 14,
                  color: VetoColors.vetoWash,
                  borderColor: VetoColors.veto.withValues(alpha: 0.5),
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      const Icon(
                        VetoGlyphs.warning,
                        color: VetoColors.error,
                        size: 24,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Blocking is switched off',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: VetoColors.bone,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Android turned off Veto\'s accessibility service, usually after a force-stop. Tap to turn it back on — until then the backup block screen covers your apps.',
                              style: TextStyle(
                                fontSize: 12,
                                color: VetoColors.bone.withValues(alpha: 0.6),
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(VetoGlyphs.chevronRight, color: VetoColors.bone, size: 16),
                        onPressed: () => ref.read(accessibilityProvider.notifier).openSettings(),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
            ],

            // ── Stats pills ──
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 24),
              child: StatsPills(),
            ),

            // ── Timer centerpiece ──
            const Expanded(
              child: Center(
                child: TimerCenterpiece(),
              ),
            ),
            
            // ── Bottom action ──
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
              child: VetoButton(
                label: 'Emergency bypass',
                icon: VetoGlyphs.unlock,
                color: VetoColors.veto,
                variant: VetoButtonVariant.secondary,
                onPressed: () => EmergencyBypassSheet.show(context),
                isExpanded: true,
              ),
            ),
            const SizedBox(height: 64), // Space for floating nav island
          ],
        ),
      );
    }

    // Idle / configuration state: Scrollable screen with Weekly Focus Report
    return SafeArea(
      child: SingleChildScrollView(
        child: Column(
          children: [
            const SizedBox(height: 80), // Space for floating top nav
            
            // ── Accessibility Permission Required Banner ──
            if (!accessibility.isEnabled) ...[
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
                child: VetoCard(
                  borderRadius: 14,
                  color: VetoColors.vetoWash,
                  borderColor: VetoColors.veto.withValues(alpha: 0.5),
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      const Icon(
                        VetoGlyphs.warning,
                        color: VetoColors.error,
                        size: 24,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Turn on Veto\'s blocking',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: VetoColors.bone,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Turn on Veto in Accessibility so it can block apps, Shorts and Reels.',
                              style: TextStyle(
                                fontSize: 12,
                                color: VetoColors.bone.withValues(alpha: 0.6),
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(VetoGlyphs.chevronRight, color: VetoColors.bone, size: 16),
                        onPressed: () => ref.read(accessibilityProvider.notifier).openSettings(),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
            ],

            // ── Stats pills ──
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 24),
              child: StatsPills(),
            ),

            // ── Focus Profiles Selector ──
            const SizedBox(height: 24),
            const _ProfilesSelector(),

            // ── Timer centerpiece (not expanded) ──
            const SizedBox(height: 32),
            const Center(
              child: TimerCenterpiece(),
            ),

            // ── Primary action sits right under the seal ──
            const SizedBox(height: 28),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: VetoButton(
                label: 'Engage lockdown',
                icon: VetoGlyphs.lock,
                color: VetoColors.veto,
                onPressed: () => ref.read(timerProvider.notifier).start(),
                isExpanded: true,
                height: 60,
              ),
            ),

            // ── Weekly focus report ──
            const SizedBox(height: 36),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 24),
              child: SectionLabel('This week', index: 2),
            ),
            const SizedBox(height: 12),
            const WeeklyReportCard(),
            const SizedBox(height: 120), // Space for the docked nav bar
          ],
        ),
      ),
    );
  }
}

/// Horizontal selection list for Focus Profiles.
class _ProfilesSelector extends ConsumerWidget {
  const _ProfilesSelector();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(focusProfilesProvider);
    final isPro = ref.watch(subscriptionProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 24),
          child: SectionLabel('Focus profiles', index: 1),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 64,
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            scrollDirection: Axis.horizontal,
            itemCount: state.profiles.length + 1,
            separatorBuilder: (context, index) => const SizedBox(width: 12),
            itemBuilder: (context, index) {
              // Add button at the end
              if (index == state.profiles.length) {
                return GestureDetector(
                  onTap: () => CreateProfileSheet.show(context),
                  child: VetoCard(
                    borderRadius: 14,
                    blurSigma: 24,
                    fillOpacity: 0.04,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(VetoGlyphs.plusCircle, color: VetoColors.secondary, size: 20),
                        SizedBox(width: 10),
                        Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'New Profile',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                                color: VetoColors.secondary,
                              ),
                            ),
                            SizedBox(height: 2),
                            Text(
                              'Custom',
                              style: TextStyle(fontSize: 10, color: VetoColors.bone38),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              }

              final profile = state.profiles[index];
              final isSelected = profile.id == state.selectedProfileId;
              final isLocked = !isPro && profile.id != 'deep_work';

              return GestureDetector(
                onTap: () {
                  if (isLocked) {
                    PaywallSheet.show(context, customMessage: 'Focus profiles are a Veto Pro feature.');
                  } else {
                    ref.read(focusProfilesProvider.notifier).selectProfile(profile.id);
                    ref.read(timerProvider.notifier).setDuration(profile.durationMinutes);
                    ref.read(blockedAppsProvider.notifier).applyProfileBlockedPackages(profile.blockedPackages);
                  }
                },
                child: VetoCard(
                  borderRadius: 14,
                  blurSigma: 24,
                  fillOpacity: isSelected ? 0.12 : 0.04,
                  borderColor: isSelected
                      ? VetoColors.emeraldActive.withValues(alpha: 0.5)
                      : VetoColors.glassBorder,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        VetoGlyphs.fromCode(profile.iconCode),
                        color: isSelected ? VetoColors.emeraldActive : VetoColors.bone60,
                        size: 20,
                      ),
                      const SizedBox(width: 10),
                      Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                profile.name,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                                  color: isSelected ? VetoColors.bone : VetoColors.bone70,
                                ),
                              ),
                              if (isLocked) ...[
                                const SizedBox(width: 6),
                                Icon(
                                  VetoGlyphs.lock,
                                  color: VetoColors.bone.withValues(alpha: 0.4),
                                  size: 11,
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${profile.durationMinutes} min',
                            style: TextStyle(
                              fontSize: 10,
                              color: isSelected
                                  ? VetoColors.emeraldActive.withValues(alpha: 0.8)
                                  : VetoColors.bone38,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

