import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/veto_colors.dart';
import '../../../../core/widgets/veto_card.dart';
import '../../../../core/widgets/veto_button.dart';
import '../../providers/profiles_provider.dart';
import '../../../../core/icons/veto_glyphs.dart';

/// Bottom sheet for creating a new custom focus profile.
class CreateProfileSheet extends ConsumerStatefulWidget {
  const CreateProfileSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      barrierColor: VetoColors.ink.withValues(alpha: 0.75),
      builder: (context) => const CreateProfileSheet(),
    );
  }

  @override
  ConsumerState<CreateProfileSheet> createState() => _CreateProfileSheetState();
}

class _CreateProfileSheetState extends ConsumerState<CreateProfileSheet> {
  final _nameController = TextEditingController();
  int _selectedIconCode = 0xe3ae; // laptop_mac
  int _durationMinutes = 25;
  bool _enableDnd = false;

  static const _iconOptions = [
    _IconChoice(0xe3ae, 'Laptop', VetoGlyphs.laptop),
    _IconChoice(0xe332, 'Gym', VetoGlyphs.dumbbell),
    _IconChoice(0xe431, 'Book', VetoGlyphs.book),
    _IconChoice(0xe51c, 'Night', VetoGlyphs.moon),
    _IconChoice(0xe87c, 'Star', VetoGlyphs.star),
    _IconChoice(0xe0cc, 'Music', VetoGlyphs.music),
    _IconChoice(0xe3c9, 'Brush', VetoGlyphs.brush),
    _IconChoice(0xe80e, 'Code', VetoGlyphs.code),
    _IconChoice(0xef3d, 'Self', VetoGlyphs.leaf),
    _IconChoice(0xe14f, 'Edit', VetoGlyphs.pencil),
    _IconChoice(0xe574, 'School', VetoGlyphs.book),
    _IconChoice(0xe531, 'Coffee', VetoGlyphs.coffee),
  ];

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
        decoration: const BoxDecoration(
          color: VetoColors.sheet,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          border: Border(
            top: BorderSide(color: VetoColors.glassBorder, width: 1.5),
          ),
        ),
        padding: EdgeInsets.fromLTRB(
            24, 16, 24, MediaQuery.of(context).padding.bottom + 24),
        child: SingleChildScrollView(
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
              const Text(
                'CREATE PROFILE',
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

              // Name input
              VetoCard(
                borderRadius: 14,
                blurSigma: 16,
                fillOpacity: 0.06,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                child: TextField(
                  controller: _nameController,
                  style: const TextStyle(color: VetoColors.bone, fontSize: 16),
                  decoration: InputDecoration(
                    hintText: 'Profile name',
                    hintStyle: TextStyle(
                        color: VetoColors.bone.withValues(alpha: 0.3)),
                    border: InputBorder.none,
                    prefixIcon: Icon(VetoGlyphs.tag,
                        color: VetoColors.bone.withValues(alpha: 0.4)),
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // Icon picker
              const Text(
                'ICON',
                style: TextStyle(
                  fontFamily: 'PlexMono',
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: VetoColors.onSurfaceVariant,
                  letterSpacing: 1.5,
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: _iconOptions.map((opt) {
                  final isSelected = opt.code == _selectedIconCode;
                  return GestureDetector(
                    onTap: () =>
                        setState(() => _selectedIconCode = opt.code),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: isSelected
                            ? VetoColors.secondary
                                .withValues(alpha: 0.2)
                            : VetoColors.glassWhite5,
                        border: Border.all(
                          color: isSelected
                              ? VetoColors.secondary
                              : VetoColors.glassBorder,
                          width: isSelected ? 2 : 1,
                        ),
                      ),
                      child: Icon(
                        opt.icon,
                        color: isSelected
                            ? VetoColors.secondary
                            : VetoColors.bone54,
                        size: 22,
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 20),

              // Duration slider
              const Text(
                'DURATION',
                style: TextStyle(
                  fontFamily: 'PlexMono',
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: VetoColors.onSurfaceVariant,
                  letterSpacing: 1.5,
                ),
              ),
              const SizedBox(height: 8),
              VetoCard(
                borderRadius: 14,
                blurSigma: 16,
                fillOpacity: 0.04,
                padding: const EdgeInsets.symmetric(
                    horizontal: 16, vertical: 12),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '$_durationMinutes minutes',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: VetoColors.bone,
                          ),
                        ),
                        Text(
                          _formatDuration(_durationMinutes),
                          style: TextStyle(
                            fontSize: 12,
                            color: VetoColors.bone.withValues(alpha: 0.5),
                          ),
                        ),
                      ],
                    ),
                    Slider(
                      value: _durationMinutes.toDouble(),
                      min: 5,
                      max: 180,
                      divisions: 35,
                      activeColor: VetoColors.secondary,
                      inactiveColor:
                          VetoColors.secondary.withValues(alpha: 0.15),
                      onChanged: (val) =>
                          setState(() => _durationMinutes = val.round()),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // DND toggle
              VetoCard(
                borderRadius: 14,
                blurSigma: 16,
                fillOpacity: 0.04,
                padding: const EdgeInsets.symmetric(
                    horizontal: 16, vertical: 12),
                child: Row(
                  children: [
                    const Icon(VetoGlyphs.minusCircle,
                        color: VetoColors.bone54, size: 20),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Text(
                        'Enable Do Not Disturb',
                        style: TextStyle(
                            color: VetoColors.bone, fontSize: 14),
                      ),
                    ),
                    Switch(
                      value: _enableDnd,
                      activeColor: VetoColors.secondary,
                      onChanged: (val) =>
                          setState(() => _enableDnd = val),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 28),

              // Save button
              VetoButton(
                label: 'Create Profile',
                icon: VetoGlyphs.plus,
                onPressed: _nameController.text.trim().isEmpty
                    ? null
                    : () {
                        final profile = FocusProfile(
                          id: 'custom_${DateTime.now().millisecondsSinceEpoch}',
                          name: _nameController.text.trim(),
                          durationMinutes: _durationMinutes,
                          blockedPackages: const [],
                          enableDnd: _enableDnd,
                          iconCode: _selectedIconCode,
                        );
                        ref
                            .read(focusProfilesProvider.notifier)
                            .addProfile(profile);
                        Navigator.pop(context);
                      },
                isExpanded: true,
              ),
              const SizedBox(height: 12),
              VetoButton(
                label: 'Cancel',
                variant: VetoButtonVariant.secondary,
                onPressed: () => Navigator.pop(context),
                isExpanded: true,
              ),
            ],
          ),
        ),
      );
  }

  String _formatDuration(int minutes) {
    final h = minutes ~/ 60;
    final m = minutes % 60;
    if (h > 0 && m > 0) return '${h}h ${m}m';
    if (h > 0) return '${h}h';
    return '${m}m';
  }
}

class _IconChoice {
  const _IconChoice(this.code, this.label, this.icon);
  final int code;
  final String label;
  final IconData icon;
}
