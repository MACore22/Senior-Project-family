import 'dart:io';

import 'package:sqflite/sqflite.dart';

class FixtureQueue {
  FixtureQueue(this.db);
  final Database db;
  static Future<FixtureQueue> open() async {
    final path =
        '${await getDatabasesPath()}${Platform.pathSeparator}synthetic_queue.db';
    final db = await openDatabase(
      path,
      singleInstance: false,
      version: 1,
      onCreate: (db, _) => db.execute(
        'CREATE TABLE queue (owner TEXT NOT NULL, device TEXT NOT NULL, batch TEXT NOT NULL, status TEXT NOT NULL, attempts INTEGER NOT NULL, next_at INTEGER NOT NULL, PRIMARY KEY(owner,device,batch))',
      ),
    );
    return FixtureQueue(db);
  }

  static Map<String, Object> fixture(String batch) {
    if (batch == 'synthetic-batch-1') {
      return {'batch_id': batch, 'day': '2020-01-01', 'minutes': 42};
    }
    if (batch == 'synthetic-batch-2') {
      return {'batch_id': batch, 'day': '2020-01-02', 'minutes': 84};
    }
    final match = RegExp(r'^synthetic-history-v1-(\d{2})$').firstMatch(batch);
    if (match != null) {
      final index = int.parse(match.group(1)!);
      if (index < 60) {
        final day = DateTime.utc(2020, 2, 1).add(Duration(days: index));
        final minutes = index < 40
            ? 60 + (index % 7) * 5
            : index < 59
            ? 95 + (index - 40) * 3
            : 360;
        return {
          'batch_id': batch,
          'day': day.toIso8601String().substring(0, 10),
          'minutes': minutes,
        };
      }
    }
    throw ArgumentError('Only fixed fictional fixtures are allowed');
  }

  Future<void> enqueue(String owner, String device, String batch) async {
    fixture(batch);
    await db.insert('queue', {
      'owner': owner,
      'device': device,
      'batch': batch,
      'status': 'pending',
      'attempts': 0,
      'next_at': 0,
    }, conflictAlgorithm: ConflictAlgorithm.ignore);
  }

  Future<void> enqueueHistory(String owner, String device) async {
    final transaction = db.batch();
    for (var index = 0; index < 60; index++) {
      final batch = 'synthetic-history-v1-${index.toString().padLeft(2, '0')}';
      fixture(batch);
      transaction.insert('queue', {
        'owner': owner,
        'device': device,
        'batch': batch,
        'status': 'pending',
        'attempts': 0,
        'next_at': 0,
      }, conflictAlgorithm: ConflictAlgorithm.ignore);
    }
    await transaction.commit(noResult: true);
  }

  Future<List<Map<String, Object?>>> pending(String owner, String device) =>
      db.query(
        'queue',
        where: 'owner = ? AND device = ? AND status = ?',
        whereArgs: [owner, device, 'pending'],
      );

  Future<List<Map<String, Object?>>> counts(String owner, String device) =>
      db.rawQuery(
        'SELECT status, COUNT(*) AS count FROM queue WHERE owner = ? AND device = ? GROUP BY status',
        [owner, device],
      );
  Future<void> acknowledged(String owner, String device, String batch) => db
      .update(
        'queue',
        {'status': 'acknowledged'},
        where: 'owner = ? AND device = ? AND batch = ?',
        whereArgs: [owner, device, batch],
      )
      .then((_) {});
  Future<void> failed(
    String owner,
    String device,
    String batch,
    int attempts,
  ) async {
    final nextAttempts = attempts + 1;
    final seconds = 5 * (1 << (nextAttempts > 8 ? 8 : nextAttempts));
    await db.update(
      'queue',
      {
        'attempts': nextAttempts,
        'next_at': DateTime.now().millisecondsSinceEpoch + seconds * 1000,
        'status': nextAttempts >= 8 ? 'failed' : 'pending',
      },
      where: "owner = ? AND device = ? AND batch = ? AND status = 'pending'",
      whereArgs: [owner, device, batch],
    );
  }

  Future<void> discardPending(String owner, String device) => db
      .delete(
        'queue',
        where: "owner = ? AND device = ? AND status != 'acknowledged'",
        whereArgs: [owner, device],
      )
      .then((_) {});

  Future<void> clearDevice(String owner, String device) => db
      .delete(
        'queue',
        where: 'owner = ? AND device = ?',
        whereArgs: [owner, device],
      )
      .then((_) {});
}
