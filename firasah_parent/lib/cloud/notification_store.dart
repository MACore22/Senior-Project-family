import 'dart:io';

import 'package:sqflite/sqflite.dart';

/// A separate account-scoped cache; server records are fictional only.
class NotificationStore {
  NotificationStore(this.db);
  final Database db;

  static Future<NotificationStore> open() async => openAt(
    '${await getDatabasesPath()}${Platform.pathSeparator}hisn_notifications.db',
  );

  static Future<NotificationStore> openAt(String path) async =>
      NotificationStore(
        await openDatabase(
          path,
          version: 1,
          // Foreground screens and the worker can refresh simultaneously.
          // Share sqflite's connection rather than opening competing handles.
          singleInstance: true,
          onCreate: (db, _) => db.execute(
            'CREATE TABLE notices (owner TEXT NOT NULL, id TEXT NOT NULL, relationship_id TEXT NOT NULL, created_at INTEGER NOT NULL, read INTEGER NOT NULL, pending_read INTEGER NOT NULL DEFAULT 0, PRIMARY KEY(owner,id))',
          ),
        ),
      );

  /// The shared cache connection stays open until its engine shuts down.
  /// Closing it per request can invalidate another in-flight refresh.
  Future<void> release() async {}

  Future<List<Map<String, dynamic>>> merge(
    String owner,
    List<dynamic> records,
  ) async {
    return db.transaction((txn) async {
      final added = <Map<String, dynamic>>[];
      for (final raw in records) {
        if (raw is! Map ||
            raw['synthetic'] != true ||
            raw['id'] is! String ||
            raw['relationship_id'] is! String ||
            raw['created_at'] is! int ||
            raw['read'] is! bool) {
          throw const FormatException('Invalid fictional notification');
        }
        final row = <String, dynamic>{
          'owner': owner,
          'id': raw['id'],
          'relationship_id': raw['relationship_id'],
          'created_at': raw['created_at'],
          'read': raw['read'] == true ? 1 : 0,
          'pending_read': 0,
        };
        final inserted = await txn.rawInsert(
          'INSERT OR IGNORE INTO notices(owner,id,relationship_id,created_at,read,pending_read) VALUES(?,?,?,?,?,?)',
          [
            owner,
            row['id'],
            row['relationship_id'],
            row['created_at'],
            row['read'],
            0,
          ],
        );
        final changes =
            Sqflite.firstIntValue(await txn.rawQuery('SELECT changes()')) ?? 0;
        if (changes == 1 && inserted > 0) added.add(row);
        if (raw['read'] == true) {
          await txn.update(
            'notices',
            {'read': 1, 'pending_read': 0},
            where: 'owner=? AND id=?',
            whereArgs: [owner, raw['id']],
          );
        }
      }
      return added;
    });
  }

  Future<List<Map<String, Object?>>> list(String owner) => db.query(
    'notices',
    where: 'owner=?',
    whereArgs: [owner],
    orderBy: 'created_at DESC',
    limit: 100,
  );
  Future<void> markRead(String owner, String id) async {
    await db.update(
      'notices',
      {'read': 1, 'pending_read': 1},
      where: 'owner=? AND id=?',
      whereArgs: [owner, id],
    );
  }

  Future<List<String>> pendingReads(String owner) async => (await db.query(
    'notices',
    columns: ['id'],
    where: 'owner=? AND pending_read=1',
    whereArgs: [owner],
  )).map((r) => r['id']! as String).toList();
  Future<void> acknowledgeRead(String owner, String id) async {
    await db.update(
      'notices',
      {'pending_read': 0},
      where: 'owner=? AND id=?',
      whereArgs: [owner, id],
    );
  }

  Future<void> deleteOwner(String owner) async {
    await db.delete('notices', where: 'owner=?', whereArgs: [owner]);
  }
}
