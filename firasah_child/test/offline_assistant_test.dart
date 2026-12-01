import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:firasah_parent/data/sqlite_account_repository.dart';
import 'package:firasah_parent/domain/account_repository.dart';
import 'package:firasah_child/services/offline_assistant.dart';
import 'package:firasah_child/services/assistant_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;
  test('unsupported questions do not match greetings; fractions use fixed material', () {
    final provider = LocalAssistantProvider();
    expect(
      provider.respond('What is this?', arabic: false),
      contains('cannot answer'),
    );
    expect(
      provider.respond('Explain fractions', arabic: false),
      contains('1/2'),
    );
  });
  test(
    'conversations persist, are account scoped and can be deleted',
    () async {
      final dir = await Directory.systemTemp.createTemp('assistant-test-');
      final db = await SqliteAccountRepository.open('${dir.path}/accounts.db');
      final accounts = SqliteAccountRepository(db, iterations: 1000);
      final child = await accounts.register(
        displayName: 'Child',
        identifier: 'child',
        password: 'password123',
        role: AccountRole.child,
        age: 12,
      );
      final assistant = await OfflineAssistant.open(accounts);
      final conversation = await assistant.create(child.id);
      final unavailable = await OfflineAssistant.open(
        accounts,
        service: AssistantService(
          local: LocalAssistantProvider(),
          config: const AssistantConfig(mode: AssistantMode.remote),
        ),
      );
      await expectLater(
        unavailable.send(child.id, conversation, 'private', arabic: false),
        throwsStateError,
      );
      expect(await assistant.messages(child.id, conversation), isEmpty);
      await assistant.send(
        child.id,
        conversation,
        'I am being bullied',
        arabic: false,
      );
      final messages = await assistant.messages(child.id, conversation);
      expect(messages, hasLength(2));
      expect(messages.last.text.toLowerCase(), contains('safe adult'));
      final reopened = await OfflineAssistant.open(accounts);
      expect(await reopened.messages(child.id, conversation), hasLength(2));
      await accounts.signOut();
      await expectLater(reopened.list(child.id), throwsStateError);
      await accounts.signIn(identifier: 'child', password: 'password123');
      await reopened.delete(child.id, conversation);
      expect(await reopened.list(child.id), isEmpty);
      await db.close();
      await dir.delete(recursive: true);
    },
  );
}
