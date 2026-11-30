import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:firasah_parent/data/sqlite_account_repository.dart';
import 'package:firasah_parent/domain/account_repository.dart';

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;
  test('verifies the PBKDF2-HMAC-SHA256 standard test vector', () async {
    final db = await SqliteAccountRepository.open(inMemoryDatabasePath);
    await db.insert('accounts', {
      'id': 'vector',
      'name': 'Vector',
      'identifier': 'vector',
      'role': 'parent',
      'salt': 'salt',
      'iterations': 1,
      'verifier':
          '120fb6cffcf8b32c43e7225256c4f837a86548c92ccc35480805987cb70be17b',
    });
    final repo = SqliteAccountRepository(db);
    expect(
      (await repo.signIn(identifier: 'vector', password: 'password'))?.id,
      'vector',
    );
    await db.close();
  });
  test(
    'accounts, sessions and deletion persist without plaintext passwords',
    () async {
      final dir = await Directory.systemTemp.createTemp('firasah-auth-');
      final path = '${dir.path}/accounts.db';
      var db = await SqliteAccountRepository.open(path);
      var repo = SqliteAccountRepository(db, iterations: 1000);
      final parent = await repo.register(
        displayName: 'Parent',
        identifier: 'Parent@example.com',
        password: 'password123',
        role: AccountRole.parent,
      );
      await repo.signOut();
      final child = await repo.register(
        displayName: 'Child',
        identifier: 'child',
        password: 'different123',
        role: AccountRole.child,
        age: 12,
      );
      expect(parent.id, isNot(child.id));
      expect((await repo.restoreSession())?.id, child.id);
      final rows = await db.query('accounts');
      expect(rows.toString(), isNot(contains('password123')));
      await db.close();
      db = await SqliteAccountRepository.open(path);
      repo = SqliteAccountRepository(db, iterations: 1000);
      expect((await repo.restoreSession())?.id, child.id);
      expect(
        await repo.signIn(identifier: 'parent@example.com', password: 'wrong'),
        isNull,
      );
      expect(
        (await repo.signIn(
          identifier: 'parent@example.com',
          password: 'password123',
        ))?.id,
        parent.id,
      );
      await repo.deleteAccount(parent.id);
      expect(await repo.restoreSession(), isNull);
      expect(
        (await repo.signIn(identifier: 'child', password: 'different123'))?.id,
        child.id,
      );
      await db.close();
      await dir.delete(recursive: true);
    },
  );
}
