// ignore_for_file: deprecated_member_use
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:firasah_parent/main.dart';
import 'package:firasah_parent/data/local_api.dart';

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
  testWidgets('phone home keeps navigation compact and opens children', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final dir = await Directory.systemTemp.createTemp('hisn-phone-ui-');
      final api = await LocalApi.open(directory: dir.path, iterations: 1000);
      await api.accounts.signIn(
        identifier: 'parent@firasah.test',
        password: 'Demo@123456',
      );
      tester.view.physicalSize = const Size(1080, 1920);
      tester.view.devicePixelRatio = 2.625;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(Firasah(localApi: api));
      await waitFor(tester, find.text('أطفالي'));
      final nav = find.text('الأطفال');
      expect(nav, findsOneWidget);
      expect(tester.getTopLeft(nav).dy, greaterThan(500));
      for (final logicalSize in const [
        Size(360, 640),
        Size(390, 844),
        Size(412, 915),
      ]) {
        tester.view.physicalSize = Size(
          logicalSize.width * 2.625,
          logicalSize.height * 2.625,
        );
        await tester.pump();
        expect(find.text('الأطفال'), findsOneWidget);
        expect(tester.takeException(), isNull);
      }
      await tester.tap(nav);
      await tester.pumpAndSettle();
      expect(find.text('Amina'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      await api.accounts.db.close();
      await api.profiles.close();
      await api.usage.database.close();
      await dir.delete(recursive: true);
    });
  });
  testWidgets(
    'offline parent login, local profiles, activity and restored session',
    (tester) async {
      await tester.runAsync(() async {
        HttpOverrides.global = BlockNetwork();
        final dir = await Directory.systemTemp.createTemp('firasah-parent-ui-');
        final api = await LocalApi.open(directory: dir.path, iterations: 1000);
        await tester.pumpWidget(Firasah(localApi: api));
        await waitFor(tester, find.text('English'));
        await tester.tap(find.text('English'));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byType(TextField).at(0),
          'parent@firasah.test',
        );
        await tester.enterText(find.byType(TextField).at(1), 'Demo@123456');
        await tester.tap(find.text('Sign in'));
        await waitFor(tester, find.text('Amina'));
        expect(find.text('Demo mode'), findsOneWidget);
        await tester.tap(find.text('Activity'));
        await waitFor(tester, find.text('Activity analytics'));
        await tester.scrollUntilVisible(
          find.text('Recent activity'),
          250,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('Recent activity'), findsOneWidget);
        await tester.scrollUntilVisible(
          find.text('Recent usage indicators'),
          250,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('Recent usage indicators'), findsOneWidget);
        await tester.scrollUntilVisible(
          find.text('Open reports'),
          250,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.tap(find.text('Open reports'));
        await waitFor(tester, find.text('Local report'));
        await tester.tap(find.text('Guidance'));
        await waitFor(tester, find.text('Family guidance'));
        await tester.tap(find.text('Activity'));
        await tester.pumpAndSettle();
        await tester.scrollUntilVisible(
          find.text('Indicator history'),
          250,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.ensureVisible(find.text('Indicator history'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Indicator history'));
        await waitFor(tester, find.text('Usage indicator history'));
        await tester.pageBack();
        await tester.pumpAndSettle();
        await tester.drag(find.byType(ListView).first, const Offset(0, 1200));
        await waitFor(tester, find.text('Weekly average'));
        expect(find.text('Last 7 days'), findsOneWidget);
        await tester.drag(find.byType(ListView).first, const Offset(0, 600));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Activity'));
        await waitFor(tester, find.text('Activity analytics'));
        expect(find.text('Weekly average'), findsOneWidget);
        await tester.drag(find.byType(ListView).first, const Offset(0, -500));
        await waitFor(tester, find.text('Usage change indicator'));
        expect(find.text('View usage indicator'), findsOneWidget);
        await tester.ensureVisible(find.text('View usage indicator'));
        await tester.tap(find.text('View usage indicator'));
        await waitFor(tester, find.text('Usage indicators'));
        expect(find.textContaining('not evidence of harm'), findsWidgets);
        await tester.pageBack();
        await tester.pumpAndSettle();
        await tester.tap(find.text('Reports'));
        await waitFor(tester, find.text('Local report'));
        await tester.tap(find.text('Choose report profile'));
        await tester.pump(const Duration(milliseconds: 400));
        await waitFor(tester, find.text('All profiles'));
        await waitFor(tester, find.text('Export CSV'));
        await tester.tap(find.text('All profiles'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Amina').last);
        await waitFor(tester, find.text('Export CSV'));
        expect(find.text('Amina'), findsWidgets);
        expect(find.text('Last 30 days'), findsOneWidget);
        await waitFor(tester, find.text('Export CSV'));
        expect(find.text('Export PDF'), findsOneWidget);
        await tester.tap(find.text('Last 30 days'));
        await waitFor(tester, find.text('Details and data source'));
        await tester.ensureVisible(find.text('Details and data source'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Details and data source'));
        await waitFor(tester, find.text('Stored minutes'));
        await tester.tap(find.text('Guidance'));
        await waitFor(tester, find.text('Family guidance'));
        expect(find.text('Offline guidance'), findsOneWidget);
        await tester.tap(find.text('Settings'));
        await tester.pumpAndSettle();
        expect(find.text('Usage change thresholds'), findsOneWidget);
        await tester.tap(find.text('Usage change thresholds'));
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextField).at(0), '30');
        await tester.enterText(find.byType(TextField).at(1), '70');
        await tester.enterText(find.byType(TextField).at(2), '90');
        await tester.tap(find.text('Save'));
        for (
          var i = 0;
          i < 200 && find.byType(AlertDialog).evaluate().isNotEmpty;
          i++
        ) {
          await Future<void>.delayed(const Duration(milliseconds: 20));
          await tester.pump(const Duration(milliseconds: 50));
        }
        expect(find.byType(AlertDialog), findsNothing);
        await tester.pumpAndSettle();
        expect(
          (await api.usagePolicy((await api.accounts.restoreSession())!.id))
              .mediumPercent,
          30,
        );
        await tester.tap(find.text('Home'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Amina'));
        await waitFor(tester, find.text('Usage this week'));
        await tester.scrollUntilVisible(
          find.text('Activity history'),
          250,
          scrollable: find
              .descendant(
                of: find.byType(ChildPage),
                matching: find.byType(Scrollable),
              )
              .first,
        );
        await tester.tap(find.text('Activity history'));
        await tester.pump(const Duration(milliseconds: 400));
        await tester.drag(find.byType(ListView).last, const Offset(0, -500));
        await waitFor(tester, find.text('DEMO'));
        await tester.pageBack();
        await tester.pumpAndSettle();
        await waitFor(tester, find.text('Amina'));
        await tester.drag(find.byType(ListView).first, const Offset(0, -500));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('Add child'));
        await tester.tap(find.text('Add child'));
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextField).at(0), 'Lina');
        await tester.enterText(find.byType(TextField).at(1), '10');
        await tester.tap(find.text('Save'));
        await waitFor(tester, find.text('Lina'));
        await tester.pumpWidget(const SizedBox());
        await api.accounts.db.close();
        await api.profiles.close();
        await api.usage.database.close();
        final reopened = await LocalApi.open(
          directory: dir.path,
          iterations: 1000,
        );
        await tester.pumpWidget(Firasah(localApi: reopened));
        await waitFor(tester, find.text('Lina'));
        await tester.tap(find.byTooltip('Sign out'));
        await waitFor(tester, find.text('English'));
        await tester.tap(find.text('English'));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byType(TextField).at(0),
          'parent@firasah.test',
        );
        await tester.enterText(find.byType(TextField).at(1), 'Demo@123456');
        await tester.tap(find.text('Sign in'));
        await waitFor(tester, find.text('Amina'));
        await tester.drag(find.byType(ListView).first, const Offset(0, -400));
        await waitFor(tester, find.text('Lina'));
        await tester.pumpWidget(const SizedBox());
        await reopened.accounts.db.close();
        await reopened.profiles.close();
        await reopened.usage.database.close();
        await dir.delete(recursive: true);
        HttpOverrides.global = null;
      });
    },
  );
  testWidgets('registers a local parent through the UI', (tester) async {
    await tester.runAsync(() async {
      final dir = await Directory.systemTemp.createTemp('parent-registration-');
      final api = await LocalApi.open(directory: dir.path, iterations: 1000);
      await tester.pumpWidget(Firasah(localApi: api));
      await waitFor(tester, find.text('English'));
      await tester.tap(find.text('English'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Create account'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).at(0), 'New Parent');
      await tester.enterText(find.byType(TextField).at(1), 'new@example.test');
      await tester.enterText(find.byType(TextField).at(2), 'password123');
      await tester.enterText(find.byType(TextField).at(3), 'password123');
      await tester.ensureVisible(
        find.widgetWithText(FilledButton, 'Create account'),
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Create account'));
      await waitFor(tester, find.text('Welcome to your family space'));
      expect((await api.accounts.restoreSession())?.displayName, 'New Parent');
      await tester.pumpWidget(const SizedBox());
      await api.accounts.db.close();
      await api.profiles.close();
      await api.usage.database.close();
      await dir.delete(recursive: true);
    });
  });
  testWidgets('usage history filters and read state persist in the UI', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final dir = await Directory.systemTemp.createTemp('parent-alert-ui-');
      final api = await LocalApi.open(directory: dir.path, iterations: 1000);
      await tester.pumpWidget(Firasah(localApi: api));
      await waitFor(tester, find.text('English'));
      await tester.tap(find.text('English'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byType(TextField).at(0),
        'parent@firasah.test',
      );
      await tester.enterText(find.byType(TextField).at(1), 'Demo@123456');
      await tester.tap(find.text('Sign in'));
      await waitFor(tester, find.text('Amina'));
      expect(find.byTooltip('Usage alerts'), findsOneWidget);
      await tester.tap(find.byTooltip('Usage alerts'));
      await waitFor(tester, find.text('Usage indicator history'));
      await waitFor(tester, find.textContaining('Unread'));
      await tester.tap(find.textContaining('Unread').first);
      await waitFor(tester, find.text('Indicator details'));
      expect(find.textContaining('not evidence of harm'), findsWidgets);
      await tester.tap(find.text('Close'));
      await waitFor(tester, find.textContaining('Read'));
      await tester.tap(find.text('All children'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Amina').last);
      await waitFor(tester, find.textContaining('Amina ·'));
      expect(find.textContaining('Omar ·'), findsNothing);
      await tester.tap(find.text('All levels'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('High').last);
      for (var i = 0; i < 200; i++) {
        await tester.pump(const Duration(milliseconds: 50));
        if (find.byType(CircularProgressIndicator).evaluate().isEmpty) break;
        await Future<void>.delayed(const Duration(milliseconds: 20));
      }
      expect(find.textContaining(' · Medium'), findsNothing);
      expect(find.textContaining(' · Low'), findsNothing);
      final owner = (await api.accounts.restoreSession())!.id;
      expect(
        (await api.usageAlerts(owner)).where((a) => a['read'] == 1),
        hasLength(1),
      );
      await tester.pumpWidget(const SizedBox());
      await api.accounts.db.close();
      await api.profiles.close();
      await api.usage.database.close();
      final reopened = await LocalApi.open(
        directory: dir.path,
        iterations: 1000,
      );
      expect(
        (await reopened.usageAlerts(owner)).where((a) => a['read'] == 1),
        hasLength(1),
      );
      await reopened.accounts.db.close();
      await reopened.profiles.close();
      await reopened.usage.database.close();
      await dir.delete(recursive: true);
    });
  });
}
