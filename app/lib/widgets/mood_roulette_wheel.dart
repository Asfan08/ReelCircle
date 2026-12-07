import 'dart:math' as math;

import 'package:flutter/material.dart';

/// One slice of the wheel.
class RouletteSegment {
  const RouletteSegment({required this.label, required this.color});
  final String label;
  final Color color;
}

/// CUSTOM COMPONENT: an animated prize wheel drawn with CustomPainter.
///
/// Tap the centre button to spin. The wheel picks a random segment, spins
/// several full turns with an ease-out curve and stops with that segment under
/// the pointer, then calls [onResult] with its index.
class MoodRouletteWheel extends StatefulWidget {
  const MoodRouletteWheel({
    super.key,
    required this.segments,
    required this.onResult,
    this.size = 300,
    this.spinDuration = const Duration(milliseconds: 4200),
  });

  final List<RouletteSegment> segments;
  final ValueChanged<int> onResult;
  final double size;
  final Duration spinDuration;

  @override
  State<MoodRouletteWheel> createState() => _MoodRouletteWheelState();
}

class _MoodRouletteWheelState extends State<MoodRouletteWheel> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  Animation<double> _rotation = const AlwaysStoppedAnimation(0);
  double _currentAngle = 0;
  final _random = math.Random();

  bool get _spinning => _controller.isAnimating;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.spinDuration);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _spin() {
    final n = widget.segments.length;
    if (_spinning || n == 0) return;

    final target = _random.nextInt(n);
    final sweep = 2 * math.pi / n;

    // The pointer is at the top. Segment i covers [i*sweep, (i+1)*sweep]
    // measured clockwise from the top, so to centre segment i under the pointer
    // the wheel must end at rotation = -(i + 0.5) * sweep (mod 2*pi).
    final desired = (2 * math.pi - (target + 0.5) * sweep) % (2 * math.pi);
    final base = _currentAngle - (_currentAngle % (2 * math.pi));
    final end = base + 2 * math.pi * 5 + desired; // 5 extra turns for drama

    _rotation = Tween<double>(begin: _currentAngle, end: end)
        .animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic));
    _controller
      ..reset()
      ..forward().whenComplete(() {
        _currentAngle = end % (2 * math.pi);
        _rotation = AlwaysStoppedAnimation(_currentAngle);
        if (!mounted) return;
        setState(() {}); // re-enable the SPIN button
        widget.onResult(target);
      });
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          AnimatedBuilder(
            animation: _controller,
            builder: (context, _) => CustomPaint(
              size: Size.square(widget.size),
              painter: _WheelPainter(
                segments: widget.segments,
                rotation: _rotation.value,
                rimColor: scheme.surface,
                pointerColor: scheme.onSurface,
              ),
            ),
          ),
          Semantics(
            button: true,
            label: 'Spin the Mood Roulette',
            child: GestureDetector(
              onTap: _spin,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: widget.size * 0.26,
                height: widget.size * 0.26,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _spinning ? scheme.surfaceContainerHighest : scheme.primary,
                  boxShadow: const [BoxShadow(blurRadius: 10, color: Colors.black26)],
                ),
                alignment: Alignment.center,
                child: Text(
                  _spinning ? '...' : 'SPIN',
                  style: TextStyle(
                    color: _spinning ? scheme.onSurface : scheme.onPrimary,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.2,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _WheelPainter extends CustomPainter {
  _WheelPainter({
    required this.segments,
    required this.rotation,
    required this.rimColor,
    required this.pointerColor,
  });

  final List<RouletteSegment> segments;
  final double rotation;
  final Color rimColor;
  final Color pointerColor;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.width / 2 - 14;
    final n = segments.length;
    if (n == 0) return;
    final sweep = 2 * math.pi / n;
    final rect = Rect.fromCircle(center: center, radius: radius);

    // Rotating part: slices and labels.
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(rotation);
    canvas.translate(-center.dx, -center.dy);

    for (var i = 0; i < n; i++) {
      final start = -math.pi / 2 + i * sweep;
      canvas.drawArc(rect, start, sweep, true, Paint()..color = segments[i].color);
      canvas.drawArc(
        rect,
        start,
        sweep,
        true,
        Paint()
          ..color = rimColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
      _drawLabel(canvas, center, radius, start + sweep / 2, segments[i].label);
    }
    canvas.restore();

    // Outer rim.
    canvas.drawCircle(
      center,
      radius + 4,
      Paint()
        ..color = pointerColor.withValues(alpha: 0.15)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 8,
    );

    // Fixed pointer at the top.
    final pointer = Path()
      ..moveTo(center.dx - 14, center.dy - radius - 12)
      ..lineTo(center.dx + 14, center.dy - radius - 12)
      ..lineTo(center.dx, center.dy - radius + 16)
      ..close();
    canvas.drawShadow(pointer, Colors.black, 3, false);
    canvas.drawPath(pointer, Paint()..color = pointerColor);
  }

  void _drawLabel(Canvas canvas, Offset center, double radius, double angle, String text) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 12,
          fontWeight: FontWeight.w700,
          shadows: [Shadow(blurRadius: 2, color: Colors.black45)],
        ),
      ),
      maxLines: 1,
      ellipsis: '…',
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: radius * 0.62);

    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(angle);
    // Text runs outward along the radius, starting just outside the centre button.
    painter.paint(canvas, Offset(radius * 0.32, -painter.height / 2));
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _WheelPainter old) =>
      old.rotation != rotation || old.segments != segments || old.rimColor != rimColor;
}
