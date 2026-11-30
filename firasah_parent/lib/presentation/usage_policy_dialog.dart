// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';

import '../domain/usage_change_indicator.dart';

class UsagePolicyDialog extends StatefulWidget {
  const UsagePolicyDialog({
    super.key,
    required this.initial,
    required this.arabic,
    required this.onSave,
  });
  final UsageChangePolicy initial;
  final bool arabic;
  final Future<void> Function(UsageChangePolicy) onSave;
  @override
  State<UsagePolicyDialog> createState() => _UsagePolicyDialogState();
}

class _UsagePolicyDialogState extends State<UsagePolicyDialog> {
  late final TextEditingController medium, high, baseline;
  String? message;
  bool saving = false;
  String tr(String ar, String en) => widget.arabic ? ar : en;
  @override
  void initState() {
    super.initState();
    medium = TextEditingController(
      text: widget.initial.mediumPercent.toString(),
    );
    high = TextEditingController(text: widget.initial.highPercent.toString());
    baseline = TextEditingController(
      text: widget.initial.minimumBaselineMinutes.toString(),
    );
  }

  @override
  void dispose() {
    medium.dispose();
    high.dispose();
    baseline.dispose();
    super.dispose();
  }

  Future<void> save() async {
    final m = double.tryParse(medium.text), h = double.tryParse(high.text);
    final b = int.tryParse(baseline.text);
    if (m == null || h == null || b == null) {
      setState(
        () => message = tr('أدخل أرقاماً صحيحة.', 'Enter valid numbers.'),
      );
      return;
    }
    final next = UsageChangePolicy(
      mediumPercent: m,
      highPercent: h,
      minimumBaselineMinutes: b,
    );
    try {
      next.evaluate(currentMinutes: 0, previousMinutes: 0);
      setState(() {
        saving = true;
        message = null;
      });
      await widget.onSave(next);
      if (mounted) Navigator.pop(context);
    } catch (_) {
      if (mounted) {
        setState(() {
          saving = false;
          message = tr(
            'استخدم قيماً موجبة وحداً مرتفعاً أكبر من المتوسط.',
            'Use positive values, with high greater than medium.',
          );
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(tr('حدود تغير الاستخدام', 'Usage change thresholds')),
    content: SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            tr(
              'هذه حدود للمقارنة فقط وليست تقييماً للسلامة.',
              'These thresholds compare usage only; they do not assess safety.',
            ),
          ),
          TextField(
            controller: medium,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: tr('الحد المتوسط ٪', 'Medium increase %'),
            ),
          ),
          TextField(
            controller: high,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: tr('الحد المرتفع ٪', 'High increase %'),
            ),
          ),
          TextField(
            controller: baseline,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              labelText: tr(
                'أقل مدة سابقة بالدقائق',
                'Minimum baseline minutes',
              ),
            ),
          ),
          if (message != null)
            Text(
              message!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: saving ? null : () => Navigator.pop(context),
        child: Text(tr('إلغاء', 'Cancel')),
      ),
      FilledButton(
        onPressed: saving ? null : save,
        child: Text(tr('حفظ', 'Save')),
      ),
    ],
  );
}
