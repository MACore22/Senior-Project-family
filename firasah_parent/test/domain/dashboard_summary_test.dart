import 'package:flutter_test/flutter_test.dart';
import 'package:firasah_parent/domain/dashboard_summary.dart';
import 'package:firasah_parent/domain/usage_repository.dart';

void main() {
  test('calculates seven calendar days and a previous-week comparison', () {
    final now = DateTime(2026, 11, 28);
    UsageRecord record(int daysAgo, String app, int minutes) => UsageRecord(
      ownerId: 'p:1',
      day: DateTime(2026, 11, 28 - daysAgo),
      appId: app,
      minutes: minutes,
      source: UsageSource.demo,
    );
    final summary = DashboardSummary.fromRecords([
      for (var age = 0; age < 14; age++) record(age, 'Games', 0),
      record(0, 'Games', 60),
      record(0, 'Video', 20),
      record(6, 'Games', 60),
      record(7, 'Games', 70),
      record(14, 'Video', 999),
    ], now);
    expect(summary.todayMinutes, 80);
    expect(summary.lastThirtyDaysMinutes, 1209);
    expect(summary.dailyMinutes, [60, 0, 0, 0, 0, 0, 80]);
    expect(summary.weeklyAverageMinutes, 20);
    expect(summary.changePercent, 100);
    expect(summary.appMinutes, {'Games': 120, 'Video': 20});
  });
  test('does not compare incomplete profile coverage as if it were zero', () {
    final records = [
      for (var age = 0; age < 14; age++)
        UsageRecord(
          ownerId: 'p:1',
          day: DateTime(2026, 11, 28 - age),
          appId: 'Games',
          minutes: 20,
          source: UsageSource.demo,
        ),
    ];
    final summary = DashboardSummary.fromRecords(
      records,
      DateTime(2026, 11, 28),
      expectedOwners: {'p:1', 'p:2'},
    );
    expect(summary.changePercent, isNull);
    expect(summary.comparisonComplete, isFalse);
  });
  test('does not invent a percentage without a baseline', () {
    final summary = DashboardSummary.fromRecords([], DateTime(2026, 11, 28));
    expect(summary.changePercent, isNull);
    expect(summary.weeklyAverageMinutes, 0);
  });
}
