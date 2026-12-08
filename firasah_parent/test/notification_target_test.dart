import 'package:flutter_test/flutter_test.dart';
import 'package:firasah_parent/cloud/parent_notifications.dart';

void main() {
  test('notification target is scoped to an owner and well-formed UUIDs', () {
    const owner = '1baf9867-22e5-4fc3-80cc-b8be5b11864c';
    const notice = 'a7db34b8-5a14-4999-8fe0-1d93899c2048';
    const relationship = 'cf3e17fd-8306-4940-9ef4-fbc8857335c1';
    final payload = encodeNotificationTarget(owner, notice, relationship);
    final parsed = parseNotificationTarget(payload);
    expect(parsed?.owner, owner);
    expect(parsed?.notice, notice);
    expect(parsed?.relationship, relationship);
    expect(parseNotificationTarget('not-json'), isNull);
    expect(
      parseNotificationTarget(
        '{"owner":"../../x","notice":"$notice","relationship":"$relationship"}',
      ),
      isNull,
    );
  });

  test(
    'a target opens only for its owner, active relationship and cached notice',
    () {
      const target = NotificationTarget('parent-a', 'notice-a', 'child-a');
      final relations = [
        {'relationship_id': 'child-a'},
      ];
      final notices = [
        {'id': 'notice-a', 'relationship_id': 'child-a'},
      ];
      expect(
        notificationTargetAllowed(target, 'parent-a', relations, notices),
        isTrue,
      );
      expect(
        notificationTargetAllowed(target, 'parent-b', relations, notices),
        isFalse,
      );
      expect(
        notificationTargetAllowed(target, 'parent-a', [], notices),
        isFalse,
      );
      expect(
        notificationTargetAllowed(target, 'parent-a', relations, []),
        isFalse,
      );
    },
  );
}
