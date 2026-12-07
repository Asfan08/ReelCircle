import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../core/enums.dart';
import '../viewmodels/party_viewmodel.dart';
import '../viewmodels/sync_viewmodel.dart';
import '../viewmodels/title_viewmodel.dart';
import '../widgets/common.dart';
import '../widgets/episode_progress_ring.dart';
import '../widgets/sync_status_badge.dart';
import 'home_shell.dart';
import 'party_detail_screen.dart';
import 'title_detail_screen.dart';
import 'title_form_screen.dart';

/// SCREEN 1 - Dashboard: stats, continue watching, next party, mood mix.
/// Everything is calculated from the local database, so it works offline.
class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key, required this.onNavigate});

  final ValueChanged<int> onNavigate;

  String _greeting() {
    final h = DateTime.now().hour;
    if (h < 12) return 'Good morning';
    if (h < 17) return 'Good afternoon';
    return 'Good evening';
  }

  @override
  Widget build(BuildContext context) {
    final titles = context.watch<TitleViewModel>();
    final parties = context.watch<PartyViewModel>();
    final theme = Theme.of(context);
    final next = parties.nextParty;

    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () => context.read<SyncViewModel>().syncNow(),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(_greeting(), style: theme.textTheme.bodyLarge),
                        Text('ReelCircle', style: theme.textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800)),
                      ],
                    ),
                  ),
                  SyncStatusBadge(onTap: () => onNavigate(Tabs.settings)),
                ],
              ),
              const SizedBox(height: 16),
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 1.25,
                children: [
                  StatTile(icon: Icons.video_library, value: '${titles.totalCount}', label: 'On your watchlist', color: theme.colorScheme.primary),
                  StatTile(icon: Icons.check_circle, value: '${titles.completedCount}', label: 'Completed', color: TitleStatus.completed.color),
                  StatTile(icon: Icons.schedule, value: titles.hoursWatched.toStringAsFixed(1), label: 'Hours watched', color: const Color(0xFF1E88E5)),
                  StatTile(
                    icon: Icons.star_rounded,
                    value: titles.averageRating == 0 ? '-' : titles.averageRating.toStringAsFixed(1),
                    label: 'Average rating',
                    color: const Color(0xFFFFB300),
                  ),
                ],
              ),
              // Mood Roulette call to action
              const SizedBox(height: 16),
              Card(
                elevation: 0,
                color: theme.colorScheme.primaryContainer,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  leading: const Text('🎡', style: TextStyle(fontSize: 34)),
                  title: const Text('Can\'t decide what to watch?', style: TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: const Text('Spin the Mood Roulette'),
                  trailing: const Icon(Icons.arrow_forward_rounded),
                  onTap: () => onNavigate(Tabs.roulette),
                ),
              ),
              SectionHeader(
                'Continue watching',
                action: TextButton(onPressed: () => onNavigate(Tabs.watchlist), child: const Text('See all')),
              ),
              if (titles.continueWatching.isEmpty)
                _HintCard(
                  text: 'Nothing in progress. Add a title to get started.',
                  actionLabel: 'Add title',
                  onAction: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const TitleFormScreen())),
                )
              else
                SizedBox(
                  height: 150,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: titles.continueWatching.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 12),
                    itemBuilder: (context, i) {
                      final t = titles.continueWatching[i];
                      return SizedBox(
                        width: 130,
                        child: Card(
                          elevation: 0,
                          color: t.mood.color.withValues(alpha: 0.15),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(16),
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(builder: (_) => TitleDetailScreen(titleId: t.id)),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(10),
                              child: Column(
                                children: [
                                  EpisodeProgressRing(watched: t.watchedEpisodes, total: t.totalEpisodes, size: 64, color: t.mood.color),
                                  const Spacer(),
                                  Text(t.name, maxLines: 2, textAlign: TextAlign.center, overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(fontWeight: FontWeight.w600)),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              SectionHeader(
                'Next watch party',
                action: TextButton(onPressed: () => onNavigate(Tabs.parties), child: const Text('All parties')),
              ),
              if (next == null)
                _HintCard(text: 'No party planned yet.', actionLabel: 'Plan one', onAction: () => onNavigate(Tabs.parties))
              else
                Card(
                  elevation: 0,
                  color: PartyStatus.upcoming.color.withValues(alpha: 0.12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: PartyStatus.upcoming.color,
                      child: Text(DateFormat('d').format(next.partyDate), style: const TextStyle(color: Colors.white)),
                    ),
                    title: Text(next.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Text(
                      '${DateFormat('EEE d MMM, h:mm a').format(next.partyDate)} · ${next.location}\n'
                      '${next.guests.length} guests · ${next.titleIds.length} titles',
                    ),
                    isThreeLine: true,
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => PartyDetailScreen(partyId: next.id)),
                    ),
                  ),
                ),
              if (titles.moodBreakdown.isNotEmpty) ...[
                const SectionHeader('Your mood mix'),
                _MoodBar(breakdown: titles.moodBreakdown),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _HintCard extends StatelessWidget {
  const _HintCard({required this.text, required this.actionLabel, required this.onAction});
  final String text;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      color: Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Expanded(child: Text(text)),
            FilledButton.tonal(onPressed: onAction, child: Text(actionLabel)),
          ],
        ),
      ),
    );
  }
}

/// Horizontal stacked bar showing how the watchlist splits by mood.
class _MoodBar extends StatelessWidget {
  const _MoodBar({required this.breakdown});
  final Map<Mood, int> breakdown;

  @override
  Widget build(BuildContext context) {
    final total = breakdown.values.fold<int>(0, (a, b) => a + b);
    final entries = breakdown.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: SizedBox(
            height: 16,
            child: Row(
              children: [
                for (final e in entries) Expanded(flex: e.value, child: Container(color: e.key.color)),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 12,
          runSpacing: 6,
          children: [
            for (final e in entries)
              Text('${e.key.emoji} ${e.key.label} ${(e.value / total * 100).round()}%',
                  style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      ],
    );
  }
}
