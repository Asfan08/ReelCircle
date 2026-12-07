import 'package:sqflite/sqflite.dart';

import '../models/watch_party.dart';
import 'app_database.dart';
import 'syncable_local_source.dart';

/// SQLite access for watch parties.
class PartyLocalSource implements SyncableLocalSource {
  PartyLocalSource(this._database);

  final AppDatabase _database;
  Database get _db => _database.db;
  static const _table = AppDatabase.tableParties;

  Future<List<WatchParty>> getAll() async {
    final rows = await _db.query(_table, orderBy: 'party_date ASC');
    return rows.map(WatchParty.fromMap).toList();
  }

  Future<WatchParty?> getById(String id) async {
    final rows = await _db.query(_table, where: 'id = ?', whereArgs: [id], limit: 1);
    return rows.isEmpty ? null : WatchParty.fromMap(rows.first);
  }

  Future<void> upsert(WatchParty party) async {
    await _db.insert(_table, party.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
    _database.notifyChanged(_table);
  }

  Future<void> delete(String id) async {
    await _db.delete(_table, where: 'id = ?', whereArgs: [id]);
    _database.notifyChanged(_table);
  }

  @override
  Future<void> applyRemote(Map<String, dynamic> json) => upsert(WatchParty.fromJson(json));

  @override
  Future<void> removeLocal(String id) => delete(id);
}
