import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:firasah_parent/cloud/fixture_queue.dart';
import 'package:firasah_parent/cloud/fixture_sync.dart';
import 'package:firasah_parent/cloud/cloud_client.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;
  test('sixty-day fictional history queues idempotently and remains account-scoped', () async {
    final dir = await Directory.systemTemp.createTemp('fictional-history-');
    final db = await openDatabase(
      '${dir.path}/queue.db',
      version: 1,
      onCreate: (db, _) => db.execute(
        'CREATE TABLE queue (owner TEXT NOT NULL, device TEXT NOT NULL, batch TEXT NOT NULL, status TEXT NOT NULL, attempts INTEGER NOT NULL, next_at INTEGER NOT NULL, PRIMARY KEY(owner,device,batch))',
      ),
    );
    final queue = FixtureQueue(db);
    await queue.enqueueHistory('child', 'device');
    await queue.enqueueHistory('child', 'device');
    expect(await queue.pending('child', 'device'), hasLength(60));
    expect(await queue.pending('other', 'device'), isEmpty);
    await db.close();
    await dir.delete(recursive: true);
  });
  test('closing a worker queue does not close the foreground queue', () async {
    final directory = await Directory.systemTemp.createTemp(
      'independent-queues-',
    );
    await databaseFactory.setDatabasesPath(directory.path);
    final foreground = await FixtureQueue.open();
    final worker = await FixtureQueue.open();
    await worker.db.close();
    await foreground.enqueue('child', 'device', 'synthetic-batch-1');
    expect(await foreground.pending('child', 'device'), hasLength(1));
    await foreground.db.close();
    await directory.delete(recursive: true);
  });
  test(
    'queue persists unique fictional fixtures and isolates devices',
    () async {
      final dir = await Directory.systemTemp.createTemp('fixture-queue-');
      final db = await openDatabase(
        '${dir.path}/queue.db',
        version: 1,
        onCreate: (db, _) => db.execute(
          'CREATE TABLE queue (owner TEXT NOT NULL, device TEXT NOT NULL, batch TEXT NOT NULL, status TEXT NOT NULL, attempts INTEGER NOT NULL, next_at INTEGER NOT NULL, PRIMARY KEY(owner,device,batch))',
        ),
      );
      final queue = FixtureQueue(db);
      await queue.enqueue('child', 'device', 'synthetic-batch-1');
      await queue.enqueue('child', 'device', 'synthetic-batch-1');
      expect(await queue.pending('child', 'device'), hasLength(1));
      expect(await queue.pending('child', 'other'), isEmpty);
      expect(() => FixtureQueue.fixture('real-activity'), throwsArgumentError);
      expect(FixtureQueue.fixture('synthetic-history-v1-00'), {
        'batch_id': 'synthetic-history-v1-00',
        'day': '2020-02-01',
        'minutes': 60,
      });
      expect(FixtureQueue.fixture('synthetic-history-v1-59')['minutes'], 360);
      expect(FixtureQueue.fixture('synthetic-history-v1-28')['day'], '2020-02-29');
      expect(FixtureQueue.fixture('synthetic-history-v1-29')['day'], '2020-03-01');
      expect(FixtureQueue.fixture('synthetic-history-v1-40')['minutes'], 95);
      expect(
        () => FixtureQueue.fixture('synthetic-history-v1-60'),
        throwsArgumentError,
      );
      final sent = <String>[];
      await syncPendingFixtures(queue, 'child', 'device', (payload) async {
        sent.add(payload['batch_id'] as String);
        return payload['batch_id'] as String;
      });
      expect(sent, ['synthetic-batch-1']);
      expect(await queue.pending('child', 'device'), isEmpty);
      await queue.enqueue('child', 'device', 'synthetic-batch-2');
      await queue.enqueue('other', 'device', 'synthetic-batch-1');
      await expectLater(
        syncPendingFixtures(
          queue,
          'child',
          'device',
          (_) async => throw const CloudFailure('expired', status: 401),
        ),
        throwsA(isA<CloudFailure>()),
      );
      expect(await queue.pending('child', 'device'), hasLength(1));
      await expectLater(
        syncPendingFixtures(
          queue,
          'child',
          'device',
          (_) async => throw const CloudFailure('revoked', status: 403),
          ignoreBackoff: true,
        ),
        throwsA(isA<CloudFailure>()),
      );
      expect(await queue.pending('child', 'device'), isEmpty);
      expect(await queue.pending('other', 'device'), hasLength(1));
      await queue.failed('other', 'device', 'synthetic-batch-1', 0);
      final normal = await syncPendingFixtures(
        queue,
        'other',
        'device',
        (payload) async => payload['batch_id'] as String,
      );
      expect(normal, 0);
      final manual = await syncPendingFixtures(
        queue,
        'other',
        'device',
        (payload) async => payload['batch_id'] as String,
        ignoreBackoff: true,
      );
      expect(manual, 1);
      await queue.acknowledged('child', 'device', 'synthetic-batch-1');
      await queue.failed('child', 'device', 'synthetic-batch-1', 0);
      expect(await queue.pending('child', 'device'), isEmpty);
      await queue.clearDevice('child', 'device');
      expect(await queue.counts('child', 'device'), isEmpty);
      expect(await queue.counts('other', 'device'), isNotEmpty);
      await db.close();
      await dir.delete(recursive: true);
    },
  );
}
