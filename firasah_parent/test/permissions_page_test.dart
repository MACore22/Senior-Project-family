// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:firasah_parent/presentation/permissions_page.dart';

void main() {
  testWidgets(
    'permission page shows denial without automatically requesting access',
    (tester) async {
      var requests = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: PermissionsPage(
            arabic: false,
            usageStatus: () async => false,
            notificationStatus: () async => false,
            manageUsage: () async {},
            requestNotifications: () async {
              requests++;
              return false;
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Usage access'), findsOneWidget);
      expect(find.text('Microphone'), findsOneWidget);
      expect(requests, 0);
      await tester.tap(find.text('Manage notifications'));
      await tester.pumpAndSettle();
      expect(requests, 1);
      expect(find.text('Not granted'), findsWidgets);
    },
  );
}
