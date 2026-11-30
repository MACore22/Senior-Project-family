import 'dart:io';
import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:firasah_parent/data/sqlite_account_repository.dart';
import 'package:firasah_parent/data/sqlite_usage_repository.dart';
import 'package:firasah_parent/domain/account_repository.dart';
import 'package:firasah_parent/domain/usage_repository.dart';
import 'package:firasah_child/services/child_monitoring.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;
  const channel = MethodChannel('firasah/usage');
  test('imports historical Android days idempotently', () async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          if (call.method == 'hasAccess') return true;
          if (call.method == 'queryToday') {
            return {
              'events': [
                {
                  'package': 'example.app',
                  'timestamp': DateTime(
                    2026,
                    11,
                    26,
                    23,
                  ).millisecondsSinceEpoch,
                  'type': 'resume',
                },
                {
                  'package': 'example.app',
                  'timestamp': DateTime(2026, 11, 27, 1).millisecondsSinceEpoch,
                  'type': 'pause',
                },
              ],
              'days': [
                {
                  'day': '2026-11-26',
                  'apps': [
                    {'package': 'example.app', 'foregroundMillis': 120000},
                  ],
                },
                {
                  'day': '2026-11-27',
                  'apps': [
                    {'package': 'example.app', 'foregroundMillis': 180000},
                  ],
                },
              ],
            };
          }
          return null;
        });
    final dir = await Directory.systemTemp.createTemp('child-history-');
    final db = await SqliteAccountRepository.open('${dir.path}/accounts.db');
    final accounts = SqliteAccountRepository(db, iterations: 1000);
    final user = await accounts.register(
      displayName: 'Child',
      identifier: 'child',
      password: 'password123',
      role: AccountRole.child,
      age: 12,
    );
    final usageDb = await SqliteUsageRepository.open('${dir.path}/usage.db');
    final usage = SqliteUsageRepository(usageDb);
    final controller = await ChildMonitoring.open(accounts, usage);
    await controller.enable(user.id, guardianConfirmed: true);
    await controller.refresh(user.id, includeEvents: true);
    await controller.refresh(user.id, includeEvents: true);
    final rows = await usage.forOwner(
      user.id,
      UsageSource.androidUsageStats,
      DateTime(2026, 11, 26),
      DateTime(2026, 11, 28),
    );
    expect(rows.map((e) => e.minutes), [2, 3]);
    final sessions = await controller.sessions(user.id);
    expect(sessions, hasLength(1));
    expect(sessions.single.nighttime.inMinutes, 120);
    expect(await controller.lastRefresh(user.id), isNotNull);
    await controller.deleteData(user.id);
    expect(await controller.sessions(user.id), isEmpty);
    expect(await controller.lastRefresh(user.id), isNull);
    expect(
      await usage.forOwner(
        user.id,
        UsageSource.androidUsageStats,
        DateTime(2026, 11, 26),
        DateTime(2026, 11, 28),
      ),
      isEmpty,
    );
    await db.close();
    await usageDb.close();
    await dir.delete(recursive: true);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });
  test('monitoring requires guardian attestation, Android access and explicit enablement', () async {
    var access = false, queries = 0;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          if (call.method == 'hasAccess') return access;
          if (call.method == 'queryToday') {
            queries++;
            return {
              'day': '2026-11-27',
              'apps': [
                {'package': 'example.app', 'foregroundMillis': 180000},
              ],
            };
          }
          return null;
        });
    final dir = await Directory.systemTemp.createTemp('child-monitoring-');
    final db = await SqliteAccountRepository.open('${dir.path}/accounts.db');
    final accounts = SqliteAccountRepository(db, iterations: 1000);
    final user = await accounts.register(
      displayName: 'Child',
      identifier: 'child',
      password: 'password123',
      role: AccountRole.child,
      age: 12,
    );
    final usageDb = await SqliteUsageRepository.open('${dir.path}/usage.db');
    final usage = SqliteUsageRepository(usageDb);
    final controller = await ChildMonitoring.open(accounts, usage);
    await expectLater(
      controller.enable(user.id, guardianConfirmed: false),
      throwsStateError,
    );
    await expectLater(
      controller.enable(user.id, guardianConfirmed: true),
      throwsStateError,
    );
    await expectLater(controller.refresh(user.id), throwsStateError);
    expect(queries, 0);
    access = true;
    await controller.enable(user.id, guardianConfirmed: true);
    expect((await controller.status(user.id)).active, isTrue);
    await controller.refresh(user.id);
    await controller.refresh(user.id);
    final records = await usage.forOwner(
      user.id,
      UsageSource.androidUsageStats,
      DateTime(2026, 11, 27),
      DateTime(2026, 11, 28),
    );
    expect(records, hasLength(1));
    expect(records.single.minutes, 3);
    final pending = Completer<Object?>();
    final started = Completer<void>();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          if (call.method == 'hasAccess') return access;
          if (call.method == 'queryToday') {
            started.complete();
            return pending.future;
          }
          return null;
        });
    final refresh = controller.refresh(user.id);
    await started.future;
    await controller.disable(user.id);
    pending.complete({
      'day': '2026-11-27',
      'apps': [
        {'package': 'new.app', 'foregroundMillis': 120000},
      ],
    });
    await expectLater(refresh, throwsStateError);
    expect(
      await usage.forOwner(
        user.id,
        UsageSource.androidUsageStats,
        DateTime(2026, 11, 27),
        DateTime(2026, 11, 28),
      ),
      hasLength(1),
    );
    await controller.enable(user.id, guardianConfirmed: true);
    access = false;
    expect((await controller.status(user.id)).active, isFalse);
    await expectLater(controller.refresh(user.id), throwsStateError);
    expect(queries, 2);
    await controller.disable(user.id);
    expect((await controller.status(user.id)).enabled, isFalse);
    await accounts.signOut();
    await expectLater(controller.status(user.id), throwsStateError);
    await db.close();
    await usageDb.close();
    await dir.delete(recursive: true);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });
}
