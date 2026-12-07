import 'dart:math' as math;

import 'package:flutter/material.dart';

/// CUSTOM COMPONENT: circular progress showing watched / total episodes.
/// The arc animates whenever the value changes.
class EpisodeProgressRing extends StatelessWidget {
  const EpisodeProgressRing({
    super.key,
    required this.watched,
    required this.total,
    this.size = 56,
    this.color,
    this.showLabel = true,
  });

  final int watched;
  final int total;
  final double size;
  final Color? color;
  final bool showLabel;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final double value = total == 0 ? 0.0 : (watched / total).clamp(0.0, 1.0).toDouble();
    final ringColor = color ?? scheme.primary;

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: value),
      duration: const Duration(milliseconds: 600),
      curve: Curves.easeOutCubic,
      builder: (context, animated, _) => SizedBox(
        width: size,
        height: size,
        child: CustomPaint(
          painter: _RingPainter(
            value: animated,
            color: ringColor,
            trackColor: scheme.surfaceContainerHighest,
            stroke: size * 0.11,
          ),
          child: showLabel
              ? Center(
                  child: Text(
                    total <= 1 ? '${(value * 100).round()}%' : '$watched/$total',
                    style: TextStyle(fontSize: size * 0.2, fontWeight: FontWeight.w700),
                  ),
                )
              : null,
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({required this.value, required this.color, required this.trackColor, required this.stroke});

  final double value;
  final Color color;
  final Color trackColor;
  final double stroke;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final arcRect = rect.deflate(stroke / 2);
    final track = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke;
    final arc = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = stroke;
    canvas.drawArc(arcRect, 0, 2 * math.pi, false, track);
    if (value > 0) canvas.drawArc(arcRect, -math.pi / 2, 2 * math.pi * value, false, arc);
  }

  @override
  bool shouldRepaint(covariant _RingPainter old) =>
      old.value != value || old.color != color || old.trackColor != trackColor;
}
