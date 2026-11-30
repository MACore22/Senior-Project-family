import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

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
  String? access, refresh, base, userId;
  String get _key => 'synthetic_cloud_$role';
  Future<void> restore() async {
    final raw = await storage.read(key: _key);
    if (raw == null) return;
    final data = jsonDecode(raw) as Map<String, dynamic>;
    validateCloudBase(data['base'] as String);
    base = data['base'] as String;
    access = data['access'] as String;
    refresh = data['refresh'] as String;
    userId = data['user_id'] as String;
  }

  Future<void> _save() => storage.write(
    key: _key,
    value: jsonEncode({
      'base': base,
      'access': access,
      'refresh': refresh,
      'user_id': userId,
    }),
  );
  Future<dynamic> _request(
    String path, {
    String method = 'GET',
    Object? body,
    String? token,
  }) async {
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
      if (token != null) {
        req.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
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
  }) async {
    validateCloudBase(url);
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
  }) async {
    if (access == null) {
      throw const CloudFailure('Please sign in to the development account.');
    }
    try {
      return await _request(path, method: method, body: body, token: access);
    } on CloudFailure catch (e) {
      if (e.status != 401 || refresh == null) rethrow;
      try {
        final result = await _request(
          '/api/v1/auth/refresh',
          method: 'POST',
          body: {'refresh_token': refresh},
        ) as Map<String, dynamic>;
        access = result['access_token'] as String;
        refresh = result['refresh_token'] as String;
        await _save();
      } on CloudFailure catch (failure) {
        if (failure.status == 401) {
          await clear();
          throw const CloudFailure(
            'Session revoked or expired. Sign in again.',
          );
        }
        rethrow;
      }
      return _request(path, method: method, body: body, token: access);
    }
  }

  Future<dynamic> deviceCall(String path, String credential, {Object? body}) =>
      _request(path, method: 'POST', body: body, token: credential);
  Future<void> clear() async {
    await storage.delete(key: _key);
    access = null;
    refresh = null;
    userId = null;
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
}
