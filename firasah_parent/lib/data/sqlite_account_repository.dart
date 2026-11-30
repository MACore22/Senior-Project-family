import 'dart:convert';
import 'dart:isolate';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:sqflite/sqflite.dart';

import '../domain/account_repository.dart';
import '../domain/registration_validation.dart';

/// Offline prototype only. The database and session do not provide device security.
class SqliteAccountRepository implements AccountRepository {
  SqliteAccountRepository(this.db, {this.iterations = 210000});
  final Database db;
  final int iterations;
  static Future<Database> open(String path) => openDatabase(
    path,
    version: 1,
    onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
    onCreate: (db, _) async {
      await db.execute(
        'CREATE TABLE accounts (id TEXT PRIMARY KEY, name TEXT NOT NULL, identifier TEXT NOT NULL UNIQUE, role TEXT NOT NULL, age INTEGER, salt TEXT NOT NULL, verifier TEXT NOT NULL, iterations INTEGER NOT NULL)',
      );
      await db.execute(
        'CREATE TABLE session (singleton INTEGER PRIMARY KEY CHECK(singleton = 1), account_id TEXT NOT NULL REFERENCES accounts(id) ON DELETE CASCADE)',
      );
    },
  );
  static String _normal(String value) => value.trim().toLowerCase();
  static String _randomHex(int length) {
    final random = Random.secure();
    return List.generate(
      length,
      (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();
  }

  static String _derive(String password, String salt, int rounds) {
    final mac = Hmac(sha256, utf8.encode(password));
    var u = mac.convert([...utf8.encode(salt), 0, 0, 0, 1]).bytes;
    final result = Uint8List.fromList(u);
    for (var i = 1; i < rounds; i++) {
      u = mac.convert(u).bytes;
      for (var j = 0; j < result.length; j++) {
        result[j] ^= u[j];
      }
    }
    return result.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  }

  static bool _equal(String a, String b) {
    if (a.length != b.length) return false;
    var difference = 0;
    for (var i = 0; i < a.length; i++) {
      difference |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
    }
    return difference == 0;
  }

  static LocalAccount _account(Map<String, Object?> row) => LocalAccount(
    id: row['id'] as String,
    displayName: row['name'] as String,
    identifier: row['identifier'] as String,
    role: AccountRole.values.byName(row['role'] as String),
    age: row['age'] as int?,
  );
  @override
  Future<LocalAccount> register({
    required String displayName,
    required String identifier,
    required String password,
    required AccountRole role,
    int? age,
  }) async {
    final errors = validateRegistration(
      displayName: displayName,
      identifier: identifier,
      password: password,
      confirmation: password,
      role: role,
      age: age,
    );
    if (errors.isNotEmpty) throw ArgumentError('Invalid registration: $errors');
    final salt = _randomHex(16);
    final verifier = await Isolate.run(
      () => _derive(password, salt, iterations),
    );
    final row = <String, Object?>{
      'id': _randomHex(16),
      'name': displayName.trim(),
      'identifier': _normal(identifier),
      'role': role.name,
      'age': age,
      'salt': salt,
      'verifier': verifier,
      'iterations': iterations,
    };
    await db.transaction((txn) async {
      await txn.insert('accounts', row);
      await txn.insert('session', {
        'singleton': 1,
        'account_id': row['id'],
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    });
    return _account(row);
  }

  @override
  Future<LocalAccount?> signIn({
    required String identifier,
    required String password,
  }) async {
    final rows = await db.query(
      'accounts',
      where: 'identifier = ?',
      whereArgs: [_normal(identifier)],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    final row = rows.single;
    final salt = row['salt'] as String;
    final rounds = row['iterations'] as int;
    final verifier = await Isolate.run(() => _derive(password, salt, rounds));
    if (!_equal(verifier, row['verifier'] as String)) {
      return null;
    }
    await db.insert('session', {
      'singleton': 1,
      'account_id': row['id'],
    }, conflictAlgorithm: ConflictAlgorithm.replace);
    return _account(row);
  }

  @override
  Future<LocalAccount?> restoreSession() async {
    final rows = await db.rawQuery(
      'SELECT accounts.* FROM accounts JOIN session ON accounts.id = session.account_id WHERE session.singleton = 1',
    );
    return rows.isEmpty ? null : _account(rows.single);
  }

  @override
  Future<void> signOut() async {
    await db.delete('session');
  }

  @override
  Future<void> deleteAccount(String accountId) async {
    await db.delete('accounts', where: 'id = ?', whereArgs: [accountId]);
  }
}
