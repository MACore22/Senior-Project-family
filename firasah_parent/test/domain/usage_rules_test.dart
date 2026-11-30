import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:firasah_parent/data/local_api.dart';
import 'package:firasah_parent/domain/usage_change_indicator.dart';
import 'package:firasah_parent/domain/account_repository.dart';

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;
  test(
    'usage thresholds persist per local parent and reject invalid values',
    () async {
      final dir = await Directory.systemTemp.createTemp('firasah-rules-');
      var api = await LocalApi.open(directory: dir.path, iterations: 1000);
      final auth = await api.call(
        '/auth/login',
        method: 'POST',
        body: {'email': 'parent@firasah.test', 'password': 'Demo@123456'},
      );
      final id = auth['access_token'] as String;
      expect((await api.usagePolicy(id)).mediumPercent, 25);
      await api.saveUsagePolicy(
        id,
        const UsageChangePolicy(
          mediumPercent: 30,
          highPercent: 70,
          minimumBaselineMinutes: 90,
        ),
      );
      await expectLater(
        api.saveUsagePolicy(
          id,
          const UsageChangePolicy(mediumPercent: 70, highPercent: 30),
        ),
        throwsArgumentError,
      );
      final other = await api.accounts.register(
        displayName: 'Other',
        identifier: 'other',
        password: 'password123',
        role: AccountRole.parent,
      );
      expect((await api.usagePolicy(other.id)).mediumPercent, 25);
      await expectLater(api.usagePolicy(id), throwsStateError);
      await api.accounts.signIn(
        identifier: 'parent@firasah.test',
        password: 'Demo@123456',
      );
      await api.accounts.db.close();
      await api.profiles.close();
      await api.usage.database.close();
      api = await LocalApi.open(directory: dir.path, iterations: 1000);
      final saved = await api.usagePolicy(id);
      expect(saved.mediumPercent, 30);
      expect(saved.highPercent, 70);
      expect(saved.minimumBaselineMinutes, 90);
      await api.accounts.signOut();
      await expectLater(api.usagePolicy(id), throwsStateError);
      await api.accounts.db.close();
      await api.profiles.close();
      await api.usage.database.close();
      await dir.delete(recursive: true);
    },
  );
}
