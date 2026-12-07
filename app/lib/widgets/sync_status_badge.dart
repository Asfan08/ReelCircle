import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/sync/sync_state.dart';
import '../viewmodels/sync_viewmodel.dart';

/// CUSTOM COMPONENT: a live pill showing online/offline/syncing state and the
/// number of changes still waiting to upload. Tap opens the Sync screen.
class SyncStatusBadge extends StatelessWidget {
  const SyncStatusBadge({super.key, this.onTap});

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<SyncViewModel>().state;
    final (IconData icon, String label, Color color) = switch (state.status) {
      SyncStatus.offline => (Icons.cloud_off_rounded, 'Offline', const Color(0xFF9E9E9E)),
      SyncStatus.syncing => (Icons.sync_rounded, 'Syncing', const Color(0xFF1E88E5)),
      SyncStatus.synced => (Icons.cloud_done_rounded, 'Synced', const Color(0xFF43A047)),
      SyncStatus.error => (Icons.error_outline_rounded, 'Sync issue', const Color(0xFFE53935)),
      SyncStatus.idle => (Icons.cloud_queue_rounded, 'Connecting', const Color(0xFF78909C)),
    };
    final pending = state.pendingCount;

    return Semantics(
      button: onTap != null,
      label: 'Sync status: $label${pending > 0 ? ', $pending changes waiting' : ''}',
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: color.withValues(alpha: 0.5)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              state.status == SyncStatus.syncing
                  ? SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(strokeWidth: 2, color: color),
                    )
                  : Icon(icon, size: 16, color: color),
              const SizedBox(width: 6),
              Text(label, style: TextStyle(color: color, fontWeight: FontWeight.w600, fontSize: 12)),
              if (pending > 0) ...[
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                  decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(10)),
                  child: Text(
                    '$pending',
                    style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
