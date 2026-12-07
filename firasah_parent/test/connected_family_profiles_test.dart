// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:firasah_parent/cloud/connected_family_profiles.dart';

void main() {
  testWidgets('parent sees unpaired fictional profiles and priority', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ConnectedFamilyProfiles(
            arabic: false,
            request: (path, method, body) async => [
              {
                'id': 'p1',
                'name': 'Amina',
                'age': 10,
                'importance': 80,
                'synthetic': true,
                'device_status': 'not_connected',
              },
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('Amina'), findsOneWidget);
    expect(find.textContaining('80%'), findsOneWidget);
    expect(find.textContaining('Not connected'), findsOneWidget);
    await tester.tap(find.text('Add fictional child profile'));
    await tester.pumpAndSettle();
    expect(find.byType(Slider), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, 'Fictional');
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('parent can inspect linked fictional devices', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ConnectedFamilyProfiles(
            arabic: false,
            request: (path, method, body) async => path.endsWith('/devices')
                ? [
                    {'id': 'd1', 'name': 'Test phone', 'synthetic': true},
                  ]
                : [
                    {
                      'id': 'p1',
                      'name': 'Amina',
                      'age': 10,
                      'importance': 80,
                      'synthetic': true,
                      'device_status': 'linked',
                    },
                  ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('Linked'), findsOneWidget);
    await tester.tap(find.byType(PopupMenuButton<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Devices'));
    await tester.pumpAndSettle();
    expect(find.text('Test phone'), findsOneWidget);
  });
}
