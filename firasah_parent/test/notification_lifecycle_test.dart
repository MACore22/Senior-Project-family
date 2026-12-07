// ignore_for_file: deprecated_member_use
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:firasah_parent/data/local_api.dart';
import 'package:firasah_parent/main.dart';

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;
  testWidgets(
    'signed-in parent refreshes notifications on startup and resume',
    (tester) async {
      await tester.runAsync(() async {
        final dir = await Directory.systemTemp.createTemp(
          'hisn-notice-lifecycle-',
        );
        final api = await LocalApi.open(directory: dir.path, iterations: 1000);
        await api.accounts.signIn(
          identifier: 'parent@firasah.test',
          password: 'Demo@123456',
        );
        var calls = 0;
        await tester.pumpWidget(
          Firasah(
            localApi: api,
            refreshNotifications: (_) async {
              calls++;
            },
          ),
        );
        for (var i = 0; i < 100 && calls == 0; i++) {
          await tester.pump(const Duration(milliseconds: 50));
          await Future<void>.delayed(const Duration(milliseconds: 20));
        }
        expect(calls, 1);
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
        await tester.pump();
        expect(calls, 2);
        await tester.pumpWidget(const SizedBox());
        await api.accounts.db.close();
        await api.profiles.close();
        await api.usage.database.close();
      });
    },
  );
}
