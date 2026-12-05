// ignore_for_file: deprecated_member_use
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:firasah_parent/data/sqlite_account_repository.dart';
import 'package:firasah_parent/data/sqlite_usage_repository.dart';
import 'package:firasah_parent/domain/account_repository.dart';
import 'package:firasah_child/services/child_monitoring.dart';
import 'package:firasah_child/presentation/usage_access_page.dart';

Future<void> waitFor(WidgetTester tester, Finder finder) async {
  for (var i = 0; i < 500; i++) {
    await tester.pump(const Duration(milliseconds: 40));
    if (finder.evaluate().isNotEmpty) return;
    await Future<void>.delayed(const Duration(milliseconds: 20));
  }
  fail('Not found: $finder');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;
  testWidgets(
    'disclosure, consent, permission, manual refresh and revocation',
    (tester) async {
      await tester.runAsync(() async {
        var access = false, settingsOpened = 0, queries = 0;
        const channel = MethodChannel('firasah/usage');
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, (call) async {
              if (call.method == 'hasAccess') return access;
              if (call.method == 'openSettings') {
                settingsOpened++;
                return null;
              }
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
        final dir = await Directory.systemTemp.createTemp('usage-access-ui-');
        final db = await SqliteAccountRepository.open(
          '${dir.path}/accounts.db',
        );
        final accounts = SqliteAccountRepository(db, iterations: 1000);
        final child = await accounts.register(
          displayName: 'Child',
          identifier: 'child',
          password: 'password123',
          role: AccountRole.child,
          age: 12,
        );
        final usageDb = await SqliteUsageRepository.open(
          '${dir.path}/usage.db',
        );
        final usage = SqliteUsageRepository(usageDb);
        final controller = await ChildMonitoring.open(accounts, usage);
        await tester.pumpWidget(
          MaterialApp(
            home: UsageAccessPage(
              controller: controller,
              usage: usage,
              owner: child.id,
              arabic: false,
            ),
          ),
        );
        await waitFor(tester, find.text('About usage access'));
        await waitFor(tester, find.text('Monitoring is not active'));
        expect(
          find.textContaining('Real app activity is not uploaded'),
          findsOneWidget,
        );
        expect(queries, 0);
        expect(settingsOpened, 0);
        await tester.ensureVisible(find.byType(CheckboxListTile).first);
        await tester.tap(find.byType(CheckboxListTile).first);
        await tester.pump();
        await tester.ensureVisible(find.text('Open Android usage access'));
        await tester.tap(find.text('Open Android usage access'));
        for (var i = 0; i < 200 && settingsOpened == 0; i++) {
          await Future<void>.delayed(const Duration(milliseconds: 20));
          await tester.pump();
        }
        expect(settingsOpened, 1);
        for (var i = 0; i < 200; i++) {
          await Future<void>.delayed(const Duration(milliseconds: 20));
          await tester.pump();
          if (tester
                  .widget<TextButton>(
                    find.widgetWithText(TextButton, 'Recheck permission'),
                  )
                  .onPressed !=
              null) {
            break;
          }
        }
        access = true;
        await tester.ensureVisible(find.text('Recheck permission'));
        await tester.tap(find.text('Recheck permission'));
        await waitFor(tester, find.text('Android access granted'));
        for (var i = 0; i < 200; i++) {
          await Future<void>.delayed(const Duration(milliseconds: 20));
          await tester.pump();
          if (tester
                  .widget<FilledButton>(
                    find.widgetWithText(
                      FilledButton,
                      'Enable manual collection',
                    ),
                  )
                  .onPressed !=
              null) {
            break;
          }
        }
        await tester.ensureVisible(find.text('Enable manual collection'));
        await tester.tap(find.text('Enable manual collection'));
        await waitFor(tester, find.text('Manual collection enabled'));
        for (var i = 0; i < 200; i++) {
          await Future<void>.delayed(const Duration(milliseconds: 20));
          await tester.pump();
          if (tester
                  .widget<FilledButton>(
                    find.widgetWithText(
                      FilledButton,
                      'Refresh available history',
                    ),
                  )
                  .onPressed !=
              null) {
            break;
          }
        }
        await tester.ensureVisible(find.text('Refresh available history'));
        await tester.tap(find.text('Refresh available history'));
        await waitFor(tester, find.textContaining('example.app'));
        expect(queries, 1);
        for (var i = 0; i < 200; i++) {
          await Future<void>.delayed(const Duration(milliseconds: 20));
          await tester.pump();
          if (tester
                  .widget<TextButton>(
                    find.widgetWithText(TextButton, 'Recheck permission'),
                  )
                  .onPressed !=
              null) {
            break;
          }
        }
        access = false;
        await tester.ensureVisible(find.text('Recheck permission'));
        await tester.tap(find.text('Recheck permission'));
        await waitFor(
          tester,
          find.text('Android access revoked or unavailable'),
        );
        expect(queries, 1);
        await tester.pumpWidget(const SizedBox());
        await db.close();
        await usageDb.close();
        await dir.delete(recursive: true);
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, null);
      });
    },
  );
}
