import 'cloud_client.dart';
import 'fixture_queue.dart';

typedef FixtureSender = Future<String> Function(Map<String, Object> payload);

/// Uploads fixed fictional fixtures only. An acknowledged row never returns to pending.
Future<int> syncPendingFixtures(
  FixtureQueue queue,
  String owner,
  String device,
  FixtureSender send, {
  bool ignoreBackoff = false,
}) async {
  var completed = 0;
  final pending = await queue.pending(owner, device);
  for (final item in pending) {
    if (!ignoreBackoff &&
        (item['next_at'] as int) > DateTime.now().millisecondsSinceEpoch) {
      continue;
    }
    final batch = item['batch'] as String;
    try {
      final ack = await send(FixtureQueue.fixture(batch));
      if (ack != batch) throw const CloudFailure('Invalid acknowledgement.');
      await queue.acknowledged(owner, device, batch);
      completed++;
    } on CloudFailure catch (error) {
      if (error.status == 401 || error.status == 403) {
        await queue.discardPending(owner, device);
      } else {
        await queue.failed(owner, device, batch, item['attempts'] as int);
      }
      rethrow;
    }
  }
  return completed;
}
