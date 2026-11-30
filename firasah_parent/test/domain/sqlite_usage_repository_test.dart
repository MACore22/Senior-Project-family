import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:firasah_parent/data/sqlite_usage_repository.dart';
import 'package:firasah_parent/domain/usage_repository.dart';

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;
  test('upsert isolates owners and sources and survives reopening', () async {
    final path = '${Directory.systemTemp.createTempSync().path}/usage.db';
    var db = await SqliteUsageRepository.open(path);
    var repo = SqliteUsageRepository(db);
    final day = DateTime(2026, 11, 1);
    UsageRecord record(String owner, UsageSource source, int minutes) =>
        UsageRecord(
          ownerId: owner,
          day: day,
          appId: 'browser',
          minutes: minutes,
          source: source,
        );
    await repo.upsert(record('a', UsageSource.demo, 20));
    await repo.upsert(record('a', UsageSource.demo, 30));
    await repo.upsert(record('b', UsageSource.demo, 40));
    await repo.upsert(record('a', UsageSource.androidUsageStats, 50));
    await db.close();
    db = await SqliteUsageRepository.open(path);
    repo = SqliteUsageRepository(db);
    final rows = await repo.forOwner(
      'a',
      UsageSource.demo,
      day,
      day.add(const Duration(days: 1)),
    );
    expect(rows, hasLength(1));
    expect(rows.single.minutes, 30);
    await db.close();
  });
}
