import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:firasah_parent/cloud/cloud_client.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

class _MemoryStorage extends FlutterSecureStorage {
  final values = <String, String>{};
  @override
  Future<String?> read({
    required String key,
    Object? iOptions,
    Object? aOptions,
    Object? lOptions,
    Object? webOptions,
    Object? mOptions,
    Object? wOptions,
  }) async => values[key];
  @override
  Future<void> write({
    required String key,
    required String? value,
    Object? iOptions,
    Object? aOptions,
    Object? lOptions,
    Object? webOptions,
    Object? mOptions,
    Object? wOptions,
  }) async {
    if (value == null) {
      values.remove(key);
    } else {
      values[key] = value;
    }
  }
}

class _Proxy extends HttpOverrides {
  _Proxy(this.port);
  final int port;
  @override
  HttpClient createHttpClient(SecurityContext? context) {
    final client = super.createHttpClient(context);
    client.findProxy = (_) => 'PROXY 127.0.0.1:$port';
    return client;
  }
}

void main() {
  test(
    'two expired clients retain the rotated session after concurrent refresh',
    () async {
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      var refreshUsed = false;
      server.listen((request) async {
        await request.drain<void>();
        request.response.headers.contentType = ContentType.json;
        if (request.uri.path == '/api/v1/auth/refresh') {
          if (refreshUsed) {
            request.response.statusCode = 401;
            request.response.write('{}');
          } else {
            refreshUsed = true;
            await Future<void>.delayed(const Duration(milliseconds: 200));
            request.response.write(
              '{"access_token":"fresh-access","refresh_token":"fresh-refresh"}',
            );
          }
        } else if (request.headers.value('authorization') ==
            'Bearer fresh-access') {
          request.response.write('{"ok":true}');
        } else {
          request.response.statusCode = 401;
          request.response.write('{}');
        }
        await request.response.close();
      });
      final previous = HttpOverrides.current;
      HttpOverrides.global = _Proxy(server.port);
      final storage = _MemoryStorage();
      final saved = {
        'base': 'http://10.0.2.2:8000',
        'access': 'expired-access',
        'refresh': 'old-refresh',
        'user_id': 'fictional-child',
      };
      storage.values['synthetic_cloud_child'] = jsonEncode(saved);
      final first = CloudClient('child', storage: storage);
      final second = CloudClient('child', storage: storage);
      try {
        await first.restore();
        await second.restore();
        final responses = await Future.wait([
          first.call('/api/v1/family/relationships'),
          second.call('/api/v1/family/relationships'),
        ]);
        expect(responses, everyElement({'ok': true}));
        final stored = jsonDecode(
          storage.values['synthetic_cloud_child']!,
        ) as Map<String, dynamic>;
        expect(stored['refresh'], 'fresh-refresh');
      } finally {
        HttpOverrides.global = previous;
        await server.close(force: true);
      }
    },
  );
}
