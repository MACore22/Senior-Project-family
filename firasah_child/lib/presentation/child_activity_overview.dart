// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:firasah_parent/domain/dashboard_summary.dart';
import 'package:firasah_parent/domain/usage_repository.dart';

class ChildActivityOverview extends StatelessWidget {
  const ChildActivityOverview({
    super.key,
    required this.records,
    required this.owner,
    required this.arabic,
  });
  final List<UsageRecord> records;
  final String owner;
  final bool arabic;
  String tr(String ar, String en) => arabic ? ar : en;
  @override
  Widget build(BuildContext context) {
    final summary = DashboardSummary.fromRecords(
      records,
      DateTime.now(),
      expectedOwners: {owner},
    );
    final maxValue = summary.dailyMinutes.fold<int>(0, (a, b) => a > b ? a : b);
    final categories = summary.appMinutes.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              tr('نشاط تجريبي خلال الأسبوع', 'Weekly demo activity'),
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(
              tr(
                'هذه أرقام خيالية وليست من جهازك.',
                'These numbers are fictional, not from your device.',
              ),
            ),
            const SizedBox(height: 12),
            Semantics(
              label: tr(
                'الدقائق اليومية من الأقدم إلى الأحدث',
                'Daily minutes from oldest to newest',
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (var i = 0; i < 7; i++)
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 3),
                        child: Column(
                          children: [
                            Text(
                              summary.dailyComplete[i]
                                  ? '${summary.dailyMinutes[i]}'
                                  : '—',
                              style: Theme.of(context).textTheme.labelSmall,
                            ),
                            const SizedBox(height: 4),
                            Container(
                              height: maxValue == 0
                                  ? 4
                                  : 4 + 60 * summary.dailyMinutes[i] / maxValue,
                              decoration: BoxDecoration(
                                color: summary.dailyComplete[i]
                                    ? i == 6
                                          ? Theme.of(context)
                                                .colorScheme
                                                .primary
                                          : const Color(0xffb8e6c1)
                                    : Theme.of(context)
                                          .colorScheme
                                          .outlineVariant,
                                borderRadius: BorderRadius.circular(6),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              tr(
                'الأقدم ← الأحدث · الأيام غير المكتملة تظهر بشرطة',
                'Oldest to newest · incomplete days show a dash',
              ),
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 16),
            Text(
              tr('فئات تجريبية', 'Sample categories'),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            if (categories.isEmpty)
              Text(tr('لا توجد سجلات هذا الأسبوع.', 'No records this week.'))
            else
              for (final e in categories.take(3))
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Row(
                    children: [
                      Expanded(child: Text(e.key)),
                      Text('${e.value} ${tr('د', 'min')}'),
                    ],
                  ),
                ),
          ],
        ),
      ),
    );
  }
}
