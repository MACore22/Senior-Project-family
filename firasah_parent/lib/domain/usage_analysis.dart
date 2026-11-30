/// A locally recorded application duration, in whole minutes.
class AppUsage {
  const AppUsage(this.appId, this.minutes);
  final String appId;
  final int minutes;
}

/// Descriptive arithmetic only; these values are not evidence of harm.
abstract final class UsageAnalysis {
  static double averageMinutes(List<int> dailyMinutes) {
    if (dailyMinutes.any((minutes) => minutes < 0)) {
      throw ArgumentError('Durations cannot be negative');
    }
    if (dailyMinutes.isEmpty) return 0;
    return dailyMinutes.reduce((a, b) => a + b) / dailyMinutes.length;
  }

  /// Returns null when a meaningful baseline is unavailable.
  static double? percentChange(List<int> current, List<int> baseline) {
    final currentAverage = averageMinutes(current);
    final baselineAverage = averageMinutes(baseline);
    if (current.isEmpty || baseline.isEmpty || baselineAverage == 0) {
      return null;
    }
    return (currentAverage - baselineAverage) / baselineAverage * 100;
  }

  static Map<String, int> appTotals(Iterable<AppUsage> entries) {
    final totals = <String, int>{};
    for (final entry in entries) {
      if (entry.minutes < 0) {
        throw ArgumentError('Durations cannot be negative');
      }
      totals.update(
        entry.appId,
        (value) => value + entry.minutes,
        ifAbsent: () => entry.minutes,
      );
    }
    return totals;
  }
}
