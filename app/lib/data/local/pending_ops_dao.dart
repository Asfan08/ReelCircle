import 'package:sqflite/sqflite.dart';

import '../models/pending_operation.dart';
import 'app_database.dart';

/// The offline "outbox". Changes are queued here and removed once the server
/// confirms them.
///
/// Queued changes for the same record are merged so only the minimum number of
/// requests is sent:
///   create + update  -> create (with the latest data)
///   update + update  -> update (latest data)
///   create + delete  -> nothing (the server never knew about it)
///   update + delete  -> delete
class PendingOpsDao {
  PendingOpsDao(this._database);

  final AppDatabase _database;
  Database get _db => _database.db;
  static const _table = AppDatabase.tablePendingOps;

  Future<void> enqueue(PendingOperation op) async {
    await _db.transaction((txn) async {
      final existing = await txn.query(
        _table,
        where: 'entity = ? AND entity_id = ?',
        whereArgs: [op.entity, op.entityId],
        orderBy: 'id ASC',
      );
      final hadCreate = existing.any((row) => row['op'] == OpType.create.name);

      // Drop the older queued changes for this record; the new one replaces them.
      await txn.delete(
        _table,
        where: 'entity = ? AND entity_id = ?',
        whereArgs: [op.entity, op.entityId],
      );

      if (op.type == OpType.delete && hadCreate) {
        return; // Created and deleted while offline: nothing to tell the server.
      }

      final merged = (op.type == OpType.update && hadCreate)
          ? PendingOperation(
              entity: op.entity,
              entityId: op.entityId,
              type: OpType.create,
              payload: op.payload,
              createdAt: op.createdAt,
            )
          : op;
      await txn.insert(_table, merged.toMap()..remove('id'));
    });
    _database.notifyChanged(_table);
  }

  Future<List<PendingOperation>> getAll() async {
    final rows = await _db.query(_table, orderBy: 'id ASC');
    return rows.map(PendingOperation.fromMap).toList();
  }

  Future<int> count() async {
    final result = await _db.rawQuery('SELECT COUNT(*) AS c FROM $_table');
    return Sqflite.firstIntValue(result) ?? 0;
  }

  Future<Set<String>> pendingEntityIds(String entity) async {
    final rows = await _db.query(_table, columns: ['entity_id'], where: 'entity = ?', whereArgs: [entity]);
    return rows.map((r) => r['entity_id'] as String).toSet();
  }

  Future<void> remove(int id) async {
    await _db.delete(_table, where: 'id = ?', whereArgs: [id]);
    _database.notifyChanged(_table);
  }

  Future<void> markFailed(int id, String error) async {
    await _db.rawUpdate(
      'UPDATE $_table SET attempts = attempts + 1, last_error = ? WHERE id = ?',
      [error, id],
    );
    _database.notifyChanged(_table);
  }
}
