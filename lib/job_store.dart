import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import 'print_job.dart';

class JobStore {
  JobStore._();
  static final JobStore instance = JobStore._();

  static const dbFileName = 'print_ledger.db';
  static Database? _db;

  Future<Database> get database async {
    _db ??= await _open();
    return _db!;
  }

  Future<Database> _open() async {
    final folder = await getDatabasesPath();
    return openDatabase(
      join(folder, dbFileName),
      version: 2,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE jobs(
            id       INTEGER PRIMARY KEY AUTOINCREMENT,
            ticketNo TEXT    NOT NULL UNIQUE,
            customer TEXT    NOT NULL,
            service  TEXT    NOT NULL,
            pages    INTEGER NOT NULL,
            phone    TEXT
          )
        ''');
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        // v1 -> v2: existing rows are kept, new column defaults to NULL
        if (oldVersion < 2) {
          await db.execute('ALTER TABLE jobs ADD COLUMN phone TEXT');
        }
      },
    );
  }

  Future<int> addJob(PrintJob job) async {
    final db = await database;
    return db.insert('jobs', job.toMap(),
        conflictAlgorithm: ConflictAlgorithm.abort);
  }

  Future<List<PrintJob>> jobs({String? search}) async {
    final db = await database;
    final rows = await db.query(
      'jobs',
      where: (search == null || search.isEmpty)
          ? null
          : 'customer LIKE ? OR ticketNo LIKE ?',
      whereArgs: (search == null || search.isEmpty)
          ? null
          : ['%$search%', '%$search%'],
      orderBy: 'customer ASC',
    );
    return rows.map(PrintJob.fromMap).toList();
  }

  Future<int> updateJob(PrintJob job) async {
    final db = await database;
    return db.update('jobs', job.toMap(),
        where: 'id = ?', whereArgs: [job.id]);
  }

  Future<int> removeJob(int id) async {
    final db = await database;
    return db.delete('jobs', where: 'id = ?', whereArgs: [id]);
  }

  Future<List<Map<String, Object?>>> serviceBreakdown() async {
    final db = await database;
    return db.rawQuery(
      'SELECT service, COUNT(*) AS n, SUM(pages) AS totalPages '
      'FROM jobs GROUP BY service ORDER BY n DESC',
    );
  }
}
