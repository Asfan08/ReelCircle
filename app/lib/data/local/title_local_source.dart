import 'package:sqflite/sqflite.dart';

import '../models/media_title.dart';
import 'app_database.dart';
import 'syncable_local_source.dart';

/// SQLite access for watchlist titles.
class TitleLocalSource implements SyncableLocalSource {
  TitleLocalSource(this._database);

  final AppDatabase _database;
  Database get _db => _database.db;
  static const _table = AppDatabase.tableTitles;

  Future<List<MediaTitle>> getAll() async {
    final rows = await _db.query(_table, orderBy: 'updated_at DESC');
    return rows.map(MediaTitle.fromMap).toList();
  }

  Future<MediaTitle?> getById(String id) async {
    final rows = await _db.query(_table, where: 'id = ?', whereArgs: [id], limit: 1);
    return rows.isEmpty ? null : MediaTitle.fromMap(rows.first);
  }

  Future<void> upsert(MediaTitle title) async {
    await _db.insert(_table, title.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
    _database.notifyChanged(_table);
  }

  Future<void> delete(String id) async {
    await _db.delete(_table, where: 'id = ?', whereArgs: [id]);
    _database.notifyChanged(_table);
  }

  @override
  Future<void> applyRemote(Map<String, dynamic> json) => upsert(MediaTitle.fromJson(json));

  @override
  Future<void> removeLocal(String id) => delete(id);
}
