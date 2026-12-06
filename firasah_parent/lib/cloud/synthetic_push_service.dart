import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

import 'cloud_client.dart';
import 'synthetic_notifications.dart';

const _apiKey = String.fromEnvironment('HISN_FIREBASE_API_KEY');
const _appId = String.fromEnvironment('HISN_FIREBASE_APP_ID');
const _senderId = String.fromEnvironment('HISN_FIREBASE_SENDER_ID');
const _projectId = String.fromEnvironment('HISN_FIREBASE_PROJECT_ID');

FirebaseOptions _options() => const FirebaseOptions(
  apiKey: _apiKey,
  appId: _appId,
  messagingSenderId: _senderId,
  projectId: _projectId,
);

@pragma('vm:entry-point')
Future<void> syntheticPushBackground(RemoteMessage message) async {
  if (!kDebugMode ||
      hisnPublicBeta ||
      message.data['kind'] != 'synthetic_notification') {
    return;
  }
  if (Firebase.apps.isEmpty) await Firebase.initializeApp(options: _options());
}

abstract class PushGateway {
  Future<String?> enable(
    void Function(String) refreshed,
    void Function() onUpdate,
  );
  Future<void> disable();
}

class FirebasePushGateway implements PushGateway {
  final List<StreamSubscription<dynamic>> _subscriptions = [];
  @override
  Future<String?> enable(
    void Function(String) refreshed,
    void Function() onUpdate,
  ) async {
    if (!kDebugMode ||
        hisnPublicBeta ||
        [_apiKey, _appId, _senderId, _projectId].any((s) => s.isEmpty)) {
      throw StateError(
        'Firebase is not configured for this development build.',
      );
    }
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp(options: _options());
    }
    FirebaseMessaging.onBackgroundMessage(syntheticPushBackground);
    final messaging = FirebaseMessaging.instance;
    final permission = await messaging.requestPermission();
    if (permission.authorizationStatus != AuthorizationStatus.authorized &&
        permission.authorizationStatus != AuthorizationStatus.provisional) {
      throw StateError('Notification permission was not granted.');
    }
    await messaging.setAutoInitEnabled(true);
    final firstId = Completer<String>();
    _subscriptions.add(
      messaging.onRegistered.listen((id) {
        if (!firstId.isCompleted) {
          firstId.complete(id);
        } else {
          refreshed(id);
        }
      }),
    );
    await messaging.register();
    final token = await firstId.future.timeout(const Duration(seconds: 20));
    if (token.isEmpty) {
      throw StateError('Notification registration unavailable.');
    }
    _subscriptions.add(
      FirebaseMessaging.onMessage.listen((message) {
        if (message.data['kind'] == 'synthetic_notification') onUpdate();
      }),
    );
    _subscriptions.add(
      FirebaseMessaging.onMessageOpenedApp.listen((message) {
        if (message.data['kind'] == 'synthetic_notification') onUpdate();
      }),
    );
    final initial = await messaging.getInitialMessage();
    if (initial?.data['kind'] == 'synthetic_notification') onUpdate();
    return token;
  }

  @override
  Future<void> disable() async {
    await stopListening();
    if (Firebase.apps.isNotEmpty) {
      await FirebaseMessaging.instance.unregister();
      await FirebaseMessaging.instance.setAutoInitEnabled(false);
    }
  }

  Future<void> stopListening() async {
    for (final subscription in _subscriptions) {
      await subscription.cancel();
    }
    _subscriptions.clear();
  }
}

class SyntheticPushService {
  SyntheticPushService(this.gateway, this.request);
  final PushGateway gateway;
  final NotificationRequest request;

  Future<void> enable(void Function() onUpdate) async {
    Future<void> register(String token) async {
      await request('/api/v1/notifications/device', 'PUT', {'token': token});
    }

    try {
      final token = await gateway.enable((token) {
        unawaited(register(token).catchError((_) {}));
      }, onUpdate);
      if (token == null) {
        throw StateError('Notification registration unavailable.');
      }
      await register(token);
    } catch (_) {
      await gateway.disable();
      rethrow;
    }
  }

  Future<void> disable() async {
    try {
      await request('/api/v1/notifications/device', 'DELETE', null);
    } finally {
      await gateway.disable();
    }
  }
}
