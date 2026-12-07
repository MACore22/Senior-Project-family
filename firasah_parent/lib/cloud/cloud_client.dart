import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

const bool hisnPublicBeta = bool.fromEnvironment('HISN_PUBLIC_BETA');

Uri validateCloudBase(String value) {
  final uri = Uri.tryParse(value.trim());
  if (uri == null ||
      uri.host.isEmpty ||
      uri.userInfo.isNotEmpty ||
      uri.hasQuery ||
      uri.hasFragment ||
      (uri.path.isNotEmpty && uri.path != '/') ||
      (uri.scheme != 'https' &&
          !(kDebugMode && uri.scheme == 'http' && uri.host == '10.0.2.2'))) {
    throw ArgumentError(
      'Use HTTPS, or the Android emulator test host in a debug build.',
    );
  }
  return uri;
}

const _previewDeploymentHost = String.fromEnvironment('HISN_PREVIEW_HOST');
const _previousPreviewHost = String.fromEnvironment(
  'HISN_PREVIOUS_PREVIEW_HOST',
);

bool newerCloudSession(
  Map<String, dynamic> data, {
  required String? userId,
  required String? base,
  required String attemptedRefresh,
}) {
  return userId != null &&
      base != null &&
      data['user_id'] == userId &&
      data['base'] == base &&
      data['access'] is String &&
      (data['access'] as String).isNotEmpty &&
      data['refresh'] is String &&
      (data['refresh'] as String).isNotEmpty &&
      data['refresh'] != attemptedRefresh;
}

String resolvePreviewBase(
  String base, {
  String previousHost = _previousPreviewHost,
  String currentHost = _previewDeploymentHost,
}) {
  if (!kDebugMode || previousHost.isEmpty || currentHost.isEmpty) return base;
  final old = validateCloudBase(base);
  final hostPattern = RegExp(r'^[a-z0-9-]+(?:\.[a-z0-9-]+)*\.vercel\.app$');
  if (old.scheme != 'https' ||
      old.hasPort ||
      old.host.toLowerCase() != previousHost.toLowerCase() ||
      !hostPattern.hasMatch(previousHost.toLowerCase()) ||
      !hostPattern.hasMatch(currentHost.toLowerCase()))
    return base;
  return Uri.https(currentHost).toString();
}

String? validatePreviewBypass(
  String base,
  String value, {
  String allowedHost = _previewDeploymentHost,
}) {
  if (value.isEmpty) return null;
  final uri = validateCloudBase(base);
  if (!kDebugMode ||
      uri.scheme != 'https' ||
      !uri.host.toLowerCase().endsWith('.vercel.app') ||
      allowedHost.isEmpty ||
      uri.host.toLowerCase() != allowedHost.toLowerCase() ||
      !RegExp(r'^[A-Za-z0-9_-]{1,256}$').hasMatch(value)) {
    throw ArgumentError(
      'Preview protection credentials require a debug Vercel HTTPS connection.',
    );
  }
  return value;
}

class CloudFailure implements Exception {
  const CloudFailure(this.message, {this.status});
  final String message;
  final int? status;
  @override
  String toString() => message;
}

class CloudClient {
  CloudClient(this.role, {FlutterSecureStorage? storage})
    : storage = storage ?? const FlutterSecureStorage();
  final String role;
  final FlutterSecureStorage storage;
  String? access, refresh, base, userId, previewBypass;
  String get _key => 'synthetic_cloud_$role';

  /// A short-lived setup token is held only by the caller; parent sessions are
  /// never created or saved on the child device.
  Future<Map<String, dynamic>> startFamilySetup(
    String origin,
    String email,
    String password, {
    String bypass = '',
  }) async {
    base = validateCloudBase(origin).toString();
    previewBypass = validatePreviewBypass(base!, bypass);
    return await _request(
      '/api/v1/family/device-setup',
      method: 'POST',
      body: {'email': email, 'password': password},
    ) as Map<String, dynamic>;
  }

  Future<List<dynamic>> familySetupProfiles(String setupToken) async =>
      await _request('/api/v1/family/device-setup/profiles', token: setupToken)
          as List<dynamic>;

  Future<Map<String, dynamic>> completeFamilySetup(
    String setupToken,
    String profileId,
    String deviceName,
  ) async => await _request(
    '/api/v1/family/device-setup/complete',
    method: 'POST',
    token: setupToken,
    body: {
      'profile_id': profileId,
      'device_name': deviceName,
      'confirmed': true,
    },
  ) as Map<String, dynamic>;

  Future<void> revokeFamilyDevice(String token) async {
    await _request('/api/v1/family/device', method: 'DELETE', token: token);
  }

  Future<void> restore() async {
    final raw = await storage.read(key: _key);
    if (raw == null) return;
    final data = jsonDecode(raw) as Map<String, dynamic>;
    validateCloudBase(data['base'] as String);
    final storedBase = data['base'] as String;
    base = (data['preview_bypass'] as String? ?? '').isEmpty
        ? storedBase
        : resolvePreviewBase(storedBase);
    previewBypass = validatePreviewBypass(
      base!,
      data['preview_bypass'] as String? ?? '',
    );
    access = data['access'] as String;
    refresh = data['refresh'] as String;
    userId = data['user_id'] as String;
    if (base != storedBase) await _save();
  }

  Future<void> _save() => storage.write(
    key: _key,
    value: jsonEncode({
      'base': base,
      'access': access,
      'refresh': refresh,
      'user_id': userId,
      'preview_bypass': previewBypass,
    }),
  );
  Future<dynamic> _request(
    String path, {
    String method = 'GET',
    Object? body,
    String? token,
    String? cloudToken,
  }) async {
    if (hisnPublicBeta) {
      throw const CloudFailure('Cloud features are unavailable in this beta.');
    }
    if (base == null) {
      throw const CloudFailure('Cloud connection is not configured.');
    }
    final origin = validateCloudBase(base!);
    final uri = origin.replace(path: path);
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 8);
    try {
      final req = await client
          .openUrl(method, uri)
          .timeout(const Duration(seconds: 10));
      req.followRedirects = false;
      req.headers.contentType = ContentType.json;
      if (previewBypass != null) {
        req.headers.set(
          'x-vercel-protection-bypass',
          validatePreviewBypass(base!, previewBypass!)!,
        );
      }
      if (token != null) {
        req.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
      }
      if (cloudToken != null) {
        req.headers.set('x-cloud-authorization', 'Bearer $cloudToken');
      }
      if (body != null) req.write(jsonEncode(body));
      final response = await req.close().timeout(const Duration(seconds: 10));
      final text = await utf8.decoder
          .bind(response)
          .join()
          .timeout(const Duration(seconds: 10));
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw CloudFailure(
          'Server rejected the request (${response.statusCode}).',
          status: response.statusCode,
        );
      }
      return text.isEmpty ? null : jsonDecode(text);
    } on SocketException {
      throw const CloudFailure('Cannot reach the development server.');
    } on TimeoutException {
      throw const CloudFailure('Connection timed out.');
    } finally {
      client.close(force: true);
    }
  }

  Future<void> login(
    String url,
    String email,
    String password, {
    bool register = false,
    String previewProtection = '',
  }) async {
    if (hisnPublicBeta) {
      throw const CloudFailure('Cloud features are unavailable in this beta.');
    }
    validateCloudBase(url);
    previewBypass = validatePreviewBypass(url, previewProtection.trim());
    base = url;
    final body = {'email': email.trim(), 'password': password, 'role': role};
    if (register) {
      await _request('/api/v1/auth/register', method: 'POST', body: body);
    }
    final response = await _request(
      '/api/v1/auth/login',
      method: 'POST',
      body: body,
    ) as Map<String, dynamic>;
    access = response['access_token'] as String;
    refresh = response['refresh_token'] as String;
    final me = await _request(
      '/api/v1/auth/me',
      token: access,
    ) as Map<String, dynamic>;
    if (me['role'] != role || me['synthetic'] != true) {
      throw const CloudFailure(
        'This is not a synthetic account of the selected role.',
      );
    }
    userId = me['id'] as String;
    await _save();
  }

  Future<dynamic> call(
    String path, {
    String method = 'GET',
    Object? body,
    String? deviceCredential,
  }) async {
    if (access == null) {
      throw const CloudFailure('Please sign in to the development account.');
    }
    try {
      return await _request(
        path,
        method: method,
        body: body,
        token: deviceCredential ?? access,
        cloudToken: deviceCredential == null ? null : access,
      );
    } on CloudFailure catch (e) {
      if (e.status != 401 || refresh == null) rethrow;
      final attemptedRefresh = refresh!;
      try {
        final result = await _request(
          '/api/v1/auth/refresh',
          method: 'POST',
          body: {'refresh_token': attemptedRefresh},
        ) as Map<String, dynamic>;
        access = result['access_token'] as String;
        refresh = result['refresh_token'] as String;
        await _save();
      } on CloudFailure catch (failure) {
        if (failure.status == 401) {
          // Another isolate can rotate and save the session concurrently.
          // A rejected old refresh must not erase that newer session.
          for (final delay in [0, 100, 250, 500]) {
            if (delay > 0)
              await Future<void>.delayed(Duration(milliseconds: delay));
            final raw = await storage.read(key: _key);
            if (raw == null) break;
            try {
              final data = jsonDecode(raw) as Map<String, dynamic>;
              if (newerCloudSession(
                data,
                userId: userId,
                base: base,
                attemptedRefresh: attemptedRefresh,
              )) {
                previewBypass = validatePreviewBypass(
                  base!,
                  data['preview_bypass'] as String? ?? '',
                );
                access = data['access'] as String;
                refresh = data['refresh'] as String;
                return _request(
                  path,
                  method: method,
                  body: body,
                  token: deviceCredential ?? access,
                  cloudToken: deviceCredential == null ? null : access,
                );
              }
            } on FormatException {
              break;
            }
          }
          throw const CloudFailure(
            'Session revoked or expired. Sign out and sign in again.',
            status: 401,
          );
        }
        rethrow;
      }
      return _request(
        path,
        method: method,
        body: body,
        token: deviceCredential ?? access,
        cloudToken: deviceCredential == null ? null : access,
      );
    }
  }

  Future<dynamic> deviceCall(String path, String credential, {Object? body}) =>
      call(path, method: 'POST', body: body, deviceCredential: credential);
  Future<void> clear() async {
    await storage.delete(key: _key);
    access = null;
    refresh = null;
    userId = null;
    previewBypass = null;
  }

  Future<void> logout() async {
    try {
      if (access != null) await call('/api/v1/auth/logout', method: 'POST');
    } finally {
      if (userId != null) {
        await clearDevice();
        await storage.delete(key: 'synthetic_invitation_${role}_$userId');
      }
      await clear();
    }
  }

  Future<void> writeDevice(String json) =>
      storage.write(key: 'synthetic_device_${role}_$userId', value: json);
  Future<String?> readDevice() =>
      storage.read(key: 'synthetic_device_${role}_$userId');
  Future<void> clearDevice() =>
      storage.delete(key: 'synthetic_device_${role}_$userId');
  Future<void> clearDeviceFor(String owner) =>
      storage.delete(key: 'synthetic_device_${role}_$owner');
  Future<void> writeInvitation(String data) =>
      storage.write(key: 'synthetic_invitation_${role}_$userId', value: data);
  Future<String?> readInvitation() =>
      storage.read(key: 'synthetic_invitation_${role}_$userId');
  Future<void> clearInvitation() =>
      storage.delete(key: 'synthetic_invitation_${role}_$userId');
}
