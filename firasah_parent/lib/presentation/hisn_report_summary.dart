// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';

import '../design/hisn_theme.dart';
import '../domain/local_report.dart';

class HisnReportSummary extends StatelessWidget {
  const HisnReportSummary({
    super.key,
    required this.report,
    required this.arabic,
    required this.exporting,
    required this.onPdf,
    required this.onCsv,
  });
  final LocalReport report;
  final bool arabic, exporting;
  final VoidCallback onPdf, onCsv;
  String tr(String ar, String en) => arabic ? ar : en;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final categories = report.categoryMinutes.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final max = report.dailyMinutes.fold<int>(0, (a, b) => a > b ? a : b);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 12),
        HisnWelcomeCard(
          title: tr('ملخص الاستخدام', 'Screen time summary'),
          subtitle: report.categoryMinutes.isNotEmpty
              ? '${hisnDuration(report.totalMinutes, arabic)} · ${tr('بيانات تجريبية', 'Demo data')}'
              : tr(
                  'لا تتوفر بيانات لهذه الفترة',
                  'No data is available for this period',
                ),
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
                  tr('كيف كانت الفترة؟', 'How was this period?'),
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: scheme.primary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 16),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final barWidth = report.days <= 7
                        ? (constraints.maxWidth / report.days).clamp(32.0, 90.0)
                        : 38.0;
                    return SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          for (var i = 0; i < report.days; i++)
                            Tooltip(
                              message:
                                  '${report.start.add(Duration(days: i)).toIso8601String().substring(0, 10)} · ${hisnDuration(report.dailyMinutes[i], arabic)}${report.dailyComplete[i] ? '' : ' · ${tr('غير مكتمل', 'incomplete')}'}',
                              child: SizedBox(
                                width: barWidth,
                                child: Column(
                                  children: [
                                    SizedBox(
                                      height: 130,
                                      child: Align(
                                        alignment: Alignment.bottomCenter,
                                        child: Container(
                                          width: (barWidth * .48).clamp(
                                            14.0,
                                            32.0,
                                          ),
                                          height: max == 0
                                              ? 4
                                              : 5 +
                                                    120 *
                                                        report.dailyMinutes[i] /
                                                        max,
                                          decoration: BoxDecoration(
                                            color: report.dailyComplete[i]
                                                ? (i == report.days - 1
                                                      ? scheme.primary
                                                      : HisnColors.mint)
                                                : scheme.outlineVariant,
                                            borderRadius: BorderRadius.circular(
                                              9,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 5),
                                    Text(
                                      '${report.start.add(Duration(days: i)).day}',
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
                    );
                  },
                ),
                const SizedBox(height: 10),
                Text(
                  tr(
                    'الأيام غير المكتملة تظهر بلون محايد؛ اضغط على العمود للتفاصيل.',
                    'Incomplete days appear neutral; tap a bar for details.',
                  ),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tr('ملاحظة بسيطة', 'A simple observation'),
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: scheme.primary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  report.changePercent == null
                      ? tr(
                          'لا توجد بيانات كافية للمقارنة بعد.',
                          'There is not enough data for a comparison yet.',
                        )
                      : tr(
                          'تغير وقت الاستخدام بنسبة ${report.changePercent!.toStringAsFixed(0)}٪ مقارنة بالفترة السابقة.',
                          'Usage changed by ${report.changePercent!.toStringAsFixed(0)}% compared with the previous period.',
                        ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        Card(
          child: ExpansionTile(
            title: Text(tr('تفاصيل ومصدر البيانات', 'Details and data source')),
            subtitle: Text(
              tr('مقارنة وفئات الاستخدام', 'Comparison and categories'),
            ),
            children: [
              ListTile(
                title: Text(tr('الدقائق المخزنة', 'Stored minutes')),
                trailing: Text(hisnDuration(report.totalMinutes, arabic)),
              ),
              ListTile(
                title: Text(tr('الفترة السابقة', 'Previous period')),
                trailing: Text(hisnDuration(report.previousMinutes, arabic)),
              ),
              ListTile(
                title: Text(tr('التغير', 'Change')),
                trailing: Text(
                  report.changePercent == null
                      ? tr('غير متاح', 'Unavailable')
                      : '${report.changePercent!.toStringAsFixed(1)}%',
                ),
              ),
              if (categories.isEmpty)
                ListTile(
                  title: Text(tr('لا توجد سجلات نشاط.', 'No stored activity.')),
                ),
              for (final category in categories)
                ListTile(
                  title: Text(category.key),
                  trailing: Text(hisnDuration(category.value, arabic)),
                ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  tr(
                    'بيانات خيالية محفوظة محلياً؛ الأيام المفقودة قد تكون غير مكتملة.',
                    'Fictional local data; missing days may be incomplete.',
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 10,
          runSpacing: 8,
          children: [
            FilledButton.icon(
              onPressed: exporting ? null : onPdf,
              icon: const Icon(Icons.picture_as_pdf_outlined),
              label: Text(tr('تصدير PDF', 'Export PDF')),
            ),
            OutlinedButton.icon(
              onPressed: exporting ? null : onCsv,
              icon: const Icon(Icons.table_chart_outlined),
              label: Text(tr('تصدير CSV', 'Export CSV')),
            ),
          ],
        ),
      ],
    );
  }
}
