import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../core/enums.dart';
import '../data/models/media_title.dart';
import '../data/models/watch_party.dart';
import '../viewmodels/party_viewmodel.dart';
import '../viewmodels/title_viewmodel.dart';
import '../widgets/common.dart';
import '../widgets/title_card.dart';
import 'party_form_screen.dart';
import 'title_detail_screen.dart';

/// SCREEN 8 - Watch party details: countdown, guests, line-up and total runtime.
class PartyDetailScreen extends StatelessWidget {
  const PartyDetailScreen({super.key, required this.partyId});

  final String partyId;

  Future<void> _delete(BuildContext context, WatchParty p) async {
    final ok = await confirmDialog(context, title: 'Delete "${p.name}"?', message: 'This cannot be undone.');
    if (!ok || !context.mounted) return;
    await context.read<PartyViewModel>().deleteParty(p.id);
    if (context.mounted) {
      Navigator.pop(context);
      showMessage(context, 'Party deleted');
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<PartyViewModel>();
    final titlesVm = context.watch<TitleViewModel>();
    final p = vm.byId(partyId);
    if (p == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const EmptyState(icon: Icons.search_off, title: 'Party not found', message: 'It may have been deleted.'),
      );
    }
    final theme = Theme.of(context);
    // Titles in the line-up that still exist (some may have been deleted).
    final lineup = p.titleIds.map(titlesVm.byId).whereType<MediaTitle>().toList();
    // Approximate runtime: a whole film, or one episode of a series.
    final runtime = lineup.fold<int>(0, (sum, t) => sum + t.durationMin);
    final diff = p.partyDate.difference(DateTime.now());

    return Scaffold(
      appBar: AppBar(
        title: const Text('Watch party'),
        actions: [
          IconButton(
            tooltip: 'Edit',
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => PartyFormScreen(existing: p))),
          ),
          IconButton(tooltip: 'Delete', icon: const Icon(Icons.delete_outline), onPressed: () => _delete(context, p)),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: [p.status.color, p.status.color.withValues(alpha: 0.6)]),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(p.status.icon, color: Colors.white),
                    const SizedBox(width: 6),
                    Text(p.status.label, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                  ],
                ),
                const SizedBox(height: 10),
                Text(p.name, style: theme.textTheme.headlineSmall?.copyWith(color: Colors.white, fontWeight: FontWeight.w800)),
                const SizedBox(height: 6),
                Text(DateFormat('EEEE d MMMM, h:mm a').format(p.partyDate), style: const TextStyle(color: Colors.white)),
                Text(p.location, style: const TextStyle(color: Colors.white70)),
                if (p.isUpcoming) ...[
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      _CountdownBox(value: diff.inDays, label: 'days'),
                      _CountdownBox(value: diff.inHours % 24, label: 'hours'),
                      _CountdownBox(value: diff.inMinutes % 60, label: 'mins'),
                    ],
                  ),
                ],
              ],
            ),
          ),
          if (p.status == PartyStatus.upcoming) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: FilledButton.tonalIcon(
                    onPressed: () => vm.setStatus(p, PartyStatus.done),
                    icon: const Icon(Icons.celebration_outlined),
                    label: const Text('Mark as done'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => vm.setStatus(p, PartyStatus.cancelled),
                    icon: const Icon(Icons.event_busy_outlined),
                    label: const Text('Cancel party'),
                  ),
                ),
              ],
            ),
          ],
          SectionHeader('Guests (${p.guests.length})'),
          if (p.guests.isEmpty)
            const Text('No guests yet.')
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final g in p.guests) Chip(avatar: CircleAvatar(child: Text(g[0].toUpperCase())), label: Text(g)),
              ],
            ),
          SectionHeader(
            'Line-up (${lineup.length})',
            action: runtime > 0 ? Text('≈ ${(runtime / 60).toStringAsFixed(1)} h', style: theme.textTheme.bodySmall) : null,
          ),
          if (lineup.isEmpty) const Text('No titles chosen yet. Edit the party to add some.'),
          for (final t in lineup)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: TitleCard(
                title: t,
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => TitleDetailScreen(titleId: t.id))),
              ),
            ),
          if (p.notes.isNotEmpty) ...[
            const SectionHeader('Notes'),
            Text(p.notes, style: theme.textTheme.bodyLarge),
          ],
        ],
      ),
    );
  }
}

class _CountdownBox extends StatelessWidget {
  const _CountdownBox({required this.value, required this.label});
  final int value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(right: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(10)),
      child: Column(
        children: [
          Text('$value', style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800)),
          Text(label, style: const TextStyle(color: Colors.white70, fontSize: 11)),
        ],
      ),
    );
  }
}
