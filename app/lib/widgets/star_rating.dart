import 'package:flutter/material.dart';

/// CUSTOM COMPONENT: a 0-5 star rating that can be tapped or dragged.
/// Pass [onChanged] = null for a read-only display. Tapping the current
/// rating again clears it back to 0.
class StarRating extends StatelessWidget {
  const StarRating({
    super.key,
    required this.rating,
    this.onChanged,
    this.size = 28,
    this.color = const Color(0xFFFFB300),
  });

  final int rating;
  final ValueChanged<int>? onChanged;
  final double size;
  final Color color;

  static const _max = 5;

  int _starAt(double dx) => (dx / size).ceil().clamp(0, _max).toInt();

  @override
  Widget build(BuildContext context) {
    final stars = Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(_max, (i) {
        final filled = i < rating;
        return AnimatedScale(
          scale: filled ? 1.0 : 0.88,
          duration: const Duration(milliseconds: 150),
          child: Icon(
            filled ? Icons.star_rounded : Icons.star_outline_rounded,
            size: size,
            color: filled ? color : Theme.of(context).colorScheme.outline,
          ),
        );
      }),
    );

    if (onChanged == null) {
      return Semantics(label: '$rating out of 5 stars', child: stars);
    }
    return Semantics(
      label: 'Rating: $rating out of 5. Tap to change.',
      slider: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapUp: (d) {
          final tapped = _starAt(d.localPosition.dx);
          onChanged!(tapped == rating ? 0 : tapped);
        },
        onHorizontalDragUpdate: (d) {
          final value = _starAt(d.localPosition.dx);
          if (value != rating) onChanged!(value);
        },
        child: stars,
      ),
    );
  }
}
