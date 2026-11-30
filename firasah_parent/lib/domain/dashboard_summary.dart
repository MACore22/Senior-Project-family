import 'usage_repository.dart';

/// Descriptive totals for seven calendar days and the preceding seven days.
/// A missing baseline produces no percentage; these figures are not diagnoses.
class DashboardSummary {
  const DashboardSummary({
    required this.dailyMinutes,
    required this.appMinutes,
    required this.changePercent,
    required this.lastThirtyDaysMinutes,
    required this.previousWeekMinutes,
    required this.dailyComplete,
    required this.previousWeekComplete,
  });
  final List<int> dailyMinutes;
  final Map<String, int> appMinutes;
  final double? changePercent;
  final int lastThirtyDaysMinutes;
  final int previousWeekMinutes;
  final List<bool> dailyComplete;
  final bool previousWeekComplete;
  bool get comparisonComplete =>
      previousWeekComplete && dailyComplete.every((value) => value);
  int get todayMinutes => dailyMinutes.last;
  double get weeklyAverageMinutes =>
      dailyMinutes.fold<int>(0, (a, b) => a + b) / 7;

  factory DashboardSummary.fromRecords(
    Iterable<UsageRecord> records,
    DateTime now, {
    Set<String>? expectedOwners,
  }) {
    final day = DateTime.utc(now.year, now.month, now.day);
    final daily = List<int>.filled(7, 0);
    final apps = <String, int>{};
    final items = records
        .where((record) => record.source == UsageSource.demo)
        .toList();
    final owners =
        expectedOwners ?? items.map((record) => record.ownerId).toSet();
    final currentCoverage = List.generate(7, (_) => <String>{});
    final previousCoverage = List.generate(7, (_) => <String>{});
    var previous = 0;
    var lastThirty = 0;
    for (final record in items) {
      final date = DateTime.utc(
        record.day.year,
        record.day.month,
        record.day.day,
      );
      final age = day.difference(date).inDays;
      if (age >= 0 && age < 30) lastThirty += record.minutes;
      if (age >= 0 && age < 7) {
        daily[6 - age] += record.minutes;
        currentCoverage[6 - age].add(record.ownerId);
        apps.update(
          record.appId,
          (n) => n + record.minutes,
          ifAbsent: () => record.minutes,
        );
      } else if (age >= 7 && age < 14) {
        previous += record.minutes;
        previousCoverage[13 - age].add(record.ownerId);
      }
    }
    final total = daily.fold<int>(0, (a, b) => a + b);
    final dailyComplete = currentCoverage
        .map((coverage) => owners.isNotEmpty && coverage.containsAll(owners))
        .toList();
    final previousComplete =
        owners.isNotEmpty &&
        previousCoverage.every((coverage) => coverage.containsAll(owners));
    return DashboardSummary(
      dailyMinutes: List.unmodifiable(daily),
      appMinutes: Map.unmodifiable(apps),
      changePercent:
          previous == 0 ||
              !previousComplete ||
              dailyComplete.any((complete) => !complete)
          ? null
          : (total - previous) / previous * 100,
      lastThirtyDaysMinutes: lastThirty,
      previousWeekMinutes: previous,
      dailyComplete: List.unmodifiable(dailyComplete),
      previousWeekComplete: previousComplete,
    );
  }
}
