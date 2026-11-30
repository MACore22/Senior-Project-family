import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:firasah_parent/data/local_api.dart';

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;
  test('reports query stored demo usage for the signed-in parent', () async {
    final dir = await Directory.systemTemp.createTemp('firasah-report-');
    final api = await LocalApi.open(directory: dir.path, iterations: 1000);
    final session = await api.call(
      '/auth/login',
      method: 'POST',
      body: {'email': 'parent@firasah.test', 'password': 'Demo@123456'},
    );
    final owner = session['access_token'] as String;
    final children = await api.call('/children', token: owner) as List;
    final report = await api.localReport(owner, DateTime.now(), 1);
    expect(
      report.totalMinutes,
      children.fold<int>(0, (n, c) => n + (c['daily'] as int)),
    );
    expect(report.categoryMinutes, isNotEmpty);
    final childReport = await api.localReport(
      owner,
      DateTime.now(),
      1,
      childId: children.first['id'] as int,
    );
    expect(childReport.totalMinutes, children.first['daily']);
    await expectLater(
      api.localReport(owner, DateTime.now(), 1, childId: -999),
      throwsStateError,
    );
    await api.accounts.signOut();
    await expectLater(
      api.localReport(owner, DateTime.now(), 7),
      throwsStateError,
    );
    await api.accounts.db.close();
    await api.profiles.close();
    await api.usage.database.close();
    await dir.delete(recursive: true);
  });
}
