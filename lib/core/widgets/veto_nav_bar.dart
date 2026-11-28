import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/veto_colors.dart';
import 'drawn_glyph.dart';

/// Docked bottom navigation.
///
/// * The active tab's icon re-draws itself stroke by stroke.
/// * A vermilion bar on the top edge marks the active tab. When you switch,
///   its leading edge races ahead and the trailing edge catches up, so the
///   bar stretches across the gap like ink being dragged — then settles.
class VetoNavBar extends StatefulWidget {
  const VetoNavBar({
    super.key,
    required this.currentIndex,
    required this.onTap,
  });

  final int currentIndex;
  final ValueChanged<int> onTap;

  static const tabs = [
    ('focus', 'Focus'),
    ('calendar', 'Plan'),
    ('veto', 'Rules'),
    ('stats', 'Stats'),
  ];

  /// Height of the bar above the system gesture inset.
  static const double height = 64;

  @override
  State<VetoNavBar> createState() => _VetoNavBarState();
}

class _VetoNavBarState extends State<VetoNavBar> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 520),
    value: 1,
  );
  late int _from = widget.currentIndex;

  @override
  void didUpdateWidget(VetoNavBar old) {
    super.didUpdateWidget(old);
    if (old.currentIndex != widget.currentIndex) {
      _from = old.currentIndex;
      _c.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).padding.bottom;
    return Positioned(
      left: 0,
      right: 0,
      bottom: 0,
      child: Container(
        padding: EdgeInsets.only(bottom: bottomInset),
        decoration: const BoxDecoration(
          color: VetoColors.ink,
          border: Border(top: BorderSide(color: VetoColors.rule)),
        ),
        child: SizedBox(
          height: VetoNavBar.height,
          child: LayoutBuilder(builder: (context, box) {
            final tabW = box.maxWidth / VetoNavBar.tabs.length;
            return Stack(
              children: [
                // Ink-drag indicator
                AnimatedBuilder(
                  animation: _c,
                  builder: (context, _) {
                    final to = widget.currentIndex;
                    final forward = to >= _from;
                    final lead = Curves.easeOutCubic.transform(_c.value);
                    final trail = Curves.easeInOutCubic.transform(
                        math.max(0, (_c.value - 0.12) / 0.88));
                    const barW = 28.0;
                    double x(int i) => i * tabW + (tabW - barW) / 2;
                    final a = x(_from), b = x(to);
                    final leadX = a + (b - a) * lead;
                    final trailX = a + (b - a) * trail;
                    final left = forward ? trailX : leadX;
                    final right = (forward ? leadX : trailX) + barW;
                    return Positioned(
                      top: 0,
                      left: left,
                      width: math.max(barW, right - left),
                      height: 3,
                      child: const DecoratedBox(
                        decoration: BoxDecoration(color: VetoColors.veto),
                      ),
                    );
                  },
                ),
                Row(
                  children: List.generate(VetoNavBar.tabs.length, (i) {
                    final (glyph, label) = VetoNavBar.tabs[i];
                    final active = i == widget.currentIndex;
                    return Expanded(
                      child: Semantics(
                        button: true,
                        selected: active,
                        label: label,
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () {
                            if (!active) HapticFeedback.selectionClick();
                            widget.onTap(i);
                          },
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              active
                                  ? SelfDrawingGlyph(
                                      glyph,
                                      size: 24,
                                      color: VetoColors.bone,
                                      trigger: widget.currentIndex,
                                      duration: const Duration(milliseconds: 560),
                                    )
                                  : DrawnGlyph(glyph, size: 24, color: VetoColors.boneFaint),
                              const SizedBox(height: 5),
                              AnimatedDefaultTextStyle(
                                duration: const Duration(milliseconds: 200),
                                style: TextStyle(
                                  fontFamily: 'PlexMono',
                                  fontSize: 10,
                                  letterSpacing: 1.4,
                                  fontWeight: active ? FontWeight.w600 : FontWeight.w500,
                                  color: active ? VetoColors.bone : VetoColors.boneFaint,
                                ),
                                child: Text(label.toUpperCase()),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              ],
            );
          }),
        ),
      ),
    );
  }
}
