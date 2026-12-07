import 'package:flutter/material.dart';

import '../core/enums.dart';

/// CUSTOM COMPONENT: colour-coded emoji chips for choosing a mood.
/// With [allowAny] true, an extra "Any" chip maps to null.
class MoodSelector extends StatelessWidget {
  const MoodSelector({
    super.key,
    required this.selected,
    required this.onChanged,
    this.allowAny = false,
  });

  final Mood? selected;
  final ValueChanged<Mood?> onChanged;
  final bool allowAny;

  @override
  Widget build(BuildContext context) {
    final chips = <Widget>[
      if (allowAny)
        _MoodChip(
          emoji: '🎲',
          label: 'Any',
          color: Theme.of(context).colorScheme.primary,
          selected: selected == null,
          onTap: () => onChanged(null),
        ),
      for (final mood in Mood.values)
        _MoodChip(
          emoji: mood.emoji,
          label: mood.label,
          color: mood.color,
          selected: selected == mood,
          onTap: () => onChanged(mood),
        ),
    ];
    return Wrap(spacing: 8, runSpacing: 8, children: chips);
  }
}

class _MoodChip extends StatelessWidget {
  const _MoodChip({
    required this.emoji,
    required this.label,
    required this.color,
    required this.selected,
    required this.onTap,
  });

  final String emoji;
  final String label;
  final Color color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: selected,
      button: true,
      label: '$label mood',
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: selected ? color : color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: color, width: selected ? 2 : 1),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(emoji, style: const TextStyle(fontSize: 16)),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: selected ? Colors.white : null,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
