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
  String? modelNumber(String key, int places) {
    final model = result?['model'];
    if (model is! Map || model[key] is! num) return null;
    return (model[key] as num).toStringAsFixed(places);
  }

  String? modelLabel() {
    final model = result?['model'];
    return model is Map ? model['risk'] as String? : null;
  }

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
            if (modelNumber('baseline_minutes', 1) != null)
              Text(
                '${tr('المعدل المرجعي', 'Baseline')}: ${modelNumber('baseline_minutes', 1)} ${tr('دقيقة يومياً', 'min/day')}',
              ),
            if (modelNumber('observed_minutes', 1) != null)
              Text(
                '${tr('الوقت الملحوظ', 'Observed')}: ${modelNumber('observed_minutes', 1)} ${tr('دقيقة', 'min')}',
              ),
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
            if (result?['rule_indicator'] is String)
              Text('${tr('القاعدة', 'Rule')}: ${result!['rule_indicator']}'),
            if (modelLabel() != null)
              Text('${tr('النموذج', 'Model')}: ${modelLabel()}'),
            if (modelNumber('anomaly_score', 3) != null)
              Text(
                '${tr('درجة الاختلاف الإحصائي', 'Statistical anomaly score')}: ${modelNumber('anomaly_score', 3)}',
              ),
            Text(
              tr(
                'يعتمد المؤشر على تغير الوقت والنموذج الإحصائي، ولا يقيس المحتوى.',
                'The indicator combines time changes and a statistical model; it does not inspect content.',
              ),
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
