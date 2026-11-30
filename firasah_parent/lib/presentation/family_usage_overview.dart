// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';

import '../domain/dashboard_summary.dart';

class FamilyUsageOverview extends StatelessWidget {
  const FamilyUsageOverview({
    super.key,
    required this.summary,
    required this.arabic,
  });
  final DashboardSummary summary;
  final bool arabic;
  String tr(String ar, String en) => arabic ? ar : en;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final values = summary.dailyMinutes;
    final maxValue = values.fold<int>(0, (a, b) => a > b ? a : b);
    final apps = summary.appMinutes.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final change = summary.changePercent;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              tr('نظرة على النشاط التجريبي', 'Demo activity overview'),
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 6),
            Text(
              tr(
                'بيانات خيالية محفوظة على هذا الجهاز، وليست مراقبة فعلية.',
                'Fictional data stored on this device; no live monitoring.',
              ),
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 24,
              runSpacing: 12,
              children: [
                _Metric(
                  label: tr('اليوم', 'Today'),
                  value: summary.dailyComplete.last
                      ? '${summary.todayMinutes} ${tr('د', 'min')}'
                      : '—',
                ),
                _Metric(
                  label: tr('المتوسط الأسبوعي', 'Weekly average'),
                  value: summary.dailyComplete.every((complete) => complete)
                      ? '${summary.weeklyAverageMinutes.toStringAsFixed(0)} ${tr('د / يوم', 'min / day')}'
                      : '—',
                ),
                _Metric(
                  label: tr('مقارنة بالأسبوع السابق', 'Previous week'),
                  value: change == null
                      ? tr('لا توجد بيانات كافية', 'No baseline')
                      : '${change >= 0 ? '+' : ''}${change.toStringAsFixed(0)}%',
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              tr(
                'المتوسط مجموع دقائق الملفات لكل يوم خلال أسبوع. تُعرض الأيام غير المكتملة بشرطة. أوقات الاستخدام الليلي غير متاحة.',
                'The average combines profiles over seven days. Incomplete days show a dash. Nighttime usage is unavailable.',
              ),
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 20),
            Text(
              tr('آخر ٧ أيام', 'Last 7 days'),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            Semantics(
              label: tr(
                'دقائق الاستخدام لكل يوم من الأقدم إلى الأحدث',
                'Daily minutes from oldest to newest',
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (var i = 0; i < values.length; i++)
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 3),
                        child: Column(
                          children: [
                            Text(
                              summary.dailyComplete[i] ? '${values[i]}' : '—',
                              style: Theme.of(context).textTheme.labelSmall,
                            ),
                            const SizedBox(height: 4),
                            Container(
                              height: maxValue == 0
                                  ? 4
                                  : 4 + 70 * values[i] / maxValue,
                              decoration: BoxDecoration(
                                color:
                                    !summary.dailyComplete[i] || values[i] == 0
                                    ? scheme.outlineVariant
                                    : scheme.primary,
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
              tr('الأقدم ← الأحدث · الدقائق', 'Oldest to newest · minutes'),
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 16),
            Text(
              tr('أكثر التطبيقات استخداماً', 'Most-used applications'),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            if (apps.isEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  tr(
                    'لا توجد بيانات نشاط لهذه الفترة.',
                    'No activity for this period.',
                  ),
                ),
              )
            else
              for (final app in apps.take(3))
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Row(
                    children: [
                      Expanded(child: Text(app.key)),
                      Text('${app.value} ${tr('د', 'min')}'),
                    ],
                  ),
                ),
          ],
        ),
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({required this.label, required this.value});
  final String label, value;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: Theme.of(context).textTheme.bodySmall),
      const SizedBox(height: 4),
      Text(value, style: Theme.of(context).textTheme.titleMedium),
    ],
  );
}
