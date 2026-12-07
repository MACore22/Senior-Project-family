import 'dart:convert';
import 'dart:io';
import 'dart:ui';

import 'package:flutter/widgets.dart';
import 'package:workmanager/workmanager.dart';

import 'cloud_client.dart';
import 'fixture_queue.dart';
import 'fixture_sync.dart';
import 'parent_notifications.dart';

const _periodicName = 'hisn_synthetic_periodic';
const _oneOffName = 'hisn_synthetic_pending';
const _taskName = 'hisn_synthetic_fixture_sync';

@pragma('vm:entry-point')
void syntheticCallbackDispatcher() {
  Workmanager().executeTask((task, input) async {
    WidgetsFlutterBinding.ensureInitialized();
    DartPluginRegistrant.ensureInitialized();
    if (task == parentNotificationTask) {
      return runParentNotificationWorker(input);
    }
    if (task != _taskName) return true;
    return runSyntheticBackground();
  });
}

Future<void> scheduleSyntheticSync({bool immediate = false}) async {
  if (hisnPublicBeta || !Platform.isAndroid) return;
  await Workmanager().initialize(syntheticCallbackDispatcher);
  final constraints = Constraints(networkType: NetworkType.connected);
  await Workmanager().registerPeriodicTask(
    _periodicName,
    _taskName,
    frequency: const Duration(minutes: 15),
    constraints: constraints,
    existingWorkPolicy: ExistingPeriodicWorkPolicy.keep,
    backoffPolicy: BackoffPolicy.exponential,
    backoffPolicyDelay: const Duration(seconds: 30),
  );
  if (immediate) {
    await Workmanager().registerOneOffTask(
      _oneOffName,
      _taskName,
      constraints: constraints,
      existingWorkPolicy: ExistingWorkPolicy.keep,
      backoffPolicy: BackoffPolicy.exponential,
      backoffPolicyDelay: const Duration(seconds: 30),
    );
  }
}

Future<void> cancelSyntheticSync() async {
  if (!Platform.isAndroid) return;
  await Workmanager().cancelByUniqueName(_periodicName);
  await Workmanager().cancelByUniqueName(_oneOffName);
}

/// Restores only synthetic account/device credentials. No Android usage data is read.
Future<bool> runSyntheticBackground() async {
  if (hisnPublicBeta) return true;
  final client = CloudClient('child');
  FixtureQueue? queue;
  String? ownerId, deviceId;
  try {
    await client.restore();
    if (client.userId == null || client.access == null) return true;
    final owner = client.userId!;
    ownerId = owner;
    final stored = await client.readDevice();
    if (stored == null) return true;
    final device = jsonDecode(stored) as Map<String, dynamic>;
    if (device['consent'] != true) {
      await cancelSyntheticSync();
      return true;
    }
    final id = device['id'] as String;
    deviceId = id;
    final credential = device['credential'] as String;
    final relationshipId = device['relationship_id'] as String?;
    queue = await FixtureQueue.open();
    final relationships =
        await client.call('/api/v1/family/relationships') as List<dynamic>;
    if (relationshipId == null ||
        !relationships.any(
          (r) => r is Map && r['relationship_id'] == relationshipId,
        )) {
      await queue.discardPending(owner, id);
      await client.clearDevice();
      await cancelSyntheticSync();
      return true;
    }
    final completed = await syncPendingFixtures(queue, owner, id, (
      payload,
    ) async {
      final response = await client.deviceCall(
        '/api/v1/usage/batches',
        credential,
        body: payload,
      ) as Map<String, dynamic>;
      if (response['synthetic'] != true ||
          response['acknowledged'] != payload['batch_id']) {
        throw const CloudFailure('Invalid acknowledgement.');
      }
      return response['acknowledged'] as String;
    });
    if (completed > 0) {
      device['last_sync'] = DateTime.now().toLocal().toString().substring(
        0,
        16,
      );
      await client.writeDevice(jsonEncode(device));
    }
    return true;
  } on CloudFailure catch (e) {
    if (e.status == 403) {
      if (ownerId != null && deviceId != null) {
        await queue?.discardPending(ownerId, deviceId);
        await client.clearDeviceFor(ownerId);
      }
      await cancelSyntheticSync();
      return true;
    }
    if (e.status == 401 || client.userId == null) {
      // Authentication can expire while offline; preserve the queue so the
      // child can reauthenticate or renew explicitly in the foreground.
      await cancelSyntheticSync();
      return true;
    }
    return false;
  } catch (_) {
    return false;
  } finally {
    await queue?.db.close();
  }
}
