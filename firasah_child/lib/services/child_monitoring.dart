import 'package:flutter/services.dart';

import 'usage_sessions.dart';

import 'package:sqflite/sqflite.dart';
import 'package:firasah_parent/data/sqlite_account_repository.dart';
import 'package:firasah_parent/data/sqlite_usage_repository.dart';
import 'package:firasah_parent/domain/account_repository.dart';
import 'package:firasah_parent/domain/usage_repository.dart';

class MonitoringStatus {
  const MonitoringStatus({
    required this.enabled,
    required this.access,
    required this.available,
  });
  final bool enabled, access, available;
  bool get active => enabled && access && available;
}

/// Manual local collection only. Guardian confirmation is a prototype
/// self-attestation, not identity verification or a production consent system.
class ChildMonitoring {
  ChildMonitoring._(this.accounts, this.usage);
  static const channel = MethodChannel('firasah/usage');
  final SqliteAccountRepository accounts;
  final SqliteUsageRepository usage;
  static Future<ChildMonitoring> open(
    SqliteAccountRepository accounts,
    SqliteUsageRepository usage,
  ) async {
    await accounts.db.execute(
      'CREATE TABLE IF NOT EXISTS monitoring_settings (owner TEXT PRIMARY KEY, enabled INTEGER NOT NULL)',
    );
    await accounts.db.execute(
      'CREATE TABLE IF NOT EXISTS android_usage_sessions (owner TEXT NOT NULL, app TEXT NOT NULL, start_ms INTEGER NOT NULL, end_ms INTEGER NOT NULL, PRIMARY KEY(owner, app, start_ms, end_ms))',
    );
    await accounts.db.execute(
      'CREATE TABLE IF NOT EXISTS android_usage_metadata (owner TEXT PRIMARY KEY, refreshed TEXT NOT NULL)',
    );
    await accounts.db.execute(
      'CREATE TABLE IF NOT EXISTS android_app_labels (owner TEXT NOT NULL, app TEXT NOT NULL, label TEXT NOT NULL, PRIMARY KEY(owner, app))',
    );
    return ChildMonitoring._(accounts, usage);
  }

  Future<void> _requireChild(String owner) async {
    final session = await accounts.restoreSession();
    if (session == null ||
        session.id != owner ||
        session.role != AccountRole.child) {
      throw StateError('Child session required');
    }
  }

  Future<MonitoringStatus> status(String owner) async {
    await _requireChild(owner);
    final rows = await accounts.db.query(
      'monitoring_settings',
      where: 'owner = ?',
      whereArgs: [owner],
      limit: 1,
    );
    final enabled = rows.isNotEmpty && rows.single['enabled'] == 1;
    try {
      final access = await channel.invokeMethod<bool>('hasAccess') ?? false;
      return MonitoringStatus(
        enabled: enabled,
        access: access,
        available: true,
      );
    } on MissingPluginException {
      return MonitoringStatus(
        enabled: enabled,
        access: false,
        available: false,
      );
    } on PlatformException {
      return MonitoringStatus(
        enabled: enabled,
        access: false,
        available: false,
      );
    }
  }

  Future<void> openSettings(
    String owner, {
    required bool guardianConfirmed,
  }) async {
    await _requireChild(owner);
    if (!guardianConfirmed) throw StateError('Guardian confirmation required');
    await channel.invokeMethod<void>('openSettings');
  }

  Future<void> enable(String owner, {required bool guardianConfirmed}) async {
    await _requireChild(owner);
    if (!guardianConfirmed) throw StateError('Guardian confirmation required');
    final current = await status(owner);
    if (!current.available || !current.access) {
      throw StateError('Android usage access is required');
    }
    await accounts.db.insert('monitoring_settings', {
      'owner': owner,
      'enabled': 1,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> disable(String owner) async {
    await _requireChild(owner);
    await accounts.db.insert('monitoring_settings', {
      'owner': owner,
      'enabled': 0,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<List<UsageSession>> sessions(String owner) async {
    await _requireChild(owner);
    final rows = await accounts.db.query(
      'android_usage_sessions',
      where: 'owner = ?',
      whereArgs: [owner],
      orderBy: 'start_ms DESC',
    );
    return rows
        .map(
          (r) => UsageSession(
            r['app'] as String,
            DateTime.fromMillisecondsSinceEpoch(r['start_ms'] as int),
            DateTime.fromMillisecondsSinceEpoch(r['end_ms'] as int),
          ),
        )
        .toList();
  }

  Future<DateTime?> lastRefresh(String owner) async {
    await _requireChild(owner);
    final rows = await accounts.db.query(
      'android_usage_metadata',
      where: 'owner = ?',
      whereArgs: [owner],
    );
    return rows.isEmpty
        ? null
        : DateTime.tryParse(rows.first['refreshed'] as String);
  }

  Future<Map<String, String>> labels(String owner) async {
    await _requireChild(owner);
    final rows = await accounts.db.query(
      'android_app_labels',
      where: 'owner = ?',
      whereArgs: [owner],
    );
    return {for (final r in rows) r['app'] as String: r['label'] as String};
  }

  Future<void> deleteData(String owner) async {
    await _requireChild(owner);
    await usage.deleteForOwner(owner, UsageSource.androidUsageStats);
    await accounts.db.transaction((tx) async {
      for (final table in [
        'android_usage_sessions',
        'android_usage_metadata',
        'android_app_labels',
      ]) {
        await tx.delete(table, where: 'owner = ?', whereArgs: [owner]);
      }
    });
  }

  Future<int> refresh(String owner, {bool includeEvents = false}) async {
    final current = await status(owner);
    if (!current.active) {
      throw StateError(
        'Monitoring is disabled or Android access is unavailable',
      );
    }
    final response = await channel.invokeMapMethod<String, dynamic>(
      'queryToday',
      {'includeEvents': includeEvents},
    );
    final days = response?['days'] ?? [response];
    if (days is! List) {
      throw const FormatException('Invalid Android usage response');
    }
    final records = <UsageRecord>[];
    for (final entry in days) {
      if (entry is! Map) {
        throw const FormatException('Invalid Android usage day');
      }
      final dayText = entry['day'];
      final apps = entry['apps'];
      if (dayText is! String ||
          !RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(dayText) ||
          apps is! List) {
        throw const FormatException('Invalid Android usage response');
      }
      final day = DateTime.tryParse(dayText);
      if (day == null || day.toIso8601String().substring(0, 10) != dayText) {
        throw const FormatException('Invalid usage date');
      }
      for (final item in apps) {
        if (item is! Map ||
            item['package'] is! String ||
            item['foregroundMillis'] is! int) {
          throw const FormatException('Invalid Android usage item');
        }
        final package = item['package'] as String;
        final millis = item['foregroundMillis'] as int;
        if (package.isEmpty || millis < 0 || millis > 90000000) {
          throw const FormatException('Invalid usage duration');
        }
        if (millis >= 60000) {
          records.add(
            UsageRecord(
              ownerId: owner,
              day: day,
              appId: package,
              minutes: millis ~/ 60000,
              source: UsageSource.androidUsageStats,
            ),
          );
        }
      }
    }
    final events = <UsageEvent>[];
    final rawEvents = includeEvents ? (response?['events']) : null;
    if (rawEvents != null) {
      if (rawEvents is! List) throw const FormatException('Invalid events');
      for (final item in rawEvents) {
        if (item is! Map ||
            item['package'] is! String ||
            item['timestamp'] is! int ||
            !['resume', 'pause', 'boundary'].contains(item['type'])) {
          throw const FormatException('Invalid event');
        }
        final type = item['type'];
        events.add(
          UsageEvent(
            type == 'boundary' ? '' : item['package'] as String,
            DateTime.fromMillisecondsSinceEpoch(item['timestamp'] as int),
            type == 'resume',
          ),
        );
      }
    }
    final paired = pairUsageEvents(events);
    final rawLabels = response?['labels'];
    // The user may have disabled monitoring or revoked access while Android
    // was responding. Recheck before storing anything.
    if (!(await status(owner)).active) {
      throw StateError('Monitoring was disabled or access was revoked');
    }
    // An empty response may mean unavailable data, not zero usage: retain old rows.
    if (records.isNotEmpty) await usage.upsertAll(records);
    await accounts.db.transaction((tx) async {
      for (final session in paired) {
        await tx.insert('android_usage_sessions', {
          'owner': owner,
          'app': session.package,
          'start_ms': session.start.millisecondsSinceEpoch,
          'end_ms': session.end.millisecondsSinceEpoch,
        }, conflictAlgorithm: ConflictAlgorithm.ignore);
      }
      if (rawLabels is Map) {
        for (final entry in rawLabels.entries) {
          if (entry.key is String &&
              entry.value is String &&
              (entry.value as String).isNotEmpty) {
            await tx.insert('android_app_labels', {
              'owner': owner,
              'app': entry.key,
              'label': entry.value,
            }, conflictAlgorithm: ConflictAlgorithm.replace);
          }
        }
      }
      await tx.insert('android_usage_metadata', {
        'owner': owner,
        'refreshed': DateTime.now().toIso8601String(),
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    });
    return records.length;
  }
}
