// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:firasah_parent/cloud/synthetic_benchmark.dart';

void main() {
  testWidgets('benchmark shows fictional evaluation and safety limit', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SyntheticBenchmark(
            arabic: false,
            load: () async => {
              'synthetic': true,
              'precision': .8,
              'recall': .7,
              'f1': .75,
              'false_positive_rate': .1,
              'confusion_matrix': {'tp': 14, 'fp': 2, 'tn': 18, 'fn': 6},
            },
          ),
        ),
      ),
    );
    await tester.tap(find.text('Evaluate fictional scenarios'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Precision: 0.8'), findsOneWidget);
    expect(find.textContaining('not evidence of harm'), findsOneWidget);
  });
}
