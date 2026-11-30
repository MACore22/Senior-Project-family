import 'package:sqflite/sqflite.dart';

import '../domain/usage_repository.dart';

/// Local, source-labelled usage records. No account pairing or network access.
class SqliteUsageRepository implements UsageRepository {
  SqliteUsageRepository(this.database);
  final Database database;

  @override
  Future<void> deleteForOwner(String ownerId, UsageSource source) async {
    await database.delete('usage_records', where: 'owner_id = ? AND source = ?', whereArgs: [ownerId, source.name]);
  }

  Future<void> upsertAll(Iterable<UsageRecord> records) async {
    final batch = database.batch();
    for (final record in records) {
      if (record.minutes < 0) {
        throw ArgumentError('Duration cannot be negative');
      }
      batch.insert('usage_records', {
        'owner_id': record.ownerId,
        'day': _day(record.day),
        'app_id': record.appId,
        'minutes': record.minutes,
        'source': record.source.name,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    }
    await batch.commit(noResult: true);
  }

  static Future<Database> open(String path) => openDatabase(
    path,
    version: 1,
    onCreate: (db, version) => db.execute('''
        CREATE TABLE usage_records (
          owner_id TEXT NOT NULL, day TEXT NOT NULL, app_id TEXT NOT NULL,
          minutes INTEGER NOT NULL CHECK(minutes >= 0), source TEXT NOT NULL,
          PRIMARY KEY(owner_id, day, app_id, source)
        )
      '''),
  );

  @override
  Future<void> upsert(UsageRecord record) async {
    if (record.minutes < 0) throw ArgumentError('Duration cannot be negative');
    await database.insert('usage_records', {
      'owner_id': record.ownerId,
      'day': _day(record.day),
      'app_id': record.appId,
      'minutes': record.minutes,
      'source': record.source.name,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  @override
  Future<List<UsageRecord>> forOwner(
    String ownerId,
    UsageSource source,
    DateTime start,
    DateTime end,
  ) async {
    final rows = await database.query(
      'usage_records',
      where: 'owner_id = ? AND source = ? AND day >= ? AND day < ?',
      whereArgs: [ownerId, source.name, _day(start), _day(end)],
      orderBy: 'day ASC, app_id ASC',
    );
    return rows
        .map(
          (row) => UsageRecord(
            ownerId: row['owner_id'] as String,
            day: DateTime.parse(row['day'] as String),
            appId: row['app_id'] as String,
            minutes: row['minutes'] as int,
            source: UsageSource.values.byName(row['source'] as String),
          ),
        )
        .toList();
  }

  static String _day(DateTime value) =>
      '${value.year.toString().padLeft(4, '0')}-${value.month.toString().padLeft(2, '0')}-${value.day.toString().padLeft(2, '0')}';
}
