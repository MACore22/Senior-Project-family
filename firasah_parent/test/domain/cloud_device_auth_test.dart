import 'dart:io';

import 'package:firasah_parent/cloud/cloud_client.dart';
import 'package:flutter_test/flutter_test.dart';

class _ProxyOverrides extends HttpOverrides {
  _ProxyOverrides(this.port);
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
    'device upload sends both the device credential and child session',
    () async {
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      String? deviceHeader;
      String? childHeader;
      server.listen((request) async {
        deviceHeader = request.headers.value('authorization');
        childHeader = request.headers.value('x-cloud-authorization');
        await request.drain<void>();
        request.response.headers.contentType = ContentType.json;
        request.response.write('{"synthetic":true}');
        await request.response.close();
      });
      final oldOverrides = HttpOverrides.current;
      HttpOverrides.global = _ProxyOverrides(server.port);
      try {
        final client = CloudClient('child')
          ..base = 'http://10.0.2.2:8000'
          ..access = 'fictional-child-session';
        await client.deviceCall(
          '/api/v1/usage/batches',
          'fictional-device',
          body: {},
        );
        expect(deviceHeader, 'Bearer fictional-device');
        expect(childHeader, 'Bearer fictional-child-session');
      } finally {
        HttpOverrides.global = oldOverrides;
        await server.close(force: true);
      }
    },
  );
}
