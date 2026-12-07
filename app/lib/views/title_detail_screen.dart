import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../core/enums.dart';
import '../data/models/media_title.dart';
import '../viewmodels/title_viewmodel.dart';
import '../widgets/common.dart';
import '../widgets/episode_progress_ring.dart';
import '../widgets/star_rating.dart';
import 'title_form_screen.dart';

/// SCREEN 3 - Title details: progress, quick +1 episode, rating, status, review.
class TitleDetailScreen extends StatelessWidget {
  const TitleDetailScreen({super.key, required this.titleId});

  final String titleId;

  Future<void> _delete(BuildContext context, MediaTitle t) async {
    final ok = await confirmDialog(context, title: 'Delete "${t.name}"?', message: 'This cannot be undone.');
    if (!ok || !context.mounted) return;
    await context.read<TitleViewModel>().deleteTitle(t.id);
    if (context.mounted) {
      Navigator.pop(context);
      showMessage(context, '"${t.name}" deleted');
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<TitleViewModel>();
    final t = vm.byId(titleId);
    if (t == null) {
      // Deleted (here or by a sync) while the screen was open.
      return Scaffold(
        appBar: AppBar(),
        body: const EmptyState(icon: Icons.search_off, title: 'Title not found', message: 'It may have been deleted.'),
      );
    }
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(t.type.label),
        actions: [
          IconButton(
            tooltip: 'Edit',
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => TitleFormScreen(existing: t))),
          ),
          IconButton(tooltip: 'Delete', icon: const Icon(Icons.delete_outline), onPressed: () => _delete(context, t)),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Header banner coloured by mood
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: [t.mood.color, t.mood.color.withValues(alpha: 0.55)]),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(t.name, style: theme.textTheme.headlineSmall?.copyWith(color: Colors.white, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 6),
                      Text('${t.genre} · ${t.mood.emoji} ${t.mood.label}', style: const TextStyle(color: Colors.white)),
                      const SizedBox(height: 4),
                      Text(
                        t.type.isEpisodic
                            ? '${t.totalEpisodes} episodes × ${t.durationMin} min'
                            : '${t.durationMin} min',
                        style: const TextStyle(color: Colors.white70),
                      ),
                    ],
                  ),
                ),
                Icon(t.type.icon, size: 48, color: Colors.white),
              ],
            ),
          ),
          const SizedBox(height: 20),
          // Progress
          Row(
            children: [
              EpisodeProgressRing(watched: t.watchedEpisodes, total: t.totalEpisodes, size: 90, color: t.status.color),
              const SizedBox(width: 20),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      t.type.isEpisodic ? 'Episode ${t.watchedEpisodes} of ${t.totalEpisodes}' : (t.watchedEpisodes > 0 ? 'Watched' : 'Not watched yet'),
                      style: theme.textTheme.titleMedium,
                    ),
                    Text(
                      t.minutesRemaining > 0 ? '${(t.minutesRemaining / 60).toStringAsFixed(1)} h left' : 'All done 🎉',
                      style: theme.textTheme.bodySmall,
                    ),
                    const SizedBox(height: 8),
                    FilledButton.icon(
                      onPressed: t.watchedEpisodes >= t.totalEpisodes ? null : () => vm.watchNextEpisode(t),
                      icon: const Icon(Icons.add),
                      label: Text(t.type.isEpisodic ? 'Watched next episode' : 'Mark as watched'),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SectionHeader('Status'),
          Wrap(
            spacing: 8,
            children: [
              for (final s in TitleStatus.values)
                ChoiceChip(
                  avatar: Icon(s.icon, size: 18, color: s.color),
                  label: Text(s.label),
                  selected: t.status == s,
                  onSelected: (_) => vm.setStatus(t, s),
                ),
            ],
          ),
          const SectionHeader('Your rating'),
          StarRating(rating: t.rating, size: 36, onChanged: (v) => vm.rate(t, v)),
          const SectionHeader('Review'),
          Text(
            t.review.isEmpty ? 'No review yet. Tap edit to write one.' : t.review,
            style: t.review.isEmpty ? theme.textTheme.bodyMedium?.copyWith(fontStyle: FontStyle.italic) : theme.textTheme.bodyLarge,
          ),
          const SizedBox(height: 24),
          Text(
            'Added ${DateFormat.yMMMd().format(t.createdAt.toLocal())} · Updated ${DateFormat.yMMMd().add_jm().format(t.updatedAt.toLocal())}',
            style: theme.textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}
