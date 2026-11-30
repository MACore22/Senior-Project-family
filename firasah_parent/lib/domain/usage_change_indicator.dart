/// A change in usage totals, not a judgment about a child or evidence of harm.
enum UsageChangeLevel { low, medium, high }

class UsageChangeIndicator {
  const UsageChangeIndicator({required this.level, required this.percent});
  final UsageChangeLevel level;
  final double percent;
}

/// Configurable deterministic thresholds applied to two seven-day totals.
class UsageChangePolicy {
  const UsageChangePolicy({
    this.mediumPercent = 25,
    this.highPercent = 50,
    this.minimumBaselineMinutes = 60,
  });
  final double mediumPercent;
  final double highPercent;
  final int minimumBaselineMinutes;

  UsageChangeIndicator? evaluate({
    required int currentMinutes,
    required int previousMinutes,
  }) {
    if (currentMinutes < 0 ||
        previousMinutes < 0 ||
        minimumBaselineMinutes <= 0 ||
        !mediumPercent.isFinite ||
        !highPercent.isFinite ||
        mediumPercent <= 0 ||
        highPercent <= mediumPercent) {
      throw ArgumentError('Invalid durations or usage-change thresholds');
    }
    if (previousMinutes < minimumBaselineMinutes) return null;
    final percent = (currentMinutes - previousMinutes) / previousMinutes * 100;
    final level = percent >= highPercent
        ? UsageChangeLevel.high
        : percent >= mediumPercent
        ? UsageChangeLevel.medium
        : UsageChangeLevel.low;
    return UsageChangeIndicator(level: level, percent: percent);
  }
}
