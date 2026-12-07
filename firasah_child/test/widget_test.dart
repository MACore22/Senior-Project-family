// ignore_for_file: deprecated_member_use
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:firasah_child/main.dart';
import 'package:firasah_parent/data/sqlite_account_repository.dart';
import 'package:firasah_parent/domain/account_repository.dart';

class BlockNetwork extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) =>
      throw StateError('Network forbidden');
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
  testWidgets('tablet rail follows the child dark theme', (tester) async {
    await tester.runAsync(() async {
      final dir = await Directory.systemTemp.createTemp('child-dark-rail-');
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        ChildApp(directory: dir.path, iterations: 1000, initialArabic: false),
      );
      await waitFor(tester, find.text('Sign in'));
      await tester.enterText(
        find.byType(TextField).at(0),
        'child@firasah.test',
      );
      await tester.enterText(find.byType(TextField).at(1), 'Demo@123456');
      await tester.tap(find.text('Sign in'));
      await waitFor(tester, find.text('Hello Demo Child'));
      await tester.tap(
        find.descendant(
          of: find.byType(NavigationRail),
          matching: find.text('Settings'),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Dark mode'));
      await tester.pumpAndSettle();
      final rail = tester.widget<NavigationRail>(find.byType(NavigationRail));
      final theme = Theme.of(tester.element(find.byType(NavigationRail)));
      expect(theme.brightness, Brightness.dark);
      expect(rail.backgroundColor, theme.colorScheme.surface);
      await tester.pumpWidget(const SizedBox());
    });
  });
  testWidgets(
    'child demo login, activity, settings and restored session offline',
    (tester) async {
      await tester.runAsync(() async {
        HttpOverrides.global = BlockNetwork();
        final dir = await Directory.systemTemp.createTemp('firasah-child-ui-');
        await tester.pumpWidget(
          ChildApp(directory: dir.path, iterations: 1000),
        );
        await waitFor(tester, find.text('English'));
        await tester.tap(find.text('English'));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byType(TextField).at(0),
          'child@firasah.test',
        );
        await tester.enterText(find.byType(TextField).at(1), 'Demo@123456');
        await tester.tap(find.text('Sign in'));
        await waitFor(tester, find.text('Hello Demo Child'));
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
          expect(find.text('Home'), findsOneWidget);
          expect(tester.takeException(), isNull);
        }
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        await tester.pump();
        await tester.tap(
          find.descendant(
            of: find.byType(NavigationRail),
            matching: find.text('My activity'),
          ),
        );
        await waitFor(tester, find.text('Last 7 days'));
        await tester.scrollUntilVisible(
          find.text('Monitoring is not active'),
          250,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.scrollUntilVisible(
          find.text('Demo activity'),
          250,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.tap(find.text('Demo activity'));
        await waitFor(tester, find.text('Weekly demo activity'));
        await tester.scrollUntilVisible(
          find.text('Weekly demo activity'),
          250,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('Sample categories'), findsOneWidget);
        await tester.tap(find.text('Wellbeing'));
        await waitFor(tester, find.text('Digital wellbeing'));
        expect(find.text('Talk to a trusted adult'), findsOneWidget);
        await tester.tap(find.text('My activity'));
        await waitFor(tester, find.text('Last 7 days'));
        await tester.scrollUntilVisible(
          find.text('Demo activity'),
          250,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.tap(find.text('Demo activity'));
        await waitFor(tester, find.text('Fictional activity · DEMO DATA'));
        await tester.tap(find.text('Assistant'));
        await waitFor(tester, find.text('New conversation'));
        await tester.tap(find.text('New conversation'));
        await waitFor(tester, find.text('Conversations'));
        await waitFor(tester, find.byType(TextField));
        await tester.enterText(find.byType(TextField), 'I am being bullied');
        await tester.tap(find.byTooltip('Send'));
        await waitFor(
          tester,
          find.textContaining('safe adult outside the home'),
        );
        await tester.tap(find.text('Conversations'));
        await waitFor(tester, find.textContaining('Conversation 1'));
        await tester.tap(find.text('Settings'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Monitoring and permission information'));
        await waitFor(tester, find.text('About usage access'));
        expect(find.textContaining('not active'), findsWidgets);
        await tester.pageBack();
        await tester.pumpAndSettle();
        await tester.tap(find.text('Privacy and local data'));
        await waitFor(tester, find.text('Your privacy'));
        expect(find.textContaining('not automatically shared'), findsWidgets);
        await tester.pageBack();
        await tester.pumpAndSettle();
        await tester.pumpWidget(const SizedBox());
        await tester.pumpWidget(
          ChildApp(directory: dir.path, iterations: 1000),
        );
        await waitFor(tester, find.textContaining('Demo Child'));
        await tester.tap(find.text('الإعدادات'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('تسجيل الخروج'));
        await waitFor(tester, find.text('English'));
        await tester.tap(find.text('English'));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byType(TextField).at(0),
          'child@firasah.test',
        );
        await tester.enterText(find.byType(TextField).at(1), 'Demo@123456');
        await tester.tap(find.text('Sign in'));
        await waitFor(tester, find.text('Hello Demo Child'));
        HttpOverrides.global = null;
      });
    },
  );
  testWidgets('assistant suggestion starts a local conversation', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final dir = await Directory.systemTemp.createTemp('child-assistant-ui-');
      await tester.pumpWidget(ChildApp(directory: dir.path, iterations: 1000));
      await waitFor(tester, find.text('English'));
      await tester.tap(find.text('English'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byType(TextField).at(0),
        'child@firasah.test',
      );
      await tester.enterText(find.byType(TextField).at(1), 'Demo@123456');
      await tester.tap(find.text('Sign in'));
      await waitFor(tester, find.text('Hello Demo Child'));
      await tester.tap(
        find.descendant(
          of: find.byType(NavigationRail),
          matching: find.text('Assistant'),
        ),
      );
      await waitFor(tester, find.text('Study help'));
      await tester.tap(find.text('Study help'));
      await waitFor(
        tester,
        find.textContaining('A fraction represents part of a whole'),
      );
      await tester.pumpWidget(const SizedBox());
    });
  });
  testWidgets('existing local child accounts remain accessible', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final dir = await Directory.systemTemp.createTemp('child-registration-');
      final repo = SqliteAccountRepository(
        await SqliteAccountRepository.open('${dir.path}/child_accounts.db'),
        iterations: 1000,
      );
      await repo.register(
        displayName: 'Mira',
        identifier: 'mira',
        password: 'password123',
        role: AccountRole.child,
        age: 11,
      );
      await repo.signOut();
      await repo.db.close();
      await tester.pumpWidget(ChildApp(directory: dir.path, iterations: 1000));
      await waitFor(tester, find.text('English'));
      await tester.tap(find.text('English'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).at(0), 'mira');
      await tester.enterText(find.byType(TextField).at(1), 'password123');
      await tester.ensureVisible(find.text('Sign in'));
      await tester.tap(find.text('Sign in'));
      await waitFor(tester, find.text('Hello Mira'));
      await tester.tap(
        find.descendant(
          of: find.byType(NavigationRail),
          matching: find.text('My activity'),
        ),
      );
      await waitFor(tester, find.text('Last 7 days'));
      await tester.scrollUntilVisible(
        find.text('Demo activity'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Demo activity'));
      await waitFor(tester, find.text('No demo activity for this account.'));
      expect(find.text('No demo activity for this account.'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    });
  });
  testWidgets('child can cancel or delete only local demo activity', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final dir = await Directory.systemTemp.createTemp('child-privacy-ui-');
      await tester.pumpWidget(ChildApp(directory: dir.path, iterations: 1000));
      await waitFor(tester, find.text('English'));
      await tester.tap(find.text('English'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byType(TextField).at(0),
        'child@firasah.test',
      );
      await tester.enterText(find.byType(TextField).at(1), 'Demo@123456');
      await tester.tap(find.text('Sign in'));
      await waitFor(tester, find.text('Hello Demo Child'));
      await tester.tap(find.text('Settings'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Privacy and local data'));
      await waitFor(tester, find.text('Your privacy'));
      await tester.tap(find.text('Delete demo activity'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.text('Demo activity deleted.'), findsNothing);
      await tester.tap(find.text('Delete demo activity'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      await waitFor(tester, find.text('Demo activity deleted.'));
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Home'));
      await waitFor(tester, find.text('Hello Demo Child'));
      await tester.tap(
        find.descendant(
          of: find.byType(NavigationRail),
          matching: find.text('My activity'),
        ),
      );
      await waitFor(tester, find.text('Last 7 days'));
      await tester.scrollUntilVisible(
        find.text('Demo activity'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Demo activity'));
      await waitFor(tester, find.text('No demo activity for this account.'));
      await tester.pumpWidget(const SizedBox());
    });
  });
}
