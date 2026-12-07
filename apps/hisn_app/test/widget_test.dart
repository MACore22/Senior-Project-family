// ignore_for_file: deprecated_member_use
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:firasah_parent/data/local_api.dart';
import 'package:hisn_app/main.dart';

class MemoryRoleStore implements RoleStore {
  String? value;
  @override
  Future<String?> read() async => value;
  @override
  Future<void> write(String role) async {
    value = role;
  }

  @override
  Future<void> clear() async {
    value = null;
  }
}

class BlockNetwork extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) =>
      throw StateError('Network blocked');
}

Future<void> waitFor(WidgetTester tester, Finder finder) async {
  for (var i = 0; i < 1500; i++) {
    await tester.pump(const Duration(milliseconds: 50));
    if (finder.evaluate().isNotEmpty) return;
    await Future<void>.delayed(const Duration(milliseconds: 20));
  }
  fail('Not found: $finder');
}

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;
  testWidgets(
    'real entry point switches independently authenticated roles offline',
    (tester) async {
      await tester.runAsync(() async {
        HttpOverrides.global = BlockNetwork();
        final dir = await Directory.systemTemp.createTemp('hisn-unified-');
        final api = await LocalApi.open(directory: dir.path, iterations: 1000);
        final store = MemoryRoleStore();
        final exits = <String>[];
        await tester.pumpWidget(
          HisnApp(
            roleStore: store,
            parentApi: api,
            childDirectory: dir.path,
            childIterations: 1000,
            cleanup: (role) async => exits.add(role),
          ),
        );
        await waitFor(tester, find.text('أنا ولي أمر'));
        tester.view.devicePixelRatio = 2.625;
        for (final size in const [
          Size(360, 640),
          Size(390, 844),
          Size(412, 915),
        ]) {
          tester.view.physicalSize = Size(
            size.width * 2.625,
            size.height * 2.625,
          );
          await tester.pump();
          expect(find.text('أنا طفل'), findsOneWidget);
          expect(tester.takeException(), isNull);
        }
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        await tester.pump();
        await tester.tap(find.text('أنا ولي أمر'));
        await waitFor(tester, find.text('English'));
        await tester.tap(find.text('English'));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byType(TextField).at(0),
          'child@firasah.test',
        );
        await tester.enterText(find.byType(TextField).at(1), 'Demo@123456');
        await tester.ensureVisible(find.text('Sign in'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Sign in'));
        await waitFor(
          tester,
          find.textContaining('Invalid parent credentials'),
        );
        expect(find.text('Amina'), findsNothing);
        await tester.enterText(
          find.byType(TextField).at(0),
          'parent@firasah.test',
        );
        await tester.enterText(find.byType(TextField).at(1), 'Demo@123456');
        await tester.ensureVisible(find.text('Sign in'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Sign in'));
        await waitFor(tester, find.text('Amina'));
        expect(store.value, 'parent');
        await tester.pumpWidget(const SizedBox());
        await tester.pumpWidget(
          HisnApp(
            roleStore: store,
            parentApi: api,
            childDirectory: dir.path,
            childIterations: 1000,
            cleanup: (role) async => exits.add(role),
          ),
        );
        await waitFor(tester, find.text('Amina'));
        await tester.tap(find.byTooltip('Sign out'));
        await waitFor(tester, find.text('أنا طفل'));
        expect(exits, ['parent']);
        await tester.tap(find.text('أنا طفل'));
        for (var i = 0; i < 100 && store.value != 'child'; i++) {
          await tester.pump(const Duration(milliseconds: 50));
          await Future<void>.delayed(const Duration(milliseconds: 20));
        }
        expect(store.value, 'child');
        await waitFor(tester, find.text('English'));
        await tester.tap(find.text('English'));
        await tester.pumpAndSettle();
        await waitFor(tester, find.byType(TextField));
        await tester.enterText(
          find.byType(TextField).at(0),
          'parent@firasah.test',
        );
        await tester.enterText(find.byType(TextField).at(1), 'Demo@123456');
        await tester.ensureVisible(find.text('Sign in'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Sign in'));
        await waitFor(tester, find.text('Check your details and try again'));
        expect(find.text('Hello Demo Child'), findsNothing);
        await tester.enterText(
          find.byType(TextField).at(0),
          'child@firasah.test',
        );
        await tester.enterText(find.byType(TextField).at(1), 'Demo@123456');
        await tester.ensureVisible(find.text('Sign in'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Sign in'));
        await waitFor(tester, find.text('Hello Demo Child'));
        expect(store.value, 'child');
        expect(find.text('Amina'), findsNothing);
        await tester.tap(find.text('Settings'));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('Sign out'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Sign out'));
        await waitFor(tester, find.text('أنا ولي أمر'));
        expect(exits, ['parent', 'child']);
        expect(store.value, isNull);
        await tester.pumpWidget(const SizedBox());
        await api.accounts.db.close();
        await api.profiles.close();
        await api.usage.database.close();
        HttpOverrides.global = null;
      });
    },
  );
}
