import 'usage_repository.dart';

/// A calendar-day report of local fictional activity only.
class LocalReport {
  const LocalReport({
    required this.end,
    required this.days,
    required this.dailyMinutes,
    required this.categoryMinutes,
    required this.previousMinutes,
    required this.dailyComplete,
    required this.previousComplete,
  });
  final DateTime end;
  final int days;
  final List<int> dailyMinutes;
  final Map<String, int> categoryMinutes;
  final int previousMinutes;
  final List<bool> dailyComplete;
  final bool previousComplete;
  int get totalMinutes => dailyMinutes.fold(0, (a, b) => a + b);
  double? get changePercent =>
      previousMinutes == 0 || !previousComplete || dailyComplete.any((v) => !v)
      ? null
      : (totalMinutes - previousMinutes) / previousMinutes * 100;
  DateTime get start => end.subtract(Duration(days: days - 1));
  factory LocalReport.fromRecords(
    Iterable<UsageRecord> records, {
    required DateTime end,
    required int days,
    Set<String>? expectedOwners,
  }) {
    if (![1, 7, 30].contains(days)) {
      throw ArgumentError('Unsupported report period');
    }
    final date = DateTime.utc(end.year, end.month, end.day);
    final daily = List<int>.filled(days, 0);
    final categories = <String, int>{};
    final recordList = records
        .where((record) => record.source == UsageSource.demo)
        .toList();
    final owners =
        expectedOwners ?? recordList.map((record) => record.ownerId).toSet();
    final coverage = List.generate(days, (_) => <String>{});
    final oldCoverage = List.generate(days, (_) => <String>{});
    var previous = 0;
    for (final record in recordList) {
      final day = DateTime.utc(
        record.day.year,
        record.day.month,
        record.day.day,
      );
      final age = date.difference(day).inDays;
      if (age >= 0 && age < days) {
        daily[days - 1 - age] += record.minutes;
        coverage[days - 1 - age].add(record.ownerId);
        categories.update(
          record.appId,
          (v) => v + record.minutes,
          ifAbsent: () => record.minutes,
        );
      } else if (age >= days && age < days * 2) {
        previous += record.minutes;
        oldCoverage[days * 2 - 1 - age].add(record.ownerId);
      }
    }
    return LocalReport(
      end: date,
      days: days,
      dailyMinutes: List.unmodifiable(daily),
      categoryMinutes: Map.unmodifiable(categories),
      previousMinutes: previous,
      dailyComplete: List.unmodifiable(
        coverage.map((day) => owners.isNotEmpty && day.containsAll(owners)),
      ),
      previousComplete:
          owners.isNotEmpty &&
          oldCoverage.every((day) => day.containsAll(owners)),
    );
  }
}
