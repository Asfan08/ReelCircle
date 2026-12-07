import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/enums.dart';
import '../data/models/media_title.dart';
import '../viewmodels/title_viewmodel.dart';
import '../widgets/common.dart';
import '../widgets/mood_roulette_wheel.dart';
import '../widgets/mood_selector.dart';
import 'title_detail_screen.dart';

/// SCREEN 5 - Mood Roulette: pick a mood and how much time you have, then
/// spin the custom wheel to choose something from your watchlist.
/// Uses only local data, so it works fully offline.
class RouletteScreen extends StatefulWidget {
  const RouletteScreen({super.key});

  @override
  State<RouletteScreen> createState() => _RouletteScreenState();
}

class _RouletteScreenState extends State<RouletteScreen> {
  Mood? _mood;
  double _minutes = 120;

  static const _palette = [
    Color(0xFF6A3DE8), Color(0xFFE53935), Color(0xFFFFB300), Color(0xFF26A69A),
    Color(0xFF1E88E5), Color(0xFFAB47BC), Color(0xFF43A047), Color(0xFFF4511E),
  ];

  String get _timeLabel {
    final m = _minutes.round();
    return m < 60 ? '$m min' : '${m ~/ 60} h ${m % 60 == 0 ? '' : '${m % 60} min'}'.trim();
  }

  void _showResult(MediaTitle t) {
    final vm = context.read<TitleViewModel>();
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Tonight you\'re watching', style: Theme.of(ctx).textTheme.bodyLarge),
            const SizedBox(height: 8),
            Text(
              t.name,
              textAlign: TextAlign.center,
              style: Theme.of(ctx).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 4),
            Text('${t.mood.emoji} ${t.mood.label} · ${t.genre} · ${t.durationMin} min${t.type.isEpisodic ? ' per episode' : ''}'),
            const SizedBox(height: 20),
            FilledButton.icon(
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
              icon: const Icon(Icons.play_arrow_rounded),
              label: const Text('Start watching'),
              onPressed: () async {
                Navigator.pop(ctx);
                if (t.status != TitleStatus.watching) await vm.setStatus(t, TitleStatus.watching);
                if (!mounted) return;
                Navigator.push(context, MaterialPageRoute(builder: (_) => TitleDetailScreen(titleId: t.id)));
              },
            ),
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Spin again')),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<TitleViewModel>();
    final candidates = vm.rouletteCandidates(mood: _mood, maxMinutes: _minutes.round());
    // Show at most 12 slices so labels stay readable.
    final slice = candidates.take(12).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Mood Roulette')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        children: [
          Text('How are you feeling?', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 10),
          MoodSelector(selected: _mood, allowAny: true, onChanged: (m) => setState(() => _mood = m)),
          const SizedBox(height: 20),
          Row(
            children: [
              Text('Time available', style: Theme.of(context).textTheme.titleMedium),
              const Spacer(),
              Text(_timeLabel, style: const TextStyle(fontWeight: FontWeight.w700)),
            ],
          ),
          Slider(
            value: _minutes,
            min: 20,
            max: 240,
            divisions: 22,
            label: _timeLabel,
            onChanged: (v) => setState(() => _minutes = v),
          ),
          const SizedBox(height: 8),
          if (slice.length < 2)
            EmptyState(
              icon: Icons.casino_outlined,
              title: 'Not enough to spin',
              message: slice.isEmpty
                  ? 'No unfinished titles match this mood and time. Try "Any" or more time.'
                  : 'Only one match: "${slice.first.name}". Add more titles or widen the filters.',
              action: slice.length == 1
                  ? FilledButton(onPressed: () => _showResult(slice.first), child: const Text('Watch it'))
                  : null,
            )
          else ...[
            Center(
              child: MoodRouletteWheel(
                // Key changes with the candidate set so the wheel resets cleanly.
                key: ValueKey(slice.map((t) => t.id).join()),
                segments: [
                  for (var i = 0; i < slice.length; i++)
                    RouletteSegment(
                      label: slice[i].name,
                      color: _mood == null ? slice[i].mood.color : _palette[i % _palette.length],
                    ),
                ],
                onResult: (i) => _showResult(slice[i]),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              '${candidates.length} matching title${candidates.length == 1 ? '' : 's'}'
              '${candidates.length > slice.length ? ' (showing 12)' : ''}',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ],
      ),
    );
  }
}
