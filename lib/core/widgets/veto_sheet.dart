import 'package:flutter/material.dart';
import '../theme/veto_colors.dart';
import 'veto_stamp.dart';

/// Paper for bottom sheets: a flat ink sheet with a hairline top edge and a
/// short grab bar. Shared by every sheet so they all feel like one stack.
class VetoSheetFrame extends StatelessWidget {
  const VetoSheetFrame({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.fromLTRB(24, 12, 24, 24),
    this.height,
    this.showHandle = true,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double? height;
  final bool showHandle;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      decoration: const BoxDecoration(
        color: VetoColors.sheet,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        border: Border(top: BorderSide(color: VetoColors.ruleStrong)),
      ),
      padding: padding,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (showHandle)
            Center(
              child: Container(
                width: 36,
                height: 4,
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: VetoColors.ruleStrong,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
          Flexible(child: child),
        ],
      ),
    );
  }
}

/// Sheet / dialog emblem: the glyph inside a tilted stamp tile that slams
/// down when the sheet opens.
class SheetEmblem extends StatelessWidget {
  const SheetEmblem({super.key, required this.icon, this.color = VetoColors.veto, this.size = 64});

  final IconData icon;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: StampSlam(
        delay: const Duration(milliseconds: 120),
        ringColor: color,
        child: Transform.rotate(
          angle: -0.08,
          child: Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(size * 0.22),
              border: Border.all(color: color, width: 2),
            ),
            child: Icon(icon, color: color, size: size * 0.5),
          ),
        ),
      ),
    );
  }
}
