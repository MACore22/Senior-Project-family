// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:firasah_parent/cloud/connected_summary.dart';

void main() {
  testWidgets('shows only returned values and unavailable days', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ConnectedSummary(
            arabic: false,
            now: DateTime(2026, 1, 2),
            records: const [
              {'day': '2026-01-01', 'minutes': 42, 'synthetic': true},
            ],
          ),
        ),
      ),
    );
    expect(find.textContaining('Yesterday: 42 min'), findsOneWidget);
    expect(find.textContaining('Today: Data unavailable'), findsOneWidget);
    expect(
      find.textContaining('Application breakdown unavailable'),
      findsOneWidget,
    );
  });

  testWidgets('Arabic summary renders with RTL direction', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(
            body: ConnectedSummary(
              arabic: true,
              now: DateTime(2026, 1, 2),
              records: const [],
            ),
          ),
        ),
      ),
    );
    expect(find.textContaining('البيانات غير متاحة'), findsWidgets);
    expect(
      Directionality.of(tester.element(find.textContaining('اليوم').first)),
      TextDirection.rtl,
    );
  });
}
