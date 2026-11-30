// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:firasah_parent/data/sqlite_usage_repository.dart';
import 'package:firasah_parent/domain/usage_repository.dart';
import 'package:firasah_parent/design/hisn_theme.dart';

import '../services/child_monitoring.dart';
import '../services/usage_sessions.dart';

class AndroidUsageSummary extends StatelessWidget {
  const AndroidUsageSummary({
    super.key,
    required this.repository,
    required this.owner,
    required this.arabic,
    required this.monitoring,
    this.compact = false,
    this.onOpen,
  });
  final SqliteUsageRepository repository;
  final String owner;
  final bool arabic;
  final ChildMonitoring monitoring;
  final bool compact;
  final VoidCallback? onOpen;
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
        return Text(
          tr('تعذر تحميل بيانات أندرويد.', 'Could not load Android usage.'),
        );
      }
      if (!snapshot.hasData) return const CircularProgressIndicator();
      final records = snapshot.data!;
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final yesterday = DateTime(today.year, today.month, today.day - 1);
      int total(DateTime start, DateTime end) => records
          .where((r) => !r.day.isBefore(start) && r.day.isBefore(end))
          .fold(0, (n, r) => n + r.minutes);
      bool has(DateTime start, DateTime end) =>
          records.any((r) => !r.day.isBefore(start) && r.day.isBefore(end));
      String show(DateTime start, DateTime end) => has(start, end)
          ? '${total(start, end)} ${tr('دقيقة', 'min')}'
          : tr('البيانات غير متاحة', 'Data unavailable');
      final week = DateTime(today.year, today.month, today.day - 6);
      final end = DateTime(today.year, today.month, today.day + 1);
      final totals = <String, int>{};
      for (final r in records.where(
        (r) => !r.day.isBefore(week) && r.day.isBefore(end),
      )) {
        totals[r.appId] = (totals[r.appId] ?? 0) + r.minutes;
      }
      final sorted = totals.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value));
      final daysRecorded = records
          .where((r) => !r.day.isBefore(week) && r.day.isBefore(end))
          .map((r) => r.day)
          .toSet()
          .length;
      if (compact) {
        final available = has(today, end);
        return Card(
          child: InkWell(
            borderRadius: BorderRadius.circular(22),
            onTap: onOpen,
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tr('وقتي على الجهاز اليوم', 'My time today'),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  Text(
                    available
                        ? hisnDuration(total(today, end), arabic)
                        : tr('البيانات غير متاحة', 'Data unavailable'),
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ),
                  Text(
                    tr(
                      'وقت التطبيقات على هذا الجهاز',
                      'Foreground app time on this device',
                    ),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ),
        );
      }
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                tr(
                  'استخدام أندرويد المحفوظ · بيانات حقيقية',
                  'Stored Android usage · device data',
                ),
                style: Theme.of(context).textTheme.titleMedium,
              ),
              Text('${tr('اليوم', 'Today')}: ${show(today, end)}'),
              Text('${tr('أمس', 'Yesterday')}: ${show(yesterday, today)}'),
              Text(
                '${tr('آخر ٧ أيام مسجلة', 'Last 7 days recorded')}: ${show(week, end)}',
              ),
              if (daysRecorded > 0)
                Text(
                  '${tr('متوسط الأيام المسجلة', 'Average per recorded day')}: ${(total(week, end) / daysRecorded).round()} min ($daysRecorded/7)',
                ),
              for (var i = 0; i < 7; i++)
                Builder(
                  builder: (context) {
                    final day = DateTime(
                      today.year,
                      today.month,
                      today.day - 6 + i,
                    );
                    final next = DateTime(day.year, day.month, day.day + 1);
                    final value = total(day, next);
                    final present = has(day, next);
                    return Row(
                      children: [
                        Text(day.toIso8601String().substring(5, 10)),
                        const SizedBox(width: 8),
                        Expanded(
                          child: LinearProgressIndicator(
                            value: present ? (value / 720).clamp(0, 1) : 0,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          present
                              ? '$value min'
                              : tr('غير متاح', 'Unavailable'),
                        ),
                      ],
                    );
                  },
                ),
              Text(
                tr(
                  'المدد للتطبيقات في المقدمة، وقد تكون السجلات غير مكتملة ولا تمثل وقت تشغيل الشاشة.',
                  'Foreground app durations; records may be incomplete and are not physical screen-on time.',
                ),
                style: Theme.of(context).textTheme.bodySmall,
              ),
              FutureBuilder(
                future: Future.wait([
                  monitoring.labels(owner),
                  monitoring.sessions(owner),
                ]),
                builder: (context, snapshot) {
                  if (!snapshot.hasData) return const SizedBox.shrink();
                  final labels = snapshot.data![0] as Map<String, String>;
                  final sessions = snapshot.data![1] as List<UsageSession>;
                  final recent = sessions
                      .where((s) => s.end.isAfter(week))
                      .toList();
                  final minutes = recent
                      .fold<Duration>(
                        Duration.zero,
                        (sum, s) => sum + s.nighttime,
                      )
                      .inMinutes;
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (sorted.isNotEmpty)
                        Text(
                          '${tr('الأكثر استخداماً', 'Most used')}: ${labels[sorted.first.key] ?? sorted.first.key} · ${sorted.first.value} min',
                        ),
                      Text(
                        recent.isEmpty
                            ? tr(
                                'الجلسات الليلية: البيانات غير متاحة',
                                'Nighttime sessions: data unavailable',
                              )
                            : '${tr('الجلسات الليلية المرصودة', 'Observed nighttime sessions')} (22:00–06:00): $minutes min',
                      ),
                      if (recent.isNotEmpty)
                        Text(
                          tr(
                            'جلسات مرصودة فقط؛ قد تكون البيانات غير مكتملة.',
                            'Observed sessions only; event data can be incomplete.',
                          ),
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      );
    },
  );
}
