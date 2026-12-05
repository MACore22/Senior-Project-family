// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:firasah_parent/cloud/synthetic_analysis_card.dart';

void main() {
  testWidgets('fictional analysis displays limitations and calculated change', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SyntheticAnalysisCard(
            arabic: false,
            load: () async => {
              'synthetic': true,
              'status': 'ready',
              'weekly_change_percent': 35.0,
              'indicator': 'medium',
            },
          ),
        ),
      ),
    );
    await tester.tap(find.text('Analyze fictional usage'));
    await tester.pumpAndSettle();
    expect(find.textContaining('35.0%'), findsOneWidget);
    expect(find.textContaining('not proof of harm'), findsOneWidget);
  });
  testWidgets('insufficient history is not presented as an assessment', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SyntheticAnalysisCard(
            arabic: false,
            load: () async => {
              'synthetic': true,
              'status': 'insufficient_data',
            },
          ),
        ),
      ),
    );
    await tester.tap(find.text('Analyze fictional usage'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Not enough continuous data'), findsOneWidget);
  });
}
