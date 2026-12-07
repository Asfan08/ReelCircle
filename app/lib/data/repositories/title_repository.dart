import '../local/app_database.dart';
import '../local/pending_ops_dao.dart';
import '../local/title_local_source.dart';
import '../models/media_title.dart';
import '../models/pending_operation.dart';
import '../sync/sync_service.dart';

/// The single entry point ViewModels use for titles.
///
/// Writes go to SQLite immediately (so the UI updates even offline), then the
/// change is queued in the outbox and a background sync is requested.
class TitleRepository {
  TitleRepository({
    required TitleLocalSource local,
    required PendingOpsDao pendingOps,
    required SyncService sync,
    required AppDatabase database,
  })  : _local = local,
        _pendingOps = pendingOps,
        _sync = sync,
        _database = database;

  static const entity = 'titles';

  final TitleLocalSource _local;
  final PendingOpsDao _pendingOps;
  final SyncService _sync;
  final AppDatabase _database;

  /// Fires whenever titles change locally or arrive from the server.
  Stream<void> get changes => _database.changes.where((t) => t == AppDatabase.tableTitles);

  Future<List<MediaTitle>> getAll() => _local.getAll();

  Future<MediaTitle?> getById(String id) => _local.getById(id);

  Future<void> create(MediaTitle title) => _save(title, OpType.create);

  Future<void> update(MediaTitle title) => _save(title.copyWith(updatedAt: DateTime.now()), OpType.update);

  Future<void> delete(String id) async {
    await _local.delete(id);
    await _pendingOps.enqueue(PendingOperation(
      entity: entity,
      entityId: id,
      type: OpType.delete,
      payload: {'updatedAt': DateTime.now().toUtc().toIso8601String()},
      createdAt: DateTime.now(),
    ));
    _sync.requestSync();
  }

  Future<void> _save(MediaTitle title, OpType type) async {
    await _local.upsert(title);
    await _pendingOps.enqueue(PendingOperation(
      entity: entity,
      entityId: title.id,
      type: type,
      payload: title.toJson(),
      createdAt: DateTime.now(),
    ));
    _sync.requestSync();
  }
}
