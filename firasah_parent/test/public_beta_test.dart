// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:firasah_parent/cloud/cloud_client.dart';
import 'package:firasah_parent/cloud/cloud_page.dart';

void main() {
  const beta = bool.fromEnvironment('HISN_PUBLIC_BETA');
  testWidgets('public beta blocks cloud access with a clear offline notice', (
    tester,
  ) async {
    if (!beta) return;
    await tester.pumpWidget(
      const MaterialApp(home: CloudPage(role: 'child', arabic: false)),
    );
    expect(
      find.text('Cloud features are unavailable in this beta.'),
      findsOneWidget,
    );
    await expectLater(
      CloudClient('child')
          .login('https://example.com', 'test@example.com', 'test-password'),
      throwsA(isA<CloudFailure>()),
    );
  });
}
