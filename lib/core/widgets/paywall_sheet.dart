import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../theme/veto_colors.dart';
import 'veto_sheet.dart';
import 'veto_card.dart';
import 'veto_button.dart';
import '../../features/dashboard/providers/subscription_provider.dart';
import '../../core/icons/veto_glyphs.dart';

class PaywallSheet extends ConsumerWidget {
  const PaywallSheet({super.key, this.customMessage});

  final String? customMessage;

  static Future<void> show(BuildContext context, {String? customMessage}) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      barrierColor: VetoColors.ink.withValues(alpha: 0.75),
      builder: (context) => PaywallSheet(customMessage: customMessage),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      decoration: const BoxDecoration(
        color: VetoColors.sheet,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        border: Border(
          top: BorderSide(color: VetoColors.glassBorder, width: 1.5),
        ),
      ),
      padding: EdgeInsets.fromLTRB(24, 16, 24, MediaQuery.of(context).padding.bottom + 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Drag handle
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

          // Glowing Crown
          const SheetEmblem(icon: VetoGlyphs.crown, color: VetoColors.amber),
          const SizedBox(height: 16),

          // Header
          const Text(
            'VETO PRO',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w800,
              color: VetoColors.bone,
              letterSpacing: 2.0,
            ),
          ),
          const SizedBox(height: 8),

          Text(
            customMessage ?? 'Unlock the ultimate focus and productivity toolkit.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              color: VetoColors.bone.withValues(alpha: 0.65),
              height: 1.4,
            ),
          ),
          const SizedBox(height: 28),

          // Features List
          const VetoCard(
            borderRadius: 18,
            blurSigma: 32,
            padding: EdgeInsets.all(20),
            child: Column(
              children: [
                _FeatureRow(
                  icon: VetoGlyphs.grid,
                  title: 'Unlimited Focus Profiles',
                  subtitle: 'Create profiles for Deep Work, Gym, Sleep, etc.',
                ),
                SizedBox(height: 16),
                _FeatureRow(
                  icon: VetoGlyphs.globe,
                  title: 'Local VPN Website Blocker',
                  subtitle: 'Filter distracting URLs safely with local DNS proxy.',
                ),
                SizedBox(height: 16),
                _FeatureRow(
                  icon: VetoGlyphs.stats,
                  title: 'Weekly Focus Report',
                  subtitle: 'Inspect consecutive streaks and screen time saved.',
                ),
                SizedBox(height: 16),
                _FeatureRow(
                  icon: VetoGlyphs.calendar,
                  title: 'Planner Reminders',
                  subtitle: 'A nudge before each block, with one-tap lockdown.',
                ),
              ],
            ),
          ).animate().slideX(begin: 0.1, end: 0, duration: 400.ms, curve: Curves.easeOutCubic).fadeIn(duration: 300.ms),
          const SizedBox(height: 32),

          // Pricing
          const Column(
            children: [
              Text(
                'Free during early access',
                style: TextStyle(
                  fontFamily: 'BigShoulders',
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  color: VetoColors.bone,
                ),
              ),
              SizedBox(height: 4),
              Text(
                'No payment and no account. Pro is unlocked for everyone\nwhile Veto is in beta.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12.5,
                  height: 1.4,
                  color: VetoColors.onSurfaceVariant,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),

          // Actions
          VetoButton(
            label: 'Unlock Pro, free in beta',
            color: VetoColors.veto,
            onPressed: () async {
              await ref.read(subscriptionProvider.notifier).buyPro();
              if (context.mounted) {
                Navigator.of(context).pop();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Veto Pro is on. Everything is unlocked.'),
                    backgroundColor: VetoColors.emeraldActive,
                  ),
                );
              }
            },
            isExpanded: true,
          ).animate(onPlay: (controller) => controller.repeat(reverse: true))
           .scale(begin: const Offset(1, 1), end: const Offset(1.02, 1.02), duration: 1000.ms, curve: Curves.easeInOut),
          const SizedBox(height: 12),
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(
              'Maybe Later',
              style: TextStyle(
                color: VetoColors.bone.withValues(alpha: 0.5),
                fontSize: 14,
              ),
            ),
          ),
        ],
      ),
    ).animate().slideY(begin: 0.25, end: 0, duration: 350.ms, curve: Curves.easeOutCubic).fadeIn(duration: 250.ms);
  }
}

class _FeatureRow extends StatelessWidget {
  const _FeatureRow({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: VetoColors.secondary.withValues(alpha: 0.15),
            border: Border.all(
              color: VetoColors.secondary.withValues(alpha: 0.3),
            ),
          ),
          child: Icon(
            icon,
            color: VetoColors.secondary,
            size: 20,
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: VetoColors.bone,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: const TextStyle(
                  fontSize: 12,
                  color: VetoColors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
