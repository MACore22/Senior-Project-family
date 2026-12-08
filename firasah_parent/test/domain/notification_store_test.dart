import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:firasah_parent/cloud/notification_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;
  test(
    'simultaneous refreshes share a connection and deduplicate records',
    () async {
      final dir = await Directory.systemTemp.createTemp(
        'hisn-notice-concurrent-',
      );
      final path = '${dir.path}/test.db';
      final first = await NotificationStore.openAt(path);
      final second = await NotificationStore.openAt(path);
      expect(identical(first.db, second.db), isTrue);
      final row = {
        'id': 'n1',
        'relationship_id': 'r1',
        'created_at': 1,
        'read': false,
        'synthetic': true,
      };
      await Future.wait([
        first.merge('parent', [row]),
        second.merge('parent', [row]),
      ]);
      expect(await first.list('parent'), hasLength(1));
      await first.db.close();
      await dir.delete(recursive: true);
    },
  );
  test(
    'history persists, deduplicates and isolates pending read state by account',
    () async {
      final dir = await Directory.systemTemp.createTemp('hisn-notifications-');
      final store = await NotificationStore.openAt('${dir.path}/test.db');
      final row = {
        'id': 'n1',
        'relationship_id': 'r1',
        'created_at': 100,
        'read': false,
        'synthetic': true,
      };
      expect(await store.merge('parent-a', [row]), hasLength(1));
      expect(await store.merge('parent-a', [row]), isEmpty);
      await store.markRead('parent-a', 'n1');
      await store.merge('parent-a', [row]);
      expect((await store.list('parent-a')).single['read'], 1);
      expect(await store.pendingReads('parent-a'), ['n1']);
      expect(await store.list('parent-b'), isEmpty);
      await store.db.close();
      final reopened = await NotificationStore.openAt('${dir.path}/test.db');
      expect(await reopened.pendingReads('parent-a'), ['n1']);
      await reopened.acknowledgeRead('parent-a', 'n1');
      expect(await reopened.pendingReads('parent-a'), isEmpty);
      await reopened.db.close();
      await dir.delete(recursive: true);
    },
  );
}
