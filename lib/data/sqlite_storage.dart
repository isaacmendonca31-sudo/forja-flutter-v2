import 'package:sqflite/sqflite.dart';

import 'storage.dart';

/// Banco SQLite do aparelho: uma linha por registro.
class SqliteStorage implements Storage {
  SqliteStorage._(this._db);

  final Database _db;

  static Future<SqliteStorage> open() async {
    final dir = await getDatabasesPath();
    final db = await openDatabase(
      '$dir/forja.db',
      version: 1,
      onCreate: (db, _) => db.execute(
        'CREATE TABLE records ('
        'kind TEXT NOT NULL, id TEXT NOT NULL, data TEXT NOT NULL, '
        'PRIMARY KEY (kind, id))',
      ),
    );
    return SqliteStorage._(db);
  }

  @override
  Future<List<({String kind, String id, String data})>> readAll() async {
    final rows = await _db.query('records');
    return [
      for (final r in rows)
        (
          kind: r['kind'] as String,
          id: r['id'] as String,
          data: r['data'] as String,
        ),
    ];
  }

  @override
  Future<void> put(String kind, String id, String data) async {
    await _db.insert(
      'records',
      {'kind': kind, 'id': id, 'data': data},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<void> remove(String kind, String id) async {
    await _db.delete('records',
        where: 'kind = ? AND id = ?', whereArgs: [kind, id]);
  }
}
