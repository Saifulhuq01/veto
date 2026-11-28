import 'package:flutter/material.dart';
import '../icons/glyph_paths.dart';

/// Draws one of Veto's glyphs as a live stroke, so it can "write itself".
///
/// [progress] 0→1 reveals the line along its length; filled dots pop in over
/// the last 30%. Used for nav tabs (the active tab redraws its icon) and for
/// the completion check / stamp moments.
class DrawnGlyph extends StatelessWidget {
  const DrawnGlyph(
    this.name, {
    super.key,
    this.size = 24,
    this.color = const Color(0xFFEEE7DB),
    this.progress = 1,
    this.strokeWidth = 1.8,
  });

  final String name;
  final double size;
  final Color color;
  final double progress;
  final double strokeWidth;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(
        painter: _GlyphPainter(name, color, progress.clamp(0, 1), strokeWidth),
      ),
    );
  }
}

class _GlyphPainter extends CustomPainter {
  _GlyphPainter(this.name, this.color, this.progress, this.strokeWidth);

  final String name;
  final Color color;
  final double progress;
  final double strokeWidth;

  static final _cache = <String, (Path, Path, double)>{};

  @override
  void paint(Canvas canvas, Size size) {
    final (path, dots, length) = _cache.putIfAbsent(name, () {
      final p = GlyphPaths.byName(name);
      final len = p.computeMetrics().fold<double>(0, (a, m) => a + m.length);
      return (p, GlyphPaths.dotsByName(name), len);
    });

    canvas.save();
    canvas.scale(size.width / 24, size.height / 24);

    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      // Bars and the bold ✕ are drawn heavier in the font too
      ..strokeWidth = strokeWidth * (name == 'stats' ? 1.75 : name == 'x' ? 1.45 : 1)
      ..strokeCap = StrokeCap.square
      ..strokeJoin = StrokeJoin.miter;

    if (progress >= 1) {
      canvas.drawPath(path, stroke);
    } else if (progress > 0) {
      // Reveal contours in order, each one fully before the next begins
      var remaining = length * progress;
      for (final m in path.computeMetrics()) {
        if (remaining <= 0) break;
        final take = remaining.clamp(0, m.length).toDouble();
        canvas.drawPath(m.extractPath(0, take), stroke);
        remaining -= m.length;
      }
    }

    final dotT = ((progress - 0.7) / 0.3).clamp(0.0, 1.0);
    if (dotT > 0) {
      final bounds = dots.getBounds();
      if (!bounds.isEmpty) {
        canvas.save();
        final c = bounds.center;
        final s = Curves.easeOutBack.transform(dotT);
        canvas.translate(c.dx, c.dy);
        canvas.scale(s);
        canvas.translate(-c.dx, -c.dy);
        canvas.drawPath(dots, Paint()..color = color);
        canvas.restore();
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_GlyphPainter old) =>
      old.progress != progress || old.color != color || old.name != name;
}

/// A [DrawnGlyph] that writes itself once when it first appears (or when
/// [trigger] changes).
class SelfDrawingGlyph extends StatefulWidget {
  const SelfDrawingGlyph(
    this.name, {
    super.key,
    this.size = 24,
    this.color = const Color(0xFFEEE7DB),
    this.duration = const Duration(milliseconds: 650),
    this.delay = Duration.zero,
    this.strokeWidth = 1.8,
    this.trigger,
  });

  final String name;
  final double size;
  final Color color;
  final Duration duration;
  final Duration delay;
  final double strokeWidth;
  final Object? trigger;

  @override
  State<SelfDrawingGlyph> createState() => _SelfDrawingGlyphState();
}

class _SelfDrawingGlyphState extends State<SelfDrawingGlyph>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: widget.duration);

  @override
  void initState() {
    super.initState();
    _play();
  }

  void _play() {
    _c.value = 0;
    Future.delayed(widget.delay, () {
      if (mounted) _c.forward();
    });
  }

  @override
  void didUpdateWidget(SelfDrawingGlyph old) {
    super.didUpdateWidget(old);
    if (old.trigger != widget.trigger) _play();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (_, __) => DrawnGlyph(
        widget.name,
        size: widget.size,
        color: widget.color,
        strokeWidth: widget.strokeWidth,
        progress: Curves.easeInOutCubic.transform(_c.value),
      ),
    );
  }
}
