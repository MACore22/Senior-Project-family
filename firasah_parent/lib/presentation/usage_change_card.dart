// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';

import '../domain/dashboard_summary.dart';
import '../domain/usage_change_indicator.dart';

class UsageChangeCard extends StatelessWidget {
  const UsageChangeCard({
    super.key,
    required this.summary,
    required this.arabic,
    this.policy = const UsageChangePolicy(),
    this.showDetailsAction = true,
  });
  final DashboardSummary summary;
  final bool arabic;
  final UsageChangePolicy policy;
  final bool showDetailsAction;
  String tr(String ar, String en) => arabic ? ar : en;
  @override
  Widget build(BuildContext context) {
    final total = summary.dailyMinutes.fold<int>(0, (a, b) => a + b);
    final indicator = summary.comparisonComplete
        ? policy.evaluate(
            currentMinutes: total,
            previousMinutes: summary.previousWeekMinutes,
          )
        : null;
    final String level;
    if (indicator == null) {
      level = tr('لا توجد بيانات كافية للمقارنة', 'Not enough baseline data');
    } else {
      level = switch (indicator.level) {
        UsageChangeLevel.low => tr(
          'أقل من حد الزيادة المتوسطة',
          'Below the medium increase threshold',
        ),
        UsageChangeLevel.medium => tr('زيادة متوسطة', 'Medium increase'),
        UsageChangeLevel.high => tr('زيادة مرتفعة', 'High increase'),
      };
    }
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              tr('مؤشر تغير الاستخدام', 'Usage change indicator'),
              style: Theme.of(context).textTheme.titleLarge,
            ),
            if (showDetailsAction)
              TextButton.icon(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => Scaffold(
                      appBar: AppBar(
                        title: Text(tr('مؤشرات الاستخدام', 'Usage indicators')),
                      ),
                      body: ListView(
                        padding: const EdgeInsets.all(16),
                        children: [
                          Text(
                            tr(
                              'مؤشر محسوب حالياً من بيانات تجريبية، وليس سجل تنبيهات تاريخياً.',
                              'Current indicator calculated from demo data; this is not a historical alert log.',
                            ),
                          ),
                          UsageChangeCard(
                            summary: summary,
                            arabic: arabic,
                            policy: policy,
                            showDetailsAction: false,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                icon: const Icon(Icons.info_outline),
                label: Text(tr('عرض مؤشر الاستخدام', 'View usage indicator')),
              ),
            const SizedBox(height: 8),
            Text(level, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            Text(
              tr(
                'الدقائق المخزنة في آخر ٧ أيام: $total؛ والسبعة السابقة: ${summary.previousWeekMinutes}. قد تكون البيانات غير مكتملة.',
                'Stored minutes in the last 7 days: $total; previous 7 days: ${summary.previousWeekMinutes}. Records may be incomplete.',
              ),
            ),
            if (indicator != null)
              Text(
                tr(
                  'التغير: ${indicator.percent.toStringAsFixed(0)}٪.',
                  'Change: ${indicator.percent.toStringAsFixed(0)}%.',
                ),
              ),
            const SizedBox(height: 8),
            Text(
              tr(
                'القواعد: زيادة ${policy.mediumPercent}٪ متوسطة و${policy.highPercent}٪ مرتفعة، مع ${policy.minimumBaselineMinutes} دقيقة على الأقل في فترة المقارنة.',
                'Rules: increases of ${policy.mediumPercent}% are medium and ${policy.highPercent}% high, with at least ${policy.minimumBaselineMinutes} minutes in the baseline.',
              ),
            ),
            const SizedBox(height: 8),
            Text(
              tr(
                'المصدر: بيانات تجريبية خيالية. هذا مؤشر حسابي لمراجعة الاستخدام، وليس دليلاً على ضرر أو تقييماً للطفل.',
                'Source: fictional demo data. This arithmetic indicator is for reviewing usage; it is not evidence of harm or an assessment of a child.',
              ),
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}
