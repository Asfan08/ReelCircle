/// Where synchronisation currently stands. Shown by the SyncStatusBadge.
enum SyncStatus { idle, offline, syncing, synced, error }

class SyncState {
  const SyncState({
    this.status = SyncStatus.idle,
    this.pendingCount = 0,
    this.lastSyncedAt,
    this.lastError,
    this.conflictsResolved = 0,
    this.log = const [],
  });

  final SyncStatus status;

  /// Changes saved on the phone but not yet confirmed by the server.
  final int pendingCount;
  final DateTime? lastSyncedAt;
  final String? lastError;

  /// How many times the server's newer copy replaced an older local edit.
  final int conflictsResolved;

  /// Recent sync events, newest first (shown on the Sync screen).
  final List<String> log;

  bool get isOnline => status == SyncStatus.synced || status == SyncStatus.syncing;

  SyncState copyWith({
    SyncStatus? status,
    int? pendingCount,
    DateTime? lastSyncedAt,
    String? lastError,
    bool clearError = false,
    int? conflictsResolved,
    List<String>? log,
  }) {
    return SyncState(
      status: status ?? this.status,
      pendingCount: pendingCount ?? this.pendingCount,
      lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
      lastError: clearError ? null : (lastError ?? this.lastError),
      conflictsResolved: conflictsResolved ?? this.conflictsResolved,
      log: log ?? this.log,
    );
  }
}
