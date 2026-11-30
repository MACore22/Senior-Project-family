import 'usage_repository.dart';

/// Repeatable fictional activity for an explicitly created local demo profile.
/// Callers choose when to seed; this function never writes or resets data.
List<UsageRecord> demoUsageFor(String ownerId, DateTime today) {
  final lastDay = DateTime(today.year, today.month, today.day);
  const apps = ['Education', 'Games', 'Video'];
  return [
    for (var offset = 29; offset >= 0; offset--)
      for (var i = 0; i < apps.length; i++)
        UsageRecord(
          ownerId: ownerId,
          day: lastDay.subtract(Duration(days: offset)),
          appId: apps[i],
          minutes: 20 + ((offset * 13 + i * 17) % 65),
          source: UsageSource.demo,
        ),
  ];
}
