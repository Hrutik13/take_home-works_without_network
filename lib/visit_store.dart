import 'dart:io';
import 'dart:math';

import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

class Visit {
  const Visit({
    required this.id,
    required this.shop,
    required this.outcome,
    required this.note,
    required this.photoPath,
    required this.createdAt,
    required this.synced,
    required this.attempts,
  });

  final int id;
  final String shop;
  final String outcome;
  final String note;
  final String? photoPath;
  final DateTime createdAt;
  final bool synced;
  final int attempts;

  factory Visit.fromMap(Map<String, Object?> row) {
    return Visit(
      id: row['id'] as int,
      shop: row['shop'] as String,
      outcome: row['outcome'] as String,
      note: row['note'] as String,
      photoPath: row['photo_path'] as String?,
      createdAt: DateTime.fromMillisecondsSinceEpoch(
        row['created_at'] as int,
      ),
      synced: row['synced'] == 1,
      attempts: row['attempts'] as int,
    );
  }
}

class VisitStore {
  VisitStore._();

  static final instance = VisitStore._();
  Database? _database;

  Future<Database> get database async {
    return _database ??= await openDatabase(
      p.join(await getDatabasesPath(), 'field_notes.db'),
      version: 2,
      onCreate: (db, _) {
        return db.execute('''
          CREATE TABLE visits (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            shop TEXT NOT NULL,
            outcome TEXT NOT NULL,
            note TEXT NOT NULL,
            photo_path TEXT,
            created_at INTEGER NOT NULL,
            synced INTEGER NOT NULL DEFAULT 0,
            attempts INTEGER NOT NULL DEFAULT 0
          )
        ''');
      },
      onUpgrade: (db, oldVersion, _) async {
        if (oldVersion < 2) {
          await db.execute('ALTER TABLE visits ADD COLUMN photo_path TEXT');
        }
      },
    );
  }

  Future<List<Visit>> today() async {
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, now.day).millisecondsSinceEpoch;
    final end = DateTime(now.year, now.month, now.day + 1).millisecondsSinceEpoch;
    final rows = await (await database).query(
      'visits',
      where: 'created_at >= ? AND created_at < ?',
      whereArgs: [start, end],
      orderBy: 'created_at DESC',
    );

    return rows.map(Visit.fromMap).toList();
  }

  Future<int> add(
    String shop,
    String outcome,
    String note, {
    String? photoPath,
  }) async {
    return (await database).insert('visits', {
      'shop': shop,
      'outcome': outcome,
      'note': note,
      'photo_path': photoPath,
      'created_at': DateTime.now().millisecondsSinceEpoch,
    });
  }

  Future<String> persistPhoto(String sourcePath) async {
    final photoDirectory = Directory(
      p.join(await getDatabasesPath(), 'visit_photos'),
    );
    await photoDirectory.create(recursive: true);

    final extension = p.extension(sourcePath);
    final destination = p.join(
      photoDirectory.path,
      'shop_${DateTime.now().microsecondsSinceEpoch}$extension',
    );
    await File(sourcePath).copy(destination);
    return destination;
  }

  Future<void> recordSyncAttempt(int id, {required bool success}) async {
    await (await database).rawUpdate(
      'UPDATE visits SET attempts = attempts + 1, synced = ? WHERE id = ?',
      [success ? 1 : 0, id],
    );
  }

  Future<List<int>> pendingIds() async {
    final rows = await (await database).query(
      'visits',
      columns: ['id'],
      where: 'synced = 0',
    );

    return rows.map((row) => row['id'] as int).toList();
  }

  Future<Visit?> getById(int id) async {
    final rows = await (await database).query(
      'visits',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );

    return rows.isEmpty ? null : Visit.fromMap(rows.first);
  }
}

/// Local stand-in for a server. It occasionally simulates a transient failure.
class SyncStub {
  final Random _random = Random();

  Future<void> send(Visit visit) async {
    await Future<void>.delayed(const Duration(milliseconds: 650));
    if (_random.nextInt(4) == 0) {
      throw Exception('Temporary connection issue');
    }
  }
}
