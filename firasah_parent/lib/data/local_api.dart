import 'dart:convert';
import 'dart:math';

import 'package:sqflite/sqflite.dart';

import '../main.dart' show Api;
import '../domain/account_repository.dart';
import '../domain/dashboard_summary.dart';
import '../domain/local_report.dart';
import '../domain/demo_usage.dart';
import '../domain/usage_repository.dart';
import '../domain/usage_change_indicator.dart';
import 'sqlite_account_repository.dart';
import 'sqlite_usage_repository.dart';

String _profileUuid() {
  final random = Random.secure();
  final bytes = List<int>.generate(16, (_) => random.nextInt(256));
  bytes[6] = (bytes[6] & 0x0f) | 0x40;
  bytes[8] = (bytes[8] & 0x3f) | 0x80;
  final hex = bytes
      .map((value) => value.toRadixString(16).padLeft(2, '0'))
      .join();
  return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
}

class LocalApi extends Api {
  LocalApi(this.accounts, this.profiles, this.usage);
  final SqliteAccountRepository accounts;
  final Database profiles;
  final SqliteUsageRepository usage;

  /// Takes at most one immutable snapshot per profile and day. Only demo
  /// profiles are evaluated: no real child account is paired with this app.
  Future<void> refreshUsageAlerts(String accountId, DateTime now) async {
    await _requireParent(accountId);
    final policy = await usagePolicy(accountId);
    final children = await profiles.query(
      'profiles',
      columns: ['id'],
      where: 'owner = ?',
      whereArgs: [accountId],
    );
    final today = DateTime(now.year, now.month, now.day);
    final dayKey = today.toIso8601String().substring(0, 10);
    for (final child in children) {
      final id = child['id'] as int;
      final records = await usage.forOwner(
        '$accountId:$id',
        UsageSource.demo,
        today.subtract(const Duration(days: 13)),
        today.add(const Duration(days: 1)),
      );
      final covered = records
          .map(
            (r) => DateTime.utc(
              r.day.year,
              r.day.month,
              r.day.day,
            ).toIso8601String().substring(0, 10),
          )
          .toSet();
      // Missing dates are unknown rather than zero; do not classify incomplete data.
      if (covered.length != 14) continue;
      final summary = DashboardSummary.fromRecords(records, today);
      final current = summary.dailyMinutes.fold<int>(0, (a, b) => a + b);
      final indicator = policy.evaluate(
        currentMinutes: current,
        previousMinutes: summary.previousWeekMinutes,
      );
      if (indicator == null) continue;
      await profiles.insert('usage_alerts', {
        'owner': accountId,
        'child_id': id,
        'source': UsageSource.demo.name,
        'evaluation_day': dayKey,
        'created_at': now.toUtc().toIso8601String(),
        'severity': indicator.level.name,
        'current_minutes': current,
        'previous_minutes': summary.previousWeekMinutes,
        'percent': indicator.percent,
        'medium_threshold': policy.mediumPercent,
        'high_threshold': policy.highPercent,
        'minimum_baseline': policy.minimumBaselineMinutes,
        'read': 0,
      }, conflictAlgorithm: ConflictAlgorithm.ignore);
    }
  }

  Future<List<Map<String, Object?>>> usageAlerts(
    String accountId, {
    int? childId,
    String? severity,
  }) async {
    await _requireParent(accountId);
    if (severity != null &&
        !UsageChangeLevel.values.any((level) => level.name == severity)) {
      throw ArgumentError('Invalid severity');
    }
    final clauses = <String>['a.owner = ?'];
    final args = <Object>[accountId];
    if (childId != null) {
      clauses.add('a.child_id = ?');
      args.add(childId);
    }
    if (severity != null) {
      clauses.add('a.severity = ?');
      args.add(severity);
    }
    return profiles.rawQuery(
      'SELECT a.*, p.name AS child_name FROM usage_alerts a JOIN profiles p ON p.id = a.child_id AND p.owner = a.owner WHERE ${clauses.join(' AND ')} ORDER BY a.created_at DESC, a.id DESC',
      args,
    );
  }

  Future<void> markUsageAlertRead(String accountId, int id) async {
    await _requireParent(accountId);
    final count = await profiles.update(
      'usage_alerts',
      {'read': 1},
      where: 'id = ? AND owner = ?',
      whereArgs: [id, accountId],
    );
    if (count != 1) throw StateError('Indicator not found');
  }

  Future<void> _requireParent(String accountId) async {
    final session = await accounts.restoreSession();
    if (session == null ||
        session.id != accountId ||
        session.role != AccountRole.parent) {
      throw StateError('Session expired');
    }
  }

  Future<LocalReport> localReport(
    String accountId,
    DateTime end,
    int days, {
    int? childId,
  }) async {
    await _requireParent(accountId);
    if (![1, 7, 30].contains(days)) {
      throw ArgumentError('Unsupported report period');
    }
    final date = DateTime(end.year, end.month, end.day);
    final children = await profiles.query(
      'profiles',
      columns: ['id'],
      where: childId == null ? 'owner = ?' : 'owner = ? AND id = ?',
      whereArgs: childId == null ? [accountId] : [accountId, childId],
    );
    if (childId != null && children.isEmpty) {
      throw StateError('Child not found');
    }
    final records = <UsageRecord>[];
    for (final child in children) {
      records.addAll(
        await usage.forOwner(
          '$accountId:${child['id']}',
          UsageSource.demo,
          date.subtract(Duration(days: days * 2 - 1)),
          date.add(const Duration(days: 1)),
        ),
      );
    }
    return LocalReport.fromRecords(
      records,
      end: date,
      days: days,
      expectedOwners: {
        for (final child in children) '$accountId:${child['id']}',
      },
    );
  }

  Future<UsageChangePolicy> usagePolicy(String accountId) async {
    await _requireParent(accountId);
    final rows = await profiles.query(
      'usage_rules',
      where: 'owner = ?',
      whereArgs: [accountId],
      limit: 1,
    );
    if (rows.isEmpty) return const UsageChangePolicy();
    final row = rows.single;
    return UsageChangePolicy(
      mediumPercent: (row['medium'] as num).toDouble(),
      highPercent: (row['high'] as num).toDouble(),
      minimumBaselineMinutes: row['baseline'] as int,
    );
  }

  Future<void> saveUsagePolicy(
    String accountId,
    UsageChangePolicy policy,
  ) async {
    await _requireParent(accountId);
    policy.evaluate(currentMinutes: 0, previousMinutes: 0);
    await profiles.insert('usage_rules', {
      'owner': accountId,
      'medium': policy.mediumPercent,
      'high': policy.highPercent,
      'baseline': policy.minimumBaselineMinutes,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<DashboardSummary> dashboard(String accountId, DateTime now) async {
    final session = await accounts.restoreSession();
    if (session == null ||
        session.id != accountId ||
        session.role != AccountRole.parent) {
      throw StateError('Session expired');
    }
    final children = await profiles.query(
      'profiles',
      columns: ['id'],
      where: 'owner = ?',
      whereArgs: [accountId],
    );
    final records = <UsageRecord>[];
    for (final child in children) {
      records.addAll(
        await usage.forOwner(
          '$accountId:${child['id']}',
          UsageSource.demo,
          now.subtract(const Duration(days: 29)),
          now.add(const Duration(days: 1)),
        ),
      );
    }
    return DashboardSummary.fromRecords(
      records,
      now,
      expectedOwners: {
        for (final child in children) '$accountId:${child['id']}',
      },
    );
  }

  static Future<LocalApi> open({
    String? directory,
    int iterations = 210000,
  }) async {
    final dir = directory ?? await getDatabasesPath();
    final accounts = SqliteAccountRepository(
      await SqliteAccountRepository.open('$dir/firasah_accounts.db'),
      iterations: iterations,
    );
    final profiles = await openDatabase(
      '$dir/firasah_profiles.db',
      version: 2,
      onCreate: (db, _) async {
        await db.execute(
          'CREATE TABLE profiles (id INTEGER PRIMARY KEY AUTOINCREMENT, owner TEXT NOT NULL, name TEXT NOT NULL, age INTEGER NOT NULL, preferences TEXT NOT NULL, profile_uuid TEXT NOT NULL, importance INTEGER NOT NULL DEFAULT 50 CHECK(importance BETWEEN 0 AND 100))',
        );
        await db.execute(
          'CREATE UNIQUE INDEX profiles_uuid ON profiles(profile_uuid)',
        );
      },
      onUpgrade: (db, oldVersion, _) async {
        if (oldVersion < 2) {
          await db.execute('ALTER TABLE profiles ADD COLUMN profile_uuid TEXT');
          await db.execute(
            'ALTER TABLE profiles ADD COLUMN importance INTEGER NOT NULL DEFAULT 50 CHECK(importance BETWEEN 0 AND 100)',
          );
          for (final row in await db.query('profiles', columns: ['id'])) {
            await db.update(
              'profiles',
              {'profile_uuid': _profileUuid()},
              where: 'id=?',
              whereArgs: [row['id']],
            );
          }
          await db.execute(
            'CREATE UNIQUE INDEX profiles_uuid ON profiles(profile_uuid)',
          );
        }
      },
    );
    await profiles.execute(
      'CREATE TABLE IF NOT EXISTS usage_rules (owner TEXT PRIMARY KEY, medium REAL NOT NULL, high REAL NOT NULL, baseline INTEGER NOT NULL)',
    );
    await profiles.execute(
      'CREATE TABLE IF NOT EXISTS usage_alerts (id INTEGER PRIMARY KEY AUTOINCREMENT, owner TEXT NOT NULL, child_id INTEGER NOT NULL, source TEXT NOT NULL, evaluation_day TEXT NOT NULL, created_at TEXT NOT NULL, severity TEXT NOT NULL, current_minutes INTEGER NOT NULL, previous_minutes INTEGER NOT NULL, percent REAL NOT NULL, medium_threshold REAL NOT NULL, high_threshold REAL NOT NULL, minimum_baseline INTEGER NOT NULL, read INTEGER NOT NULL DEFAULT 0, UNIQUE(owner, child_id, source, evaluation_day))',
    );
    final usage = SqliteUsageRepository(
      await SqliteUsageRepository.open('$dir/firasah_usage.db'),
    );
    final api = LocalApi(accounts, profiles, usage);
    final demo = await accounts.db.query(
      'accounts',
      where: 'identifier = ?',
      whereArgs: ['parent@firasah.test'],
    );
    if (demo.isEmpty) {
      final previous = await accounts.restoreSession();
      final account = await accounts.register(
        displayName: 'Demo Parent',
        identifier: 'parent@firasah.test',
        password: 'Demo@123456',
        role: AccountRole.parent,
      );
      await api._addProfile(account.id, 'Amina', 12, seed: true);
      await api._addProfile(account.id, 'Omar', 9, seed: true);
      await accounts.signOut();
      if (previous != null) {
        await accounts.db.insert('session', {
          'singleton': 1,
          'account_id': previous.id,
        });
      }
    }
    return api;
  }

  Future<void> _addProfile(
    String owner,
    String name,
    int age, {
    bool seed = false,
    int importance = 50,
  }) async {
    if (name.trim().isEmpty ||
        age < 1 ||
        age > 17 ||
        importance < 0 ||
        importance > 100) {
      throw ArgumentError('Enter a name and age 1–17');
    }
    final id = await profiles.insert('profiles', {
      'owner': owner,
      'name': name.trim(),
      'age': age,
      'preferences': '{}',
      'profile_uuid': _profileUuid(),
      'importance': importance,
    });
    if (seed) {
      await usage.upsertAll(demoUsageFor('$owner:$id', DateTime.now()));
    }
  }

  @override
  Future<dynamic> call(
    String path, {
    String method = 'GET',
    String? token,
    Object? body,
  }) async {
    final values = body is Map ? body : <String, dynamic>{};
    if (path == '/auth/register') {
      await accounts.register(
        displayName: (values['name'] ?? values['email']) as String,
        identifier: values['email'] as String,
        password: values['password'] as String,
        role: AccountRole.parent,
      );
      return {};
    }
    if (path == '/auth/login') {
      final user = await accounts.signIn(
        identifier: values['email'] as String,
        password: values['password'] as String,
      );
      if (user == null || user.role != AccountRole.parent) {
        await accounts.signOut();
        throw StateError('Invalid parent credentials');
      }
      return {'access_token': user.id};
    }
    final current = await accounts.restoreSession();
    if (current == null ||
        current.role != AccountRole.parent ||
        current.id != token) {
      throw StateError('Session expired');
    }
    if (path == '/children' && method == 'GET') {
      final rows = await profiles.query(
        'profiles',
        where: 'owner = ?',
        whereArgs: [current.id],
      );
      final result = <Map<String, dynamic>>[];
      for (final row in rows) {
        final items = await usage.forOwner(
          '${current.id}:${row['id']}',
          UsageSource.demo,
          DateTime(2000),
          DateTime(2100),
        );
        final today = DateTime.now();
        final daily = items
            .where(
              (e) =>
                  e.day.year == today.year &&
                  e.day.month == today.month &&
                  e.day.day == today.day,
            )
            .fold<int>(0, (sum, e) => sum + e.minutes);
        result.add({
          ...row,
          'preferences': jsonDecode(row['preferences'] as String),
          'daily': daily,
          'recent': items.isEmpty
              ? null
              : {
                  'category': items.last.appId,
                  'minutes': items.last.minutes,
                  'day': items.last.day.toIso8601String().substring(0, 10),
                },
        });
      }
      return result;
    }
    if (path == '/children' && method == 'POST') {
      await _addProfile(
        current.id,
        values['name'] as String,
        values['age'] as int,
        importance: (values['importance'] ?? 50) as int,
      );
      return {};
    }
    final profileMatch = RegExp(r'^/children/(\d+)$').firstMatch(path);
    if (profileMatch != null && method == 'DELETE') {
      final id = int.parse(profileMatch.group(1)!);
      final existing = await profiles.query(
        'profiles',
        where: 'id=? AND owner=?',
        whereArgs: [id, current.id],
      );
      if (existing.isEmpty) throw StateError('Profile not found');
      for (final source in UsageSource.values) {
        await usage.deleteForOwner('${current.id}:$id', source);
      }
      await profiles.transaction((txn) async {
        await txn.delete(
          'usage_alerts',
          where: 'owner=? AND child_id=?',
          whereArgs: [current.id, id],
        );
        await txn.delete(
          'profiles',
          where: 'id=? AND owner=?',
          whereArgs: [id, current.id],
        );
      });
      return {};
    }
    if (profileMatch != null && method == 'PATCH') {
      final id = int.parse(profileMatch.group(1)!);
      final existing = await profiles.query(
        'profiles',
        where: 'id=? AND owner=?',
        whereArgs: [id, current.id],
      );
      if (existing.isEmpty) throw StateError('Profile not found');
      final name = values['name'] ?? existing.first['name'];
      final age = values['age'] ?? existing.first['age'];
      final importance = values['importance'] ?? existing.first['importance'];
      if (name is! String ||
          name.trim().isEmpty ||
          age is! int ||
          age < 1 ||
          age > 17 ||
          importance is! int ||
          importance < 0 ||
          importance > 100) {
        throw ArgumentError('Invalid profile');
      }
      await profiles.update(
        'profiles',
        {'name': name.trim(), 'age': age, 'importance': importance},
        where: 'id=? AND owner=?',
        whereArgs: [id, current.id],
      );
      return {};
    }
    final match = RegExp(r'^/children/(\d+)/(activities|preferences)$')
        .firstMatch(path);
    if (match != null) {
      final id = int.parse(match.group(1)!);
      final rows = await profiles.query(
        'profiles',
        where: 'id = ? AND owner = ?',
        whereArgs: [id, current.id],
      );
      if (rows.isEmpty) throw StateError('Profile not found');
      if (match.group(2) == 'preferences' && method == 'PATCH') {
        await profiles.update(
          'profiles',
          {'preferences': jsonEncode(values)},
          where: 'id = ? AND owner = ?',
          whereArgs: [id, current.id],
        );
        return {};
      }
      final records = await usage.forOwner(
        '${current.id}:$id',
        UsageSource.demo,
        DateTime(2000),
        DateTime(2100),
      );
      return records.reversed
          .map(
            (e) => {
              'category': e.appId,
              'minutes': e.minutes,
              'occurred_at': e.day.toIso8601String().substring(0, 10),
              'source': 'demo',
            },
          )
          .toList();
    }
    throw UnsupportedError('Unsupported local operation');
  }
}
