import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:firasah_parent/data/local_api.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;
  test(
    'local profiles have persistent unique UUIDs and bounded manual priorities',
    () async {
      final dir = await Directory.systemTemp.createTemp('hisn-profile-');
      final api = await LocalApi.open(directory: dir.path, iterations: 1000);
      final result = await api.call(
        '/auth/login',
        method: 'POST',
        body: {'email': 'parent@firasah.test', 'password': 'Demo@123456'},
      ) as Map;
      final token = result['access_token'] as String;
      await api.call(
        '/children',
        method: 'POST',
        token: token,
        body: {'name': 'Test A', 'age': 8, 'importance': 90},
      );
      await api.call(
        '/children',
        method: 'POST',
        token: token,
        body: {'name': 'Test B', 'age': 12},
      );
      final children = await api.call('/children', token: token) as List;
      final a = children.firstWhere((c) => c['name'] == 'Test A');
      final b = children.firstWhere((c) => c['name'] == 'Test B');
      expect(a['importance'], 90);
      expect(b['importance'], 50);
      expect(a['profile_uuid'], isNot(b['profile_uuid']));
      expect(a['profile_uuid'], matches(RegExp(r'^[0-9a-f-]{36}$')));
      await api.call(
        '/children/${a['id']}',
        method: 'PATCH',
        token: token,
        body: {'importance': 70},
      );
      final updated = await api.call('/children', token: token) as List;
      expect(updated.firstWhere((c) => c['id'] == a['id'])['importance'], 70);
      await api.call('/children/${b['id']}', method: 'DELETE', token: token);
      expect(
        (await api.call('/children', token: token) as List).any(
          (c) => c['id'] == b['id'],
        ),
        isFalse,
      );
      await expectLater(
        api.call(
          '/children',
          method: 'POST',
          token: token,
          body: {'name': 'Bad', 'age': 8, 'importance': 101},
        ),
        throwsArgumentError,
      );
      await api.accounts.db.close();
      await api.profiles.close();
      await api.usage.database.close();
      await dir.delete(recursive: true);
    },
  );

  test(
    'existing version-one profiles are retained and get a default priority',
    () async {
      final dir = await Directory.systemTemp.createTemp(
        'hisn-profile-migration-',
      );
      final legacy = await openDatabase(
        '${dir.path}/firasah_profiles.db',
        version: 1,
        onCreate: (db, _) => db.execute(
          'CREATE TABLE profiles (id INTEGER PRIMARY KEY AUTOINCREMENT, owner TEXT NOT NULL, name TEXT NOT NULL, age INTEGER NOT NULL, preferences TEXT NOT NULL)',
        ),
      );
      await legacy.insert('profiles', {
        'owner': 'legacy-owner',
        'name': 'Existing',
        'age': 9,
        'preferences': '{}',
      });
      await legacy.close();
      final api = await LocalApi.open(directory: dir.path, iterations: 1000);
      final rows = await api.profiles.query(
        'profiles',
        where: 'owner=?',
        whereArgs: ['legacy-owner'],
      );
      expect(rows.single['name'], 'Existing');
      expect(rows.single['importance'], 50);
      expect(rows.single['profile_uuid'], matches(RegExp(r'^[0-9a-f-]{36}$')));
      await api.accounts.db.close();
      await api.profiles.close();
      await api.usage.database.close();
      await dir.delete(recursive: true);
    },
  );
}
