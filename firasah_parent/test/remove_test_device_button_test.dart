// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:firasah_parent/cloud/remove_test_device_button.dart';

void main() {
  testWidgets('removal requires confirmation', (tester) async {
    var calls = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: RemoveTestDeviceButton(
            arabic: false,
            onRemove: () async {
              calls++;
            },
          ),
        ),
      ),
    );
    await tester.tap(find.text('Remove test device'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(calls, 0);
    await tester.tap(find.text('Remove test device'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Remove'));
    await tester.pumpAndSettle();
    expect(calls, 1);
  });
}
