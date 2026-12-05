// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:firasah_parent/cloud/guardian_panel.dart';

void main() {
  testWidgets(
    'guardian panel requests and withdraws verification without claiming approval',
    (tester) async {
      final calls = <String>[];
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: GuardianPanel(
              arabic: false,
              isParent: true,
              consentRequest: (method) async => {
                'status': method == 'DELETE' ? 'withdrawn' : 'not_approved',
              },
              request: (method) async {
                calls.add(method);
                return {'status': method == 'DELETE' ? 'revoked' : 'pending'};
              },
            ),
          ),
        ),
      );
      expect(
        find.textContaining('Real monitoring is unavailable'),
        findsOneWidget,
      );
      await tester.tap(find.text('Request verification'));
      await tester.pumpAndSettle();
      expect(find.text('Status: pending'), findsOneWidget);
      await tester.tap(find.text('Withdraw request'));
      await tester.pumpAndSettle();
      expect(find.text('Status: revoked'), findsOneWidget);
      expect(calls, ['POST', 'DELETE']);
      await tester.tap(find.text('Check consent'));
      await tester.pumpAndSettle();
      expect(find.text('Consent: not_approved'), findsOneWidget);
      await tester.tap(find.text('Withdraw consent'));
      await tester.pumpAndSettle();
      expect(find.text('Consent: withdrawn'), findsOneWidget);
    },
  );
}
