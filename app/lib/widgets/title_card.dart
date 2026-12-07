import 'package:flutter/material.dart';

import '../data/models/media_title.dart';
import 'episode_progress_ring.dart';
import 'star_rating.dart';

/// Reusable list card for a watchlist title (used on Watchlist and Party screens).
class TitleCard extends StatelessWidget {
  const TitleCard({super.key, required this.title, this.onTap, this.trailing});

  final MediaTitle title;
  final VoidCallback? onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final t = title;
    return Card(
      elevation: 0,
      color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.45),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              // Mood-coloured "poster" tile with the type icon.
              Container(
                width: 52,
                height: 68,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [t.mood.color, t.mood.color.withValues(alpha: 0.6)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(t.type.icon, color: Colors.white),
                    const SizedBox(height: 4),
                    Text(t.mood.emoji, style: const TextStyle(fontSize: 14)),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      t.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${t.type.label} · ${t.genre} · ${t.durationMin} min${t.type.isEpisodic ? '/ep' : ''}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall,
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Icon(t.status.icon, size: 16, color: t.status.color),
                        const SizedBox(width: 4),
                        Text(t.status.label, style: TextStyle(color: t.status.color, fontSize: 12, fontWeight: FontWeight.w600)),
                        const SizedBox(width: 10),
                        if (t.rating > 0) StarRating(rating: t.rating, size: 14),
                      ],
                    ),
                  ],
                ),
              ),
              trailing ??
                  EpisodeProgressRing(
                    watched: t.watchedEpisodes,
                    total: t.totalEpisodes,
                    size: 46,
                    color: t.status.color,
                  ),
            ],
          ),
        ),
      ),
    );
  }
}
