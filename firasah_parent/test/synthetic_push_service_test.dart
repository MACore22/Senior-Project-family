import 'package:flutter_test/flutter_test.dart';
import 'package:firasah_parent/cloud/synthetic_push_service.dart';

class FakeGateway implements PushGateway {
  bool deleted = false;
  @override
  Future<String?> enable(
    void Function(String) refreshed,
    void Function() onUpdate,
  ) async => 'fictional-token-value';
  @override
  Future<void> disable() async {
    deleted = true;
  }
}

void main() {
  test(
    'registers only after permission and removes device on disable',
    () async {
      final calls = <String>[];
      final gateway = FakeGateway();
      final service = SyntheticPushService(gateway, (path, method, body) async {
        calls.add('$method $path');
        return {};
      });
      await service.enable(() {});
      await service.disable();
      expect(calls, [
        'PUT /api/v1/notifications/device',
        'DELETE /api/v1/notifications/device',
      ]);
      expect(gateway.deleted, isTrue);
    },
  );
}
