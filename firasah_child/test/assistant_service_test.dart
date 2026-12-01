import 'package:flutter_test/flutter_test.dart';
import 'package:firasah_child/services/assistant_service.dart';
import 'package:firasah_child/services/offline_assistant.dart';

void main() {
  test(
    'offline service answers locally and remote mode stays unavailable',
    () async {
      final local = LocalAssistantProvider();
      final offline = AssistantService(local: local);
      expect(
        await offline.reply('Explain fractions', arabic: false),
        contains('1/2'),
      );
      final remote = AssistantService(
        local: local,
        config: const AssistantConfig(mode: AssistantMode.remote),
      );
      await expectLater(
        remote.reply('private message', arabic: false),
        throwsStateError,
      );
    },
  );
}
