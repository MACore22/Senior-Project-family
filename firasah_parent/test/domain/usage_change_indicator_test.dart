import 'package:flutter_test/flutter_test.dart';
import 'package:firasah_parent/domain/usage_change_indicator.dart';

void main() {
  const policy = UsageChangePolicy(
    mediumPercent: 25,
    highPercent: 50,
    minimumBaselineMinutes: 60,
  );
  test('classifies changes only when the baseline is adequate', () {
    expect(policy.evaluate(currentMinutes: 100, previousMinutes: 0), isNull);
    expect(policy.evaluate(currentMinutes: 100, previousMinutes: 59), isNull);
    expect(
      policy.evaluate(currentMinutes: 124, previousMinutes: 100)?.level,
      UsageChangeLevel.low,
    );
    expect(
      policy.evaluate(currentMinutes: 125, previousMinutes: 100)?.level,
      UsageChangeLevel.medium,
    );
    expect(
      policy.evaluate(currentMinutes: 150, previousMinutes: 100)?.level,
      UsageChangeLevel.high,
    );
  });
  test('rejects invalid thresholds and negative durations', () {
    expect(
      () => const UsageChangePolicy(
        mediumPercent: 50,
        highPercent: 25,
      ).evaluate(currentMinutes: 1, previousMinutes: 1),
      throwsArgumentError,
    );
    expect(
      () => policy.evaluate(currentMinutes: -1, previousMinutes: 60),
      throwsArgumentError,
    );
  });
}
