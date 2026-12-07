import '../local/app_database.dart';
import '../local/party_local_source.dart';
import '../local/pending_ops_dao.dart';
import '../models/pending_operation.dart';
import '../models/watch_party.dart';
import '../sync/sync_service.dart';

/// Entry point for watch-party data. Same offline-first pattern as TitleRepository.
class PartyRepository {
  PartyRepository({
    required PartyLocalSource local,
    required PendingOpsDao pendingOps,
    required SyncService sync,
    required AppDatabase database,
  })  : _local = local,
        _pendingOps = pendingOps,
        _sync = sync,
        _database = database;

  static const entity = 'parties';

  final PartyLocalSource _local;
  final PendingOpsDao _pendingOps;
  final SyncService _sync;
  final AppDatabase _database;

  Stream<void> get changes => _database.changes.where((t) => t == AppDatabase.tableParties);

  Future<List<WatchParty>> getAll() => _local.getAll();

  Future<WatchParty?> getById(String id) => _local.getById(id);

  Future<void> create(WatchParty party) => _save(party, OpType.create);

  Future<void> update(WatchParty party) => _save(party.copyWith(updatedAt: DateTime.now()), OpType.update);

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

  Future<void> _save(WatchParty party, OpType type) async {
    await _local.upsert(party);
    await _pendingOps.enqueue(PendingOperation(
      entity: entity,
      entityId: party.id,
      type: type,
      payload: party.toJson(),
      createdAt: DateTime.now(),
    ));
    _sync.requestSync();
  }
}
