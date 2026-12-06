// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';

class SyntheticBenchmark extends StatefulWidget {
  const SyntheticBenchmark({
    super.key,
    required this.arabic,
    required this.load,
  });
  final bool arabic;
  final Future<Map<String, dynamic>> Function() load;
  @override
  State<SyntheticBenchmark> createState() => _SyntheticBenchmarkState();
}

class _SyntheticBenchmarkState extends State<SyntheticBenchmark> {
  Map<String, dynamic>? result;
  bool busy = false, failed = false;
  String tr(String ar, String en) => widget.arabic ? ar : en;
  Future<void> evaluate() async {
    setState(() {
      busy = true;
      failed = false;
    });
    try {
      final data = await widget.load();
      if (data['synthetic'] != true) throw const FormatException();
      if (mounted) setState(() => result = data);
    } catch (_) {
      if (mounted) setState(() => failed = true);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            tr('اختبار بيانات خيالية', 'Fictional benchmark'),
            style: Theme.of(context).textTheme.titleMedium,
          ),
          TextButton(
            onPressed: busy ? null : evaluate,
            child: Text(
              tr('تقييم السيناريوهات الخيالية', 'Evaluate fictional scenarios'),
            ),
          ),
          if (failed) Text(tr('التقييم غير متاح.', 'Evaluation unavailable.')),
          if (result != null) ...[
            Text('${tr('الدقة', 'Precision')}: ${result!['precision']}'),
            Text('${tr('الاستدعاء', 'Recall')}: ${result!['recall']}'),
            Text('F1: ${result!['f1']}'),
            Text(
              '${tr('الإيجابيات الخاطئة', 'False-positive rate')}: ${result!['false_positive_rate']}',
            ),
            Text(
              tr(
                'هذه نتائج خيالية وليست دليلاً على الضرر أو تقييماً سريرياً.',
                'Fictional evaluation is not evidence of harm or clinical validation.',
              ),
            ),
          ],
        ],
      ),
    ),
  );
}
