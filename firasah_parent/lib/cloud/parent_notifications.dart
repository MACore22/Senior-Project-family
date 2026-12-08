import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:workmanager/workmanager.dart';

import 'cloud_client.dart';
import 'notification_store.dart';
import 'synthetic_background.dart';

const parentNotificationTask = 'hisn_parent_notification_poll';
const _periodicName = 'hisn_parent_notifications_periodic';

class NotificationTarget {
  const NotificationTarget(this.owner, this.notice, this.relationship);
  final String owner, notice, relationship;
}

bool notificationTargetAllowed(
  NotificationTarget target,
  String? owner,
  List<dynamic> relationships,
  List<Map<String, Object?>> notices,
) =>
    target.owner == owner &&
    relationships.any(
      (r) => r is Map && r['relationship_id'] == target.relationship,
    ) &&
    notices.any(
      (r) =>
          r['id'] == target.notice &&
          r['relationship_id'] == target.relationship,
    );

String encodeNotificationTarget(
  String owner,
  String notice,
  String relationship,
) => jsonEncode({
  'owner': owner,
  'notice': notice,
  'relationship': relationship,
});

NotificationTarget? parseNotificationTarget(String? payload) {
  if (payload == null || payload.length > 512) return null;
  try {
    final value = jsonDecode(payload);
    final uuid = RegExp(
      r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
    );
    if (value is! Map ||
        value['owner'] is! String ||
        value['notice'] is! String ||
        value['relationship'] is! String ||
        !uuid.hasMatch(value['owner']) ||
        !uuid.hasMatch(value['notice']) ||
        !uuid.hasMatch(value['relationship']))
      return null;
    return NotificationTarget(
      value['owner'],
      value['notice'],
      value['relationship'],
    );
  } catch (_) {
    return null;
  }
}

void Function(NotificationTarget)? _onTarget;

Future<FlutterLocalNotificationsPlugin> _notificationPlugin() async {
  final plugin = FlutterLocalNotificationsPlugin();
  await plugin.initialize(
    settings: const InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
    ),
    onDidReceiveNotificationResponse: (response) {
      final target = parseNotificationTarget(response.payload);
      if (target != null) _onTarget?.call(target);
    },
  );
  return plugin;
}

Future<void> listenForParentNotificationTaps(
  void Function(NotificationTarget) handler,
) async {
  if (!Platform.isAndroid || hisnPublicBeta) return;
  _onTarget = handler;
  final plugin = await _notificationPlugin();
  final launch = await plugin.getNotificationAppLaunchDetails();
  if (launch?.didNotificationLaunchApp == true) {
    final target = parseNotificationTarget(
      launch?.notificationResponse?.payload,
    );
    if (target != null) handler(target);
  }
}

void stopListeningForParentNotificationTaps() => _onTarget = null;

int _noticeId(String owner, String id) {
  final bytes = sha256.convert(utf8.encode('$owner:$id')).bytes;
  return ((bytes[0] << 24) | (bytes[1] << 16) | (bytes[2] << 8) | bytes[3]) &
      0x7fffffff;
}

Future<void> scheduleParentNotifications(
  String owner, {
  bool arabic = true,
}) async {
  if (hisnPublicBeta || !Platform.isAndroid) return;
  await Workmanager().initialize(syntheticCallbackDispatcher);
  await Workmanager().registerPeriodicTask(
    _periodicName,
    parentNotificationTask,
    frequency: const Duration(minutes: 15),
    inputData: {'owner': owner, 'arabic': arabic},
    constraints: Constraints(networkType: NetworkType.connected),
    existingWorkPolicy: ExistingPeriodicWorkPolicy.replace,
    backoffPolicy: BackoffPolicy.exponential,
    backoffPolicyDelay: const Duration(seconds: 30),
  );
}

Future<void> cancelParentNotifications() async {
  if (!Platform.isAndroid) return;
  await Workmanager().cancelByUniqueName(_periodicName);
  final client = CloudClient('parent');
  await client.restore();
  if (client.userId == null) return;
  final store = await NotificationStore.open();
  try {
    final plugin = FlutterLocalNotificationsPlugin();
    for (final row in await store.list(client.userId!)) {
      await plugin.cancel(id: _noticeId(client.userId!, row['id'] as String));
    }
  } finally {
    await store.release();
  }
}

Future<bool> requestNativeNotificationPermission() async {
  if (!Platform.isAndroid || hisnPublicBeta) return false;
  final plugin = await _notificationPlugin();
  return await plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >()
          ?.requestNotificationsPermission() ??
      false;
}

Future<bool?> nativeNotificationStatus() async {
  if (!Platform.isAndroid) return null;
  return FlutterLocalNotificationsPlugin()
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >()
      ?.areNotificationsEnabled();
}

/// The cache remains usable offline; only explicitly enabled parents are polled.
Future<List<Map<String, Object?>>> synchronizeParentNotifications(
  CloudClient client,
  NotificationStore store, {
  bool display = false,
  bool arabic = true,
}) async {
  final owner = client.userId;
  if (owner == null) return [];
  for (final id in await store.pendingReads(owner)) {
    try {
      await client.call('/api/v1/notifications/$id/read', method: 'POST');
      await store.acknowledgeRead(owner, id);
    } on CloudFailure catch (e) {
      if (e.status == 404) {
        await store.acknowledgeRead(owner, id);
      } else {
        rethrow;
      }
    }
  }
  final result = await client.call('/api/v1/notifications') as List<dynamic>;
  final inserted = await store.merge(owner, result);
  if (display && Platform.isAndroid && inserted.isNotEmpty) {
    final current = CloudClient('parent');
    await current.restore();
    if (current.userId != owner || current.access == null) {
      return await store.list(owner);
    }
    final plugin = await _notificationPlugin();
    for (final row in inserted.where((item) => item['read'] == 0)) {
      final id = _noticeId(owner, row['id'] as String);
      await plugin.show(
        id: id,
        title: 'HISN',
        body: arabic
            ? 'يوجد تحديث تجريبي. افتح التطبيق لعرضه.'
            : 'A demo update is available.',
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            'hisn_demo_updates',
            'HISN demo updates',
            channelDescription: 'Fictional connected-development updates',
            importance: Importance.defaultImportance,
            priority: Priority.defaultPriority,
          ),
        ),
        payload: encodeNotificationTarget(
          owner,
          row['id'] as String,
          row['relationship_id'] as String,
        ),
      );
    }
  }
  return store.list(owner);
}

Future<bool> runParentNotificationWorker(Map<String, dynamic>? input) async {
  if (hisnPublicBeta) return true;
  final client = CloudClient('parent');
  NotificationStore? store;
  try {
    await client.restore();
    if (client.userId == null ||
        client.access == null ||
        client.userId != input?['owner']) {
      return true;
    }
    final preference = await client.call(
      '/api/v1/notifications/preferences',
    ) as Map<String, dynamic>;
    if (preference['enabled'] != true) {
      await cancelParentNotifications();
      return true;
    }
    store = await NotificationStore.open();
    await synchronizeParentNotifications(
      client,
      store,
      display: true,
      arabic: input?['arabic'] != false,
    );
    return true;
  } on CloudFailure catch (error) {
    if (error.status == 401 || error.status == 403) {
      await cancelParentNotifications();
      return true;
    }
    return false;
  } catch (_) {
    return false;
  } finally {
    await store?.release();
  }
}
