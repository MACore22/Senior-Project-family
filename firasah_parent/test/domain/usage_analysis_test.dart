import 'package:flutter_test/flutter_test.dart';
import 'package:firasah_parent/domain/usage_analysis.dart';

void main() {
  test('compares daily averages and handles an empty baseline', () {
    expect(UsageAnalysis.averageMinutes([60, 120]), 90);
    expect(UsageAnalysis.averageMinutes([]), 0);
    expect(UsageAnalysis.percentChange([90, 90], [60, 60]), 50);
    expect(UsageAnalysis.percentChange([90], []), isNull);
    expect(UsageAnalysis.percentChange([90], [0]), isNull);
  });
  test('aggregates app durations without treating them as diagnoses', () {
    expect(
      UsageAnalysis.appTotals([
        const AppUsage('browser', 30),
        const AppUsage('browser', 20),
        const AppUsage('game', 10),
      ]),
      {'browser': 50, 'game': 10},
    );
  });
  test('rejects negative durations', () {
    expect(() => UsageAnalysis.averageMinutes([-1]), throwsArgumentError);
    expect(
      () => UsageAnalysis.appTotals([const AppUsage('app', -1)]),
      throwsArgumentError,
    );
  });
}
