// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';

class ConnectedSummary extends StatelessWidget {
  const ConnectedSummary({
    super.key,
    required this.records,
    required this.arabic,
    required this.now,
  });
  final List<dynamic> records;
  final bool arabic;
  final DateTime now;
  String tr(String ar, String en) => arabic ? ar : en;
  String day(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
  @override
  Widget build(BuildContext context) {
    final totals = <String, int>{};
    for (final item in records) {
      if (item is Map &&
          item['synthetic'] == true &&
          item['day'] is String &&
          item['minutes'] is int) {
        final key = item['day'] as String;
        totals[key] = (totals[key] ?? 0) + (item['minutes'] as int);
      }
    }
    final today = DateTime(now.year, now.month, now.day);
    String value(DateTime date) => totals[day(date)] == null
        ? tr('البيانات غير متاحة', 'Data unavailable')
        : '${totals[day(date)]} min';
    final yesterday = DateTime(today.year, today.month, today.day - 1);
    final last30 = totals.entries.where((e) {
      final parsed = DateTime.tryParse(e.key);
      return parsed != null &&
          !parsed.isBefore(DateTime(today.year, today.month, today.day - 29)) &&
          parsed.isBefore(DateTime(today.year, today.month, today.day + 1));
    }).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('${tr('اليوم', 'Today')}: ${value(today)}'),
        Text('${tr('أمس', 'Yesterday')}: ${value(yesterday)}'),
        Text(
          tr(
            'آخر ٧ أيام (الشرط تعني أن البيانات غير متاحة)',
            'Last 7 days (dash means data unavailable)',
          ),
        ),
        for (var i = 6; i >= 0; i--)
          Builder(
            builder: (context) {
              final d = DateTime(today.year, today.month, today.day - i);
              final minutes = totals[day(d)];
              return Row(
                children: [
                  Text(day(d)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: LinearProgressIndicator(
                      value: minutes == null ? 0 : (minutes / 720).clamp(0, 1),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(minutes == null ? '—' : '$minutes min'),
                ],
              );
            },
          ),
        Text(
          last30.isEmpty
              ? tr(
                  'آخر ٣٠ يوماً: البيانات غير متاحة',
                  'Last 30 days: Data unavailable',
                )
              : '${tr('إجمالي السجلات خلال ٣٠ يوماً', 'Recorded total in last 30 days')}: ${last30.fold<int>(0, (sum, e) => sum + e.value)} min',
        ),
        Text(
          tr(
            'تفاصيل التطبيقات غير متاحة في البيانات التجريبية.',
            'Application breakdown unavailable for these fixtures.',
          ),
        ),
        Text(
          tr(
            'الأيام المفقودة لا تعني عدم الاستخدام. هذه الأرقام خيالية وليست تقييماً للسلامة.',
            'Missing days do not mean zero usage. These figures are fictional and do not assess safety.',
          ),
        ),
      ],
    );
  }
}
