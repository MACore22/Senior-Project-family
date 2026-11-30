import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:firasah_parent/data/sqlite_usage_repository.dart';
import 'package:firasah_parent/domain/usage_repository.dart';

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;
  test('deleting demo activity leaves other accounts and real-source records intact', () async {
    final db = await SqliteUsageRepository.open(inMemoryDatabasePath);
    final repo = SqliteUsageRepository(db);
    final date = DateTime(2026, 11, 27);
    Future<void> add(String owner, UsageSource source) => repo.upsert(
      UsageRecord(
        ownerId: owner,
        day: date,
        appId: 'sample',
        minutes: 5,
        source: source,
      ),
    );
    await add('child1', UsageSource.demo);
    await add('child1', UsageSource.androidUsageStats);
    await add('child2', UsageSource.demo);
    await repo.deleteForOwner('child1', UsageSource.demo);
    Future<List<UsageRecord>> read(String owner, UsageSource source) =>
        repo.forOwner(owner, source, date, date.add(const Duration(days: 1)));
    expect(await read('child1', UsageSource.demo), isEmpty);
    expect(await read('child1', UsageSource.androidUsageStats), hasLength(1));
    expect(await read('child2', UsageSource.demo), hasLength(1));
    await db.close();
  });
}
