import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../icons/veto_glyphs.dart';
import '../theme/veto_colors.dart';

/// Veto's switch: a squared track whose knob slides over with a spring and
/// shows a small ✕ when the block is on — the switch literally reads "vetoed".
class VetoToggle extends StatelessWidget {
  const VetoToggle({
    super.key,
    required this.value,
    required this.onChanged,
    this.activeColor = VetoColors.veto,
  });

  final bool value;
  final ValueChanged<bool> onChanged;
  final Color activeColor;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      toggled: value,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          HapticFeedback.selectionClick();
          onChanged(!value);
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOut,
            width: 48,
            height: 28,
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              color: value ? activeColor : VetoColors.inkHigher,
              border: Border.all(color: value ? activeColor : VetoColors.ruleStrong),
            ),
            child: AnimatedAlign(
              duration: const Duration(milliseconds: 420),
              curve: Curves.elasticOut,
              alignment: value ? Alignment.centerRight : Alignment.centerLeft,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                width: 20,
                height: 20,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(5),
                  color: value ? VetoColors.ink : VetoColors.boneDim,
                ),
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 180),
                  transitionBuilder: (c, a) => ScaleTransition(scale: a, child: c),
                  child: value
                      ? Icon(VetoGlyphs.x, key: const ValueKey(1), size: 13, color: activeColor)
                      : const SizedBox(key: ValueKey(0)),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
