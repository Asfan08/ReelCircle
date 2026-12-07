import 'dart:async';

import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// Opens the on-device SQLite database and announces table changes.
///
/// The local database is the app's "source of truth": screens always read from
/// it, so everything keeps working without a connection. The SyncService copies
/// changes between it and the server in the background.
class AppDatabase {
  AppDatabase._(this.db);

  final Database db;
  final _changes = StreamController<String>.broadcast();

  /// Emits a table name whenever rows in that table change
  /// (from the user or from a sync). ViewModels listen and reload.
  Stream<String> get changes => _changes.stream;

  void notifyChanged(String table) => _changes.add(table);

  static const tableTitles = 'titles';
  static const tableParties = 'parties';
  static const tablePendingOps = 'pending_ops';

  static Future<AppDatabase> open({String fileName = 'reelcircle.db'}) async {
    final path = p.join(await getDatabasesPath(), fileName);
    final db = await openDatabase(path, version: 1, onCreate: _create);
    return AppDatabase._(db);
  }

  static Future<void> _create(Database db, int version) async {
    await db.execute('''
      CREATE TABLE $tableTitles (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        type TEXT NOT NULL,
        genre TEXT NOT NULL,
        mood TEXT NOT NULL,
        duration_min INTEGER NOT NULL,
        total_episodes INTEGER NOT NULL,
        watched_episodes INTEGER NOT NULL,
        status TEXT NOT NULL,
        rating INTEGER NOT NULL,
        review TEXT NOT NULL,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )''');
    await db.execute('''
      CREATE TABLE $tableParties (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        party_date TEXT NOT NULL,
        location TEXT NOT NULL,
        notes TEXT NOT NULL,
        guests TEXT NOT NULL,
        title_ids TEXT NOT NULL,
        status TEXT NOT NULL,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )''');
    // Outbox of changes not yet confirmed by the server.
    await db.execute('''
      CREATE TABLE $tablePendingOps (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        entity TEXT NOT NULL,
        entity_id TEXT NOT NULL,
        op TEXT NOT NULL,
        payload TEXT NOT NULL,
        created_at TEXT NOT NULL,
        attempts INTEGER NOT NULL DEFAULT 0,
        last_error TEXT
      )''');
  }

  Future<void> close() async {
    await _changes.close();
    await db.close();
  }
}
