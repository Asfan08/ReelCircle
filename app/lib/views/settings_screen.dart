import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../data/models/pending_operation.dart';
import '../data/sample_data.dart';
import '../data/sync/sync_state.dart';
import '../viewmodels/party_viewmodel.dart';
import '../viewmodels/settings_viewmodel.dart';
import '../viewmodels/sync_viewmodel.dart';
import '../viewmodels/title_viewmodel.dart';
import '../widgets/common.dart';
import '../widgets/sync_status_badge.dart';

/// SCREEN 9 - Sync & settings: connection status, the offline outbox,
/// sync log, manual sync, sample data and theme.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  Future<void> _loadSamples(BuildContext context) async {
    final titlesVm = context.read<TitleViewModel>();
    final partiesVm = context.read<PartyViewModel>();
    final titles = SampleData.titles();
    for (final t in titles) {
      await titlesVm.addTitle(t);
    }
    await partiesVm.addParty(SampleData.party(titles));
    if (context.mounted) showMessage(context, 'Added ${titles.length} sample titles and 1 party');
  }

  @override
  Widget build(BuildContext context) {
    final sync = context.watch<SyncViewModel>();
    final settings = context.watch<SettingsViewModel>();
    final s = sync.state;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Sync & settings')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
        children: [
          Card(
            elevation: 0,
            color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text('Connection', style: theme.textTheme.titleMedium),
                      const Spacer(),
                      const SyncStatusBadge(),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _InfoRow('Last synced', s.lastSyncedAt == null ? 'Never' : DateFormat('d MMM, h:mm:ss a').format(s.lastSyncedAt!)),
                  _InfoRow('Waiting to upload', '${s.pendingCount} change${s.pendingCount == 1 ? '' : 's'}'),
                  _InfoRow('Conflicts resolved', '${s.conflictsResolved}'),
                  if (s.lastError != null && s.status != SyncStatus.synced) _InfoRow('Last error', s.lastError!),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: sync.manualSyncRunning ? null : sync.syncNow,
                          icon: const Icon(Icons.sync),
                          label: const Text('Sync now'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: sync.manualSyncRunning ? null : sync.fullResync,
                          icon: const Icon(Icons.cloud_download_outlined),
                          label: const Text('Full re-sync'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          if (s.status == SyncStatus.offline)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(
                'You are offline. Everything still works: changes are saved on this phone '
                'and will upload automatically when the connection returns.',
                style: theme.textTheme.bodySmall,
              ),
            ),
          SectionHeader('Offline outbox (${sync.queue.length})'),
          if (sync.queue.isEmpty)
            Text('All changes are on the server ✓', style: theme.textTheme.bodyMedium)
          else
            for (final op in sync.queue.take(20)) _QueueTile(op: op),
          const SectionHeader('Sync log'),
          if (s.log.isEmpty)
            Text('No sync activity yet.', style: theme.textTheme.bodySmall)
          else
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.4),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final line in s.log.take(15))
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Text(line, style: const TextStyle(fontFamily: 'monospace', fontSize: 12)),
                    ),
                ],
              ),
            ),
          const SectionHeader('Appearance'),
          SegmentedButton<ThemeMode>(
            segments: const [
              ButtonSegment(value: ThemeMode.system, icon: Icon(Icons.brightness_auto), label: Text('System')),
              ButtonSegment(value: ThemeMode.light, icon: Icon(Icons.light_mode), label: Text('Light')),
              ButtonSegment(value: ThemeMode.dark, icon: Icon(Icons.dark_mode), label: Text('Dark')),
            ],
            selected: {settings.themeMode},
            onSelectionChanged: (set) => settings.setThemeMode(set.first),
          ),
          const SectionHeader('Demo data'),
          OutlinedButton.icon(
            onPressed: () => _loadSamples(context),
            icon: const Icon(Icons.auto_awesome_outlined),
            label: const Text('Load sample titles & party'),
          ),
          const SectionHeader('About'),
          _InfoRow('Server', sync.serverUrl),
          _InfoRow('Device ID', sync.deviceId),
          const _InfoRow('Version', '1.0.0'),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 140, child: Text(label, style: Theme.of(context).textTheme.bodySmall)),
          Expanded(child: SelectableText(value, style: const TextStyle(fontWeight: FontWeight.w600))),
        ],
      ),
    );
  }
}

class _QueueTile extends StatelessWidget {
  const _QueueTile({required this.op});
  final PendingOperation op;

  @override
  Widget build(BuildContext context) {
    final (IconData icon, Color color, String method) = switch (op.type) {
      OpType.create => (Icons.add_circle_outline, const Color(0xFF43A047), 'POST'),
      OpType.update => (Icons.edit_outlined, const Color(0xFF1E88E5), 'PUT'),
      OpType.delete => (Icons.delete_outline, const Color(0xFFE53935), 'DELETE'),
    };
    final name = op.payload['name'] as String? ?? op.entityId.substring(0, 8);
    return ListTile(
      dense: true,
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon, color: color),
      title: Text('$method /${op.entity}  ·  $name', maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text(
        op.lastError == null
            ? 'Queued ${DateFormat('h:mm:ss a').format(op.createdAt.toLocal())}'
            : 'Retry ${op.attempts}: ${op.lastError}',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}
