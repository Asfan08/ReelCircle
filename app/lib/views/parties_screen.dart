import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../data/models/watch_party.dart';
import '../viewmodels/party_viewmodel.dart';
import '../viewmodels/sync_viewmodel.dart';
import '../widgets/common.dart';
import '../widgets/sync_status_badge.dart';
import 'party_detail_screen.dart';
import 'party_form_screen.dart';

/// SCREEN 6 - Watch parties: upcoming and past events.
class PartiesScreen extends StatelessWidget {
  const PartiesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<PartyViewModel>();
    final upcoming = vm.upcoming;
    final past = vm.past;

    return Scaffold(
      appBar: AppBar(title: const Text('Watch parties'), actions: const [SyncStatusBadge(), SizedBox(width: 12)]),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PartyFormScreen())),
        icon: const Icon(Icons.celebration_outlined),
        label: const Text('Plan a party'),
      ),
      body: RefreshIndicator(
        onRefresh: () => context.read<SyncViewModel>().syncNow(),
        child: vm.isLoading
            ? const Center(child: CircularProgressIndicator())
            : (upcoming.isEmpty && past.isEmpty)
                ? ListView(
                    children: const [
                      EmptyState(
                        icon: Icons.groups_outlined,
                        title: 'No watch parties yet',
                        message: 'Plan a movie night: pick a date, invite friends and choose the line-up.',
                      ),
                    ],
                  )
                : ListView(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
                    children: [
                      SectionHeader('Upcoming (${upcoming.length})'),
                      if (upcoming.isEmpty) const Text('Nothing planned. Tap "Plan a party".'),
                      for (final p in upcoming) _PartyCard(party: p),
                      if (past.isNotEmpty) ...[
                        SectionHeader('Past & cancelled (${past.length})'),
                        for (final p in past) _PartyCard(party: p, dimmed: true),
                      ],
                    ],
                  ),
      ),
    );
  }
}

class _PartyCard extends StatelessWidget {
  const _PartyCard({required this.party, this.dimmed = false});

  final WatchParty party;
  final bool dimmed;

  String _countdown() {
    final diff = party.partyDate.difference(DateTime.now());
    if (diff.isNegative) return '';
    if (diff.inDays >= 1) return 'in ${diff.inDays} day${diff.inDays == 1 ? '' : 's'}';
    if (diff.inHours >= 1) return 'in ${diff.inHours} h';
    return 'starting soon';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = party.status.color;
    return Opacity(
      opacity: dimmed ? 0.7 : 1,
      child: Card(
        elevation: 0,
        margin: const EdgeInsets.only(bottom: 10),
        color: color.withValues(alpha: 0.10),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => PartyDetailScreen(partyId: party.id))),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                // Calendar-style date block
                Container(
                  width: 56,
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(12)),
                  child: Column(
                    children: [
                      Text(DateFormat('MMM').format(party.partyDate).toUpperCase(),
                          style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700)),
                      Text(DateFormat('d').format(party.partyDate),
                          style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800)),
                    ],
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(party.name, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                      Text('${DateFormat('EEE, h:mm a').format(party.partyDate)} · ${party.location}',
                          maxLines: 1, overflow: TextOverflow.ellipsis),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const Icon(Icons.people_outline, size: 16),
                          Text(' ${party.guests.length}   '),
                          const Icon(Icons.movie_outlined, size: 16),
                          Text(' ${party.titleIds.length}'),
                          const Spacer(),
                          Text(
                            dimmed ? party.status.label : _countdown(),
                            style: TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: 12),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
