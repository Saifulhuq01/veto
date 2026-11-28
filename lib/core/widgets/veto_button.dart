import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/veto_colors.dart';

enum VetoButtonVariant { primary, secondary, tertiary }

/// Veto's buttons are slabs, not pills.
///
/// * primary   — solid bone slab with ink text (or solid [color] if given)
/// * secondary — hairline outline; tinted by [color] if given
/// * tertiary  — bare text
///
/// Pressing sinks the slab 2px and scales it a touch, with a light haptic —
/// the physical feel of pressing a stamp.
class VetoButton extends StatefulWidget {
  const VetoButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = VetoButtonVariant.primary,
    this.icon,
    this.isExpanded = false,
    this.height = 56,
    this.color,
    this.padding,
  });

  final String label;
  final VoidCallback? onPressed;
  final VetoButtonVariant variant;
  final IconData? icon;
  final bool isExpanded;
  final double height;
  final Color? color;
  final EdgeInsetsGeometry? padding;

  @override
  State<VetoButton> createState() => _VetoButtonState();
}

class _VetoButtonState extends State<VetoButton> {
  bool _down = false;

  void _set(bool v) {
    if (widget.onPressed == null) return;
    setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null;
    final (bg, fg, border) = _colors();

    return Semantics(
      button: true,
      enabled: enabled,
      label: widget.label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => _set(true),
        onTapCancel: () => _set(false),
        onTapUp: (_) => _set(false),
        onTap: enabled
            ? () {
                HapticFeedback.lightImpact();
                widget.onPressed!();
              }
            : null,
        child: AnimatedOpacity(
          duration: const Duration(milliseconds: 150),
          opacity: enabled ? 1 : 0.4,
          child: AnimatedScale(
            duration: const Duration(milliseconds: 120),
            curve: Curves.easeOut,
            scale: _down ? 0.975 : 1,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 120),
              transform: Matrix4.translationValues(0, _down ? 2 : 0, 0),
              width: widget.isExpanded ? double.infinity : null,
              height: widget.height,
              padding: widget.padding ?? const EdgeInsets.symmetric(horizontal: 20),
              decoration: BoxDecoration(
                color: _down && widget.variant == VetoButtonVariant.primary
                    ? Color.lerp(bg, VetoColors.ink, 0.12)
                    : bg,
                borderRadius: BorderRadius.circular(12),
                border: border == null ? null : Border.all(color: border),
                boxShadow: widget.variant == VetoButtonVariant.primary && !_down
                    ? [
                        // A hard "printed" offset shadow rather than a glow
                        BoxShadow(
                          color: Color.lerp(bg, VetoColors.ink, 0.55)!,
                          offset: const Offset(0, 2),
                        ),
                      ]
                    : null,
              ),
              child: Row(
                mainAxisSize: widget.isExpanded ? MainAxisSize.max : MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (widget.icon != null) ...[
                    Icon(widget.icon, color: fg, size: 20),
                    const SizedBox(width: 10),
                  ],
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        widget.label,
                        style: TextStyle(
                          fontFamily: 'Plex',
                          color: fg,
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.1,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  (Color, Color, Color?) _colors() {
    final c = widget.color;
    switch (widget.variant) {
      case VetoButtonVariant.primary:
        if (c != null) return (c, VetoColors.ink, null);
        return (VetoColors.bone, VetoColors.ink, null);
      case VetoButtonVariant.secondary:
        return (
          c?.withValues(alpha: 0.10) ?? Colors.transparent,
          c ?? VetoColors.bone,
          c?.withValues(alpha: 0.45) ?? VetoColors.ruleStrong,
        );
      case VetoButtonVariant.tertiary:
        return (Colors.transparent, c ?? VetoColors.boneDim, null);
    }
  }
}
