// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:firasah_parent/data/sqlite_usage_repository.dart';
import 'package:firasah_parent/design/hisn_theme.dart';
import 'package:firasah_parent/domain/usage_repository.dart';

import '../services/child_monitoring.dart';
import 'android_usage_summary.dart';
import 'child_activity_overview.dart';

class ChildActivityPage extends StatelessWidget {
  const ChildActivityPage({
    super.key,
    required this.repository,
    required this.monitoring,
    required this.owner,
    required this.arabic,
    required this.status,
    required this.onPermissions,
  });
  final SqliteUsageRepository repository;
  final ChildMonitoring monitoring;
  final String owner, status;
  final bool arabic;
  final VoidCallback onPermissions;
  String tr(String ar, String en) => arabic ? ar : en;

  @override
  Widget build(BuildContext context) => FutureBuilder<List<UsageRecord>>(
    future: repository.forOwner(
      owner,
      UsageSource.androidUsageStats,
      DateTime(2000),
      DateTime(2100),
    ),
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return Center(
          child: Text(tr('تعذر تحميل النشاط.', 'Could not load activity.')),
        );
      }
      if (!snapshot.hasData) {
        return const Center(child: CircularProgressIndicator());
      }
      final records = snapshot.data!;
      final now = DateTime.now();
      final days = List.generate(
        7,
        (i) => DateTime(now.year, now.month, now.day - 6 + i),
      );
      final values = List<int>.filled(7, 0);
      final present = List<bool>.filled(7, false);
      final apps = <String, int>{};
      for (final record in records) {
        for (var i = 0; i < days.length; i++) {
          final day = days[i];
          if (record.day.year == day.year &&
              record.day.month == day.month &&
              record.day.day == day.day) {
            values[i] += record.minutes;
            present[i] = true;
            apps.update(
              record.appId,
              (value) => value + record.minutes,
              ifAbsent: () => record.minutes,
            );
          }
        }
      }
      final max = values.fold<int>(0, (a, b) => a > b ? a : b);
      final sorted = apps.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value));
      final scheme = Theme.of(context).colorScheme;
      return ListView(
        padding: const EdgeInsets.fromLTRB(22, 16, 22, 24),
        children: [
          HisnWelcomeCard(
            title: tr('شوف وقتك بطريقتك', 'Explore your time'),
            subtitle: present.last
                ? '${tr('اليوم', 'Today')}: ${hisnDuration(values.last, arabic)}'
                : tr('بيانات اليوم غير متاحة', 'Today’s data is unavailable'),
            icon: Icons.insights_rounded,
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tr('آخر ٧ أيام', 'Last 7 days'),
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: scheme.primary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 14),
                  if (present.any((value) => value))
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        for (var i = 0; i < 7; i++)
                          Expanded(
                            child: Tooltip(
                              message:
                                  '${days[i].month}/${days[i].day} · ${present[i] ? hisnDuration(values[i], arabic) : tr('غير متاح', 'Unavailable')}',
                              child: Column(
                                children: [
                                  SizedBox(
                                    height: 100,
                                    child: Align(
                                      alignment: Alignment.bottomCenter,
                                      child: Container(
                                        width: 20,
                                        height: max == 0
                                            ? 4
                                            : 4 + 90 * values[i] / max,
                                        decoration: BoxDecoration(
                                          color: present[i]
                                              ? (i == 6
                                                    ? scheme.primary
                                                    : HisnColors.mint)
                                              : scheme.outlineVariant,
                                          borderRadius: BorderRadius.circular(
                                            8,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 5),
                                  Text(
                                    '${days[i].day}',
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodySmall,
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                  if (present.any((value) => value)) const SizedBox(height: 8),
                  Text(
                    tr(
                      present.any((value) => value)
                          ? 'الأيام الرمادية لا تتوفر لها بيانات.'
                          : 'لا تتوفر بيانات هذا الأسبوع بعد.',
                      present.any((value) => value)
                          ? 'Gray days have no available data.'
                          : 'No data is available for this week yet.',
                    ),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tr('وين راح الوقت؟', 'Where did the time go?'),
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: scheme.primary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  if (sorted.isEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        tr(
                          'لا تتوفر بيانات التطبيقات بعد.',
                          'App data is not available yet.',
                        ),
                      ),
                    )
                  else
                    FutureBuilder<Map<String, String>>(
                      future: monitoring.labels(owner),
                      builder: (context, labels) => Column(
                        children: [
                          for (final app in sorted.take(3))
                            ListTile(
                              dense: true,
                              title: Text(labels.data?[app.key] ?? app.key),
                              trailing: Text(hisnDuration(app.value, arabic)),
                            ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
          Card(
            child: ListTile(
              leading: Icon(Icons.shield_outlined, color: scheme.primary),
              title: Text(status),
              subtitle: Text(
                tr(
                  'عرض خيارات الإذن والخصوصية',
                  'View permission and privacy options',
                ),
              ),
              onTap: onPermissions,
            ),
          ),
          ExpansionTile(
            title: Text(tr('تفاصيل استخدام الجهاز', 'Device usage details')),
            children: [
              AndroidUsageSummary(
                repository: repository,
                owner: owner,
                arabic: arabic,
                monitoring: monitoring,
              ),
            ],
          ),
          ExpansionTile(
            title: Text(tr('نشاط تجريبي', 'Demo activity')),
            children: [
              FutureBuilder<List<UsageRecord>>(
                future: repository.forOwner(
                  owner,
                  UsageSource.demo,
                  DateTime(2000),
                  DateTime(2100),
                ),
                builder: (context, demo) {
                  if (demo.hasError) {
                    return Text(
                      tr(
                        'تعذر تحميل النشاط التجريبي.',
                        'Could not load demo activity.',
                      ),
                    );
                  }
                  if (!demo.hasData) return const CircularProgressIndicator();
                  final items = demo.data!;
                  if (items.isEmpty) {
                    return Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(
                        tr(
                          'لا توجد بيانات تجريبية لهذا الحساب.',
                          'No demo activity for this account.',
                        ),
                      ),
                    );
                  }
                  return Column(
                    children: [
                      Text(
                        tr(
                          'بيانات تجريبية خيالية',
                          'Fictional activity · DEMO DATA',
                        ),
                      ),
                      ChildActivityOverview(
                        records: items,
                        owner: owner,
                        arabic: arabic,
                      ),
                      ExpansionTile(
                        title: Text(tr('السجل', 'History')),
                        children: [
                          for (final r in items.reversed.take(30))
                            ListTile(
                              title: Text(
                                '${r.appId} · ${hisnDuration(r.minutes, arabic)}',
                              ),
                              subtitle: Text(
                                r.day.toIso8601String().substring(0, 10),
                              ),
                            ),
                        ],
                      ),
                    ],
                  );
                },
              ),
            ],
          ),
        ],
      );
    },
  );
}
