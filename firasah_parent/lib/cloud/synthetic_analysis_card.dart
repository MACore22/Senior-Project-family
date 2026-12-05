// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';

class SyntheticAnalysisCard extends StatefulWidget {
  const SyntheticAnalysisCard({
    super.key,
    required this.arabic,
    required this.load,
    this.childLabel,
  });
  final bool arabic;
  final String? childLabel;
  final Future<Map<String, dynamic>> Function() load;
  @override
  State<SyntheticAnalysisCard> createState() => _SyntheticAnalysisCardState();
}

class _SyntheticAnalysisCardState extends State<SyntheticAnalysisCard> {
  Map<String, dynamic>? result;
  bool busy = false, failed = false;
  String tr(String ar, String en) => widget.arabic ? ar : en;

  Future<void> analyze() async {
    setState(() {
      busy = true;
      failed = false;
    });
    try {
      final value = await widget.load();
      if (value['synthetic'] != true) throw const FormatException();
      result = value;
    } catch (_) {
      failed = true;
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (widget.childLabel != null) Text(widget.childLabel!),
          Text(tr('تحليل بيانات خيالية فقط', 'Fictional data analysis only')),
          TextButton(
            onPressed: busy ? null : analyze,
            child: Text(
              tr('تحليل الاستخدام الخيالي', 'Analyze fictional usage'),
            ),
          ),
          if (failed)
            Text(tr('التحليل غير متاح حالياً.', 'Analysis is unavailable.')),
          if (result?['status'] == 'ready') ...[
            Text(
              result?['weekly_change_percent'] == null
                  ? tr(
                      'لا يمكن حساب نسبة التغير من خط أساس صفري.',
                      'Change percentage is unavailable with a zero baseline.',
                    )
                  : '${tr('تغير المتوسط الأسبوعي', 'Weekly average change')}: ${result!['weekly_change_percent']}%',
            ),
            Text(
              '${tr('مؤشر الاستخدام', 'Usage indicator')}: ${result!['indicator']}',
            ),
            Text(
              tr(
                'المؤشرات ليست دليلاً على الضرر. يُنصح بحوار داعم.',
                'Usage indicators are not proof of harm. Consider a supportive conversation.',
              ),
            ),
          ] else if (result != null)
            Text(
              tr(
                'لا توجد بيانات متصلة كافية للتحليل.',
                'Not enough continuous data for analysis.',
              ),
            ),
        ],
      ),
    ),
  );
}
