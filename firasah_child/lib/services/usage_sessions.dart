class UsageEvent {
  const UsageEvent(this.package, this.time, this.resumed);
  final String package;
  final DateTime time;
  final bool resumed;
}

class UsageSession {
  const UsageSession(this.package, this.start, this.end);
  final String package;
  final DateTime start, end;
  Duration get nighttime {
    var day = DateTime(start.year, start.month, start.day - 1);
    final lastDay = DateTime(end.year, end.month, end.day);
    var total = Duration.zero;
    while (!day.isAfter(lastDay)) {
      final nightStart = DateTime(day.year, day.month, day.day, 22);
      final nightEnd = DateTime(day.year, day.month, day.day + 1, 6);
      final from = start.isAfter(nightStart) ? start : nightStart;
      final to = end.isBefore(nightEnd) ? end : nightEnd;
      if (to.isAfter(from)) total += to.difference(from);
      day = DateTime(day.year, day.month, day.day + 1);
    }
    return total;
  }
}

List<UsageSession> pairUsageEvents(List<UsageEvent> events) {
  final ordered = [...events]..sort((a, b) => a.time.compareTo(b.time));
  final open = <String, DateTime>{};
  final sessions = <UsageSession>[];
  for (final event in ordered) {
    if (event.package.isEmpty) {
      open.clear(); // shutdown/reboot or other hard boundary: incomplete sessions are omitted
    } else if (event.resumed) {
      open.putIfAbsent(event.package, () => event.time);
    } else {
      final start = open.remove(event.package);
      if (start != null && event.time.isAfter(start)) {
        sessions.add(UsageSession(event.package, start, event.time));
      }
    }
  }
  return sessions;
}
