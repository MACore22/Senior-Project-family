import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:firasah_parent/data/local_api.dart';
import 'package:firasah_parent/domain/account_repository.dart';

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;
  test('demo indicators persist once per child and day, with isolated read state and filters', () async {
    final dir = await Directory.systemTemp.createTemp('firasah-alerts-');
    var api = await LocalApi.open(directory: dir.path, iterations: 1000);
    final login = await api.call(
      '/auth/login',
      method: 'POST',
      body: {'email': 'parent@firasah.test', 'password': 'Demo@123456'},
    );
    final owner = login['access_token'] as String;
    final children = await api.call('/children', token: owner) as List;
    final date = DateTime.now();
    await api.refreshUsageAlerts(owner, date);
    await api.refreshUsageAlerts(owner, date);
    final alerts = await api.usageAlerts(owner);
    expect(alerts.length, 2);
    expect(
      alerts.every((a) => a['source'] == 'demo' && a['read'] == 0),
      isTrue,
    );
    expect(
      alerts.every(
        (a) =>
            (a['current_minutes'] as int) >= 0 &&
            (a['previous_minutes'] as int) >= 60,
      ),
      isTrue,
    );
    final childId = children.first['id'] as int;
    expect(await api.usageAlerts(owner, childId: childId), hasLength(1));
    final selected = (await api.usageAlerts(owner, childId: childId)).single;
    expect(
      await api.usageAlerts(owner, severity: selected['severity'] as String),
      isNotEmpty,
    );
    await api.markUsageAlertRead(owner, selected['id'] as int);
    await api.accounts.db.close();
    await api.profiles.close();
    await api.usage.database.close();
    api = await LocalApi.open(directory: dir.path, iterations: 1000);
    expect((await api.usageAlerts(owner, childId: childId)).single['read'], 1);
    final other = await api.accounts.register(
      displayName: 'Other',
      identifier: 'other',
      password: 'password123',
      role: AccountRole.parent,
    );
    expect(await api.usageAlerts(other.id), isEmpty);
    await expectLater(api.usageAlerts(owner), throwsStateError);
    await expectLater(
      api.markUsageAlertRead(other.id, selected['id'] as int),
      throwsStateError,
    );
    await api.accounts.db.close();
    await api.profiles.close();
    await api.usage.database.close();
    await dir.delete(recursive: true);
  });
}
