import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/config.dart';
import '../../core/exceptions.dart';
import '../local/pending_ops_dao.dart';
import '../local/syncable_local_source.dart';
import '../models/pending_operation.dart';
import '../remote/api_client.dart';
import '../remote/resource_api.dart';
import 'sync_state.dart';

/// Keeps the local SQLite database and the server in step.
///
/// Offline-first flow:
///  1. Every user change is written to SQLite straight away and queued in
///     `pending_ops` (the outbox) by a repository.
///  2. When the server is reachable, [syncNow] PUSHES the queue in order
///     (POST / PUT / DELETE), then PULLS everything that changed on the server
///     since the last sync (GET ?since=cursor).
///  3. Conflicts: the server rejects an edit older than its own copy with
///     409. The newer server copy wins ("last write wins") and replaces the
///     local record.
///
/// Sync runs on start-up, shortly after each local change, when the network
/// comes back, every [_retryInterval] while work is pending, and on demand.
class SyncService {
  SyncService({
    required ApiClient api,
    required PendingOpsDao pendingOps,
    required Map<String, SyncableLocalSource> localSources,
    required SharedPreferences prefs,
    Connectivity? connectivity,
  })  : _api = api,
        _pendingOps = pendingOps,
        _localSources = localSources,
        _prefs = prefs,
        _connectivity = connectivity ?? Connectivity(),
        _resources = {for (final name in localSources.keys) name: ResourceApi(api, name)};

  final ApiClient _api;
  final PendingOpsDao _pendingOps;
  final Map<String, SyncableLocalSource> _localSources;
  final Map<String, ResourceApi> _resources;
  final SharedPreferences _prefs;
  final Connectivity _connectivity;

  static const _retryInterval = Duration(seconds: 30);
  static const _maxLog = 40;

  final ValueNotifier<SyncState> state = ValueNotifier(const SyncState());

  StreamSubscription<List<ConnectivityResult>>? _connectivitySub;
  Timer? _debounce;
  Timer? _retryTimer;
  bool _running = false;
  bool _runAgain = false;

  Future<void> start() async {
    await _refreshPendingCount();
    _connectivitySub = _connectivity.onConnectivityChanged.listen((results) {
      final hasNetwork = results.any((r) => r != ConnectivityResult.none);
      if (hasNetwork) {
        _log('Network available - syncing');
        syncNow();
      } else {
        _setState(state.value.copyWith(status: SyncStatus.offline));
        _log('Network lost - working offline');
      }
    });
    _retryTimer = Timer.periodic(_retryInterval, (_) {
      final s = state.value;
      if (s.pendingCount > 0 || s.status == SyncStatus.offline || s.status == SyncStatus.error) {
        syncNow();
      }
    });
    unawaited(syncNow());
  }

  /// Called by repositories after a local change. Waits briefly so several
  /// quick edits go out together.
  void requestSync() {
    unawaited(_refreshPendingCount());
    _debounce?.cancel();
    _debounce = Timer(AppConfig.syncDebounce, syncNow);
  }

  /// Runs a full push + pull. Safe to call repeatedly: overlapping calls are merged.
  Future<void> syncNow() async {
    if (_running) {
      _runAgain = true;
      return;
    }
    _running = true;
    try {
      do {
        _runAgain = false;
        await _syncOnce();
      } while (_runAgain);
    } finally {
      _running = false;
    }
  }

  Future<void> _syncOnce() async {
    if (!await _api.ping()) {
      _setState(state.value.copyWith(status: SyncStatus.offline));
      await _refreshPendingCount();
      return;
    }
    _setState(state.value.copyWith(status: SyncStatus.syncing));
    try {
      final pushed = await _push();
      final pulled = await _pull();
      if (pushed + pulled > 0) _log('Synced: $pushed sent, $pulled received');
      _setState(state.value.copyWith(
        status: SyncStatus.synced,
        lastSyncedAt: DateTime.now(),
        clearError: true,
      ));
    } on NetworkException catch (e) {
      _log('Connection lost during sync: ${e.message}');
      _setState(state.value.copyWith(status: SyncStatus.offline, lastError: e.message));
    } catch (e) {
      _log('Sync error: $e');
      _setState(state.value.copyWith(status: SyncStatus.error, lastError: e.toString()));
    }
    await _refreshPendingCount();
  }

  /// Sends queued changes oldest-first. Returns how many were confirmed.
  Future<int> _push() async {
    var sent = 0;
    for (final op in await _pendingOps.getAll()) {
      final api = _resources[op.entity];
      if (api == null) {
        await _pendingOps.remove(op.id!);
        continue;
      }
      try {
        await _sendOperation(api, op);
        await _pendingOps.remove(op.id!);
        sent++;
      } on ConflictException catch (e) {
        // Server has a newer version: it wins and replaces our local copy.
        if (e.serverCopy != null) {
          await _localSources[op.entity]!.applyRemote(e.serverCopy!);
        }
        await _pendingOps.remove(op.id!);
        _setState(state.value.copyWith(conflictsResolved: state.value.conflictsResolved + 1));
        _log('Conflict on ${op.entity}: kept the newer server version');
      } on NotFoundException {
        // Deleting something the server no longer has is already "done".
        await _pendingOps.remove(op.id!);
      } on ValidationException catch (e) {
        // Retrying invalid data will never succeed, so drop it and record why.
        await _pendingOps.remove(op.id!);
        _log('Server rejected a ${op.type.name} on ${op.entity}: ${e.message}');
      } on NetworkException {
        rethrow; // Stop pushing; the rest stays queued for next time.
      } on ApiException catch (e) {
        await _pendingOps.markFailed(op.id!, e.toString());
        _log('Will retry ${op.type.name} on ${op.entity}: $e');
      }
    }
    return sent;
  }

  Future<void> _sendOperation(ResourceApi api, PendingOperation op) async {
    switch (op.type) {
      case OpType.create:
        final saved = await api.create(op.payload);
        // If an earlier attempt already created it, the server returns its
        // stored copy. Send our newer data as an update in that case.
        final serverTime = DateTime.parse(saved['updatedAt'] as String);
        final localTime = DateTime.parse(op.payload['updatedAt'] as String);
        if (serverTime.millisecondsSinceEpoch < localTime.millisecondsSinceEpoch) {
          await api.update(op.entityId, op.payload);
        }
      case OpType.update:
        await api.update(op.entityId, op.payload);
      case OpType.delete:
        await api.delete(op.entityId, updatedAt: op.payload['updatedAt'] as String?);
    }
  }

  /// Downloads server changes since the saved cursor. Returns how many were applied.
  Future<int> _pull() async {
    var applied = 0;
    for (final entry in _resources.entries) {
      final entity = entry.key;
      final cursorKey = 'sync_cursor_$entity';
      final delta = await entry.value.fetchChanges(since: _prefs.getString(cursorKey));
      // Records with unsent local edits are skipped so those edits are not overwritten.
      final pending = await _pendingOps.pendingEntityIds(entity);
      final local = _localSources[entity]!;
      for (final item in delta.items) {
        final id = item['id'] as String;
        if (pending.contains(id)) continue;
        if (item['deleted'] == true) {
          await local.removeLocal(id);
        } else {
          await local.applyRemote(item);
        }
        applied++;
      }
      await _prefs.setString(cursorKey, delta.serverTime);
    }
    return applied;
  }

  /// Forgets the sync cursors so the next sync downloads everything again.
  Future<void> resetCursors() async {
    for (final entity in _resources.keys) {
      await _prefs.remove('sync_cursor_$entity');
    }
  }

  Future<void> _refreshPendingCount() async {
    final count = await _pendingOps.count();
    if (count != state.value.pendingCount) {
      _setState(state.value.copyWith(pendingCount: count));
    }
  }

  void _log(String message) {
    final line = '${DateFormat('HH:mm:ss').format(DateTime.now())}  $message';
    final log = [line, ...state.value.log];
    _setState(state.value.copyWith(log: log.take(_maxLog).toList()));
  }

  void _setState(SyncState next) => state.value = next;

  void dispose() {
    _connectivitySub?.cancel();
    _debounce?.cancel();
    _retryTimer?.cancel();
    state.dispose();
  }
}
