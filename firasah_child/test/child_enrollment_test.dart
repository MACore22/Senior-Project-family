import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:firasah_child/main.dart';

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;
  testWidgets(
    'new child uses family setup while legacy sign in remains available',
    (tester) async {
      await tester.runAsync(() async {
        final dir = await Directory.systemTemp.createTemp('hisn-enrollment-');
        await tester.pumpWidget(
          ChildApp(directory: dir.path, iterations: 1000),
        );
        for (
          var i = 0;
          i < 1500 && find.text('English').evaluate().isEmpty;
          i++
        ) {
          await tester.pump(const Duration(milliseconds: 50));
          await Future<void>.delayed(const Duration(milliseconds: 20));
        }
        await tester.tap(find.text('English'));
        await tester.pumpAndSettle();
        expect(find.text('Create account'), findsNothing);
        expect(find.text('Sign in'), findsOneWidget);
        expect(find.text('Parent-authorized fictional setup'), findsOneWidget);
      });
    },
  );
}
