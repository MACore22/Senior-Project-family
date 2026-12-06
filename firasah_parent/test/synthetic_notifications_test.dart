// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:firasah_parent/cloud/synthetic_notifications.dart';

void main() {
  testWidgets(
    'fictional notification history marks read and opens its report',
    (tester) async {
      var opened = '';
      final calls = <String>[];
      await tester.pumpWidget(
        MaterialApp(
          home: SyntheticNotifications(
            arabic: false,
            request: (path, method, body) async {
              calls.add('$method $path');
              if (path == '/api/v1/notifications') {
                return [
                  {
                    'id': 'n1',
                    'relationship_id': 'r1',
                    'read': false,
                    'synthetic': true,
                  },
                ];
              }
              return {'enabled': false};
            },
            openReport: (id) => opened = id,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('1 unread'), findsOneWidget);
      await tester.tap(find.text('View fictional report'));
      await tester.pumpAndSettle();
      expect(opened, 'r1');
      expect(calls, contains('POST /api/v1/notifications/n1/read'));
    },
  );
}
