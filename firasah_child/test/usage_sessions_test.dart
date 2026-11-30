import 'package:flutter_test/flutter_test.dart';
import 'package:firasah_child/services/usage_sessions.dart';

void main() {
  test(
    'only paired foreground events form sessions; midnight is counted at night',
    () {
      final events = [
        UsageEvent('orphan', DateTime(2026, 1, 1, 20), false),
        UsageEvent('app', DateTime(2026, 1, 1, 21, 30), true),
        UsageEvent('app', DateTime(2026, 1, 2, 6, 30), false),
        UsageEvent('unfinished', DateTime(2026, 1, 2, 7), true),
      ];
      final sessions = pairUsageEvents(events);
      expect(sessions, hasLength(1));
      expect(sessions.single.nighttime.inMinutes, 480);
    },
  );
  test(
    'duplicate starts do not double count and reverse timestamps are ignored',
    () {
      final events = [
        UsageEvent('app', DateTime(2026, 1, 1, 23), true),
        UsageEvent('app', DateTime(2026, 1, 1, 23, 10), true),
        UsageEvent('app', DateTime(2026, 1, 1, 23, 20), false),
      ];
      final sessions = pairUsageEvents(events);
      expect(sessions, hasLength(1));
      expect(sessions.single.nighttime.inMinutes, 20);
    },
  );
}
