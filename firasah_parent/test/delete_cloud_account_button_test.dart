// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:firasah_parent/cloud/delete_cloud_account_button.dart';

void main() {
  testWidgets('cloud account deletion requires password and confirmation', (
    tester,
  ) async {
    String? sent;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: DeleteCloudAccountButton(
            arabic: false,
            onDelete: (password) async {
              sent = password;
            },
          ),
        ),
      ),
    );
    await tester.tap(find.text('Delete test cloud account'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(sent, isNull);
    await tester.tap(find.text('Delete test cloud account'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'fictional-test-password');
    await tester.tap(find.text('Delete account'));
    await tester.pumpAndSettle();
    expect(sent, 'fictional-test-password');
  });
}
