import 'package:flutter_test/flutter_test.dart';
import 'package:firasah_parent/domain/demo_usage.dart';
import 'package:firasah_parent/domain/usage_repository.dart';

void main() {
  test('generates repeatable, explicitly demo-labelled thirty-day history', () {
    final today = DateTime(2026, 11, 27);
    final records = demoUsageFor('profile-a', today);
    expect(records, hasLength(90));
    expect(records.map((r) => r.day).toSet(), hasLength(30));
    expect(
      records.every(
        (r) => r.source == UsageSource.demo && r.ownerId == 'profile-a',
      ),
      isTrue,
    );
    expect(
      records.map((r) => r.minutes),
      demoUsageFor('profile-a', today).map((r) => r.minutes),
    );
  });
}
