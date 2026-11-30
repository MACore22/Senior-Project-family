/// The origin is mandatory so synthetic activity cannot be mistaken for monitoring.
enum UsageSource { demo, androidUsageStats }

class UsageRecord {
  const UsageRecord({
    required this.ownerId,
    required this.day,
    required this.appId,
    required this.minutes,
    required this.source,
  });
  final String ownerId;
  final DateTime day;
  final String appId;
  final int minutes;
  final UsageSource source;
}

abstract interface class UsageRepository {
  /// Returns only records belonging to the requested local owner and source.
  Future<List<UsageRecord>> forOwner(
    String ownerId,
    UsageSource source,
    DateTime start,
    DateTime end,
  );

  /// Implementations should upsert by owner, day, app and source.
  Future<void> upsert(UsageRecord record);

  /// Deletes only one local owner's records from the requested source.
  Future<void> deleteForOwner(String ownerId, UsageSource source);
}
