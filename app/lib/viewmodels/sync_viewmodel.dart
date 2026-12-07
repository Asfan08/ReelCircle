import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/local/app_database.dart';
import '../data/local/pending_ops_dao.dart';
import '../data/models/pending_operation.dart';
import '../data/sync/sync_service.dart';
import '../data/sync/sync_state.dart';

/// Exposes sync status and the outbox to the UI (badge + Sync screen).
class SyncViewModel extends ChangeNotifier {
  SyncViewModel({
    required SyncService service,
    required PendingOpsDao pendingOps,
    required AppDatabase database,
    required this.deviceId,
    required this.serverUrl,
  })  : _service = service,
        _pendingOps = pendingOps {
    _service.state.addListener(notifyListeners);
    _subscription = database.changes
        .where((t) => t == AppDatabase.tablePendingOps)
        .listen((_) => _loadQueue());
    _loadQueue();
  }

  final SyncService _service;
  final PendingOpsDao _pendingOps;
  late final StreamSubscription<String> _subscription;
  final String deviceId;
  final String serverUrl;

  List<PendingOperation> _queue = [];
  bool _manualSyncRunning = false;

  SyncState get state => _service.state.value;
  List<PendingOperation> get queue => _queue;
  bool get manualSyncRunning => _manualSyncRunning;

  Future<void> syncNow() async {
    _manualSyncRunning = true;
    notifyListeners();
    await _service.syncNow();
    _manualSyncRunning = false;
    notifyListeners();
  }

  /// Download everything from the server again (repairs a broken local copy).
  Future<void> fullResync() async {
    await _service.resetCursors();
    await syncNow();
  }

  Future<void> _loadQueue() async {
    _queue = await _pendingOps.getAll();
    notifyListeners();
  }

  @override
  void dispose() {
    _service.state.removeListener(notifyListeners);
    _subscription.cancel();
    super.dispose();
  }
}
