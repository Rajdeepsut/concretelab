import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

/// SQLite schema for ConcreteLab.
///
/// The database is local to the device and is the single source of truth for
/// projects, saved mix designs and material presets. No network is used.
class AppDatabase {
  AppDatabase._();

  static final AppDatabase instance = AppDatabase._();

  Database? _database;

  Future<Database> get database async {
    final existing = _database;
    if (existing != null) return existing;
    final opened = await _open();
    _database = opened;
    return opened;
  }

  Future<Database> _open() async {
    final path = join(await getDatabasesPath(), 'concretelab.db');
    return openDatabase(
      path,
      version: 1,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE projects (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            client TEXT NOT NULL DEFAULT '',
            location TEXT NOT NULL DEFAULT '',
            engineer TEXT NOT NULL DEFAULT '',
            notes TEXT NOT NULL DEFAULT '',
            is_favorite INTEGER NOT NULL DEFAULT 0,
            created_at INTEGER NOT NULL,
            updated_at INTEGER NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE designs (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            project_id INTEGER NOT NULL,
            title TEXT NOT NULL,
            grade TEXT NOT NULL,
            exposure TEXT NOT NULL,
            target_strength REAL NOT NULL,
            wc_ratio REAL NOT NULL,
            cement_kg REAL NOT NULL,
            input_json TEXT NOT NULL,
            created_at INTEGER NOT NULL,
            updated_at INTEGER NOT NULL,
            FOREIGN KEY (project_id) REFERENCES projects (id) ON DELETE CASCADE
          )
        ''');
        await db.execute('''
          CREATE TABLE materials (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            category TEXT NOT NULL,
            name TEXT NOT NULL,
            data_json TEXT NOT NULL,
            created_at INTEGER NOT NULL,
            updated_at INTEGER NOT NULL
          )
        ''');
        await db.execute(
          'CREATE INDEX idx_designs_project ON designs (project_id)',
        );
        await db.execute(
          'CREATE INDEX idx_designs_created ON designs (created_at DESC)',
        );
        await db.execute(
          'CREATE INDEX idx_materials_category ON materials (category)',
        );
      },
    );
  }

  Future<void> close() async {
    await _database?.close();
    _database = null;
  }

  Future<void> deleteAllData() async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete('designs');
      await txn.delete('projects');
      await txn.delete('materials');
    });
  }
}
