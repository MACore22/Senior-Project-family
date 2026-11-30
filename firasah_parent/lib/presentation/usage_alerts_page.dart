// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';

import '../data/local_api.dart';
import '../design/hisn_theme.dart';

/// Historical usage comparisons are descriptive, never evidence of harm.
class UsageAlertsPage extends StatefulWidget {
  const UsageAlertsPage({
    super.key,
    required this.api,
    required this.owner,
    required this.arabic,
  });
  final LocalApi api;
  final String owner;
  final bool arabic;
  @override
  State<UsageAlertsPage> createState() => _UsageAlertsPageState();
}

class _UsageAlertsPageState extends State<UsageAlertsPage> {
  List<Map<String, Object?>> alerts = [];
  List<Map<String, dynamic>> children = [];
  int? childId;
  String? severity;
  String? error;
  bool loading = true;
  int requestNumber = 0;
  String tr(String ar, String en) => widget.arabic ? ar : en;
  String level(String value) => switch (value) {
    'low' => tr('منخفض', 'Low'),
    'medium' => tr('متوسط', 'Medium'),
    'high' => tr('مرتفع', 'High'),
    _ => value,
  };
  @override
  void initState() {
    super.initState();
    load(initial: true);
  }

  Future<void> load({bool initial = false}) async {
    final request = ++requestNumber;
    setState(() {
      loading = true;
      error = null;
    });
    try {
      if (initial) {
        await widget.api.refreshUsageAlerts(widget.owner, DateTime.now());
        final profiles =
            await widget.api.call('/children', token: widget.owner) as List;
        children = profiles
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList();
      }
      final result = await widget.api.usageAlerts(
        widget.owner,
        childId: childId,
        severity: severity,
      );
      if (mounted && request == requestNumber) setState(() => alerts = result);
    } catch (_) {
      if (mounted && request == requestNumber) {
        setState(
          () => error = tr(
            'تعذر تحميل المؤشرات المحلية.',
            'Could not load local indicators.',
          ),
        );
      }
    } finally {
      if (mounted && request == requestNumber) setState(() => loading = false);
    }
  }

  Future<void> details(Map<String, Object?> item) async {
    try {
      await widget.api.markUsageAlertRead(widget.owner, item['id'] as int);
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(tr('تفاصيل المؤشر', 'Indicator details')),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${item['child_name']} · ${level(item['severity'] as String)}',
                ),
                const SizedBox(height: 8),
                Text(
                  tr(
                    'المصدر: بيانات تجريبية خيالية',
                    'Source: fictional DEMO DATA',
                  ),
                ),
                Text('${item['created_at']} UTC'),
                const SizedBox(height: 8),
                Text(
                  tr(
                    'آخر ٧ أيام: ${item['current_minutes']} دقيقة؛ السابق: ${item['previous_minutes']} دقيقة.',
                    'Last 7 days: ${item['current_minutes']} min; previous 7 days: ${item['previous_minutes']} min.',
                  ),
                ),
                Text(
                  tr(
                    'التغير: ${(item['percent'] as num).toStringAsFixed(1)}٪',
                    'Change: ${(item['percent'] as num).toStringAsFixed(1)}%',
                  ),
                ),
                Text(
                  tr(
                    'حدود الزيادة: ${item['medium_threshold']}٪ متوسط، ${item['high_threshold']}٪ مرتفع؛ الحد الأدنى للمقارنة ${item['minimum_baseline']} دقيقة.',
                    'Increase thresholds: ${item['medium_threshold']}% medium, ${item['high_threshold']}% high; minimum baseline ${item['minimum_baseline']} min.',
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  tr(
                    'هذا مؤشر حسابي للاستخدام وليس دليلاً على ضرر أو تقييماً لصحة الطفل.',
                    'This is an arithmetic usage indicator, not evidence of harm or an assessment of a child’s health.',
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(tr('إغلاق', 'Close')),
            ),
          ],
        ),
      );
      if (mounted) await load();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr('تعذر تحديث حالة القراءة.', 'Could not update read status.'),
            ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(tr('سجل مؤشرات الاستخدام', 'Usage indicator history')),
    ),
    body: ListView(
      padding: const EdgeInsets.all(20),
      children: [
        HisnWelcomeCard(
          title: tr('ملاحظات عن الاستخدام', 'Usage observations'),
          subtitle: tr(
            'بيانات تجريبية للمراجعة، وليست دليلاً على ضرر.',
            'Demo observations for review; they are not evidence of harm.',
          ),
          icon: Icons.notifications_none_rounded,
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 16,
          runSpacing: 8,
          children: [
            DropdownButton<int?>(
              value: childId,
              hint: Text(tr('كل الأطفال', 'All children')),
              items: [
                DropdownMenuItem<int?>(
                  value: null,
                  child: Text(tr('كل الأطفال', 'All children')),
                ),
                ...children.map(
                  (c) => DropdownMenuItem<int?>(
                    value: c['id'] as int,
                    child: Text(c['name'] as String),
                  ),
                ),
              ],
              onChanged: (v) {
                setState(() => childId = v);
                load();
              },
            ),
            DropdownButton<String?>(
              value: severity,
              hint: Text(tr('كل المستويات', 'All levels')),
              items: [
                DropdownMenuItem<String?>(
                  value: null,
                  child: Text(tr('كل المستويات', 'All levels')),
                ),
                for (final item in ['low', 'medium', 'high'])
                  DropdownMenuItem<String?>(
                    value: item,
                    child: Text(level(item)),
                  ),
              ],
              onChanged: (v) {
                setState(() => severity = v);
                load();
              },
            ),
          ],
        ),
        if (loading)
          const Center(child: CircularProgressIndicator())
        else if (error != null) ...[
          Text(error!),
          TextButton(
            onPressed: () => load(initial: true),
            child: Text(tr('إعادة المحاولة', 'Retry')),
          ),
        ] else if (alerts.isEmpty)
          Text(
            tr(
              'لا توجد مؤشرات لهذه المرشحات. تحتاج المقارنة بيانات مكتملة لأسبوعين.',
              'No indicators for these filters. Comparisons require two complete weeks of data.',
            ),
          )
        else
          ...alerts.map(
            (a) => Card(
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: Theme.of(context)
                      .colorScheme
                      .primaryContainer,
                  child: Icon(
                    a['read'] == 0
                        ? Icons.notifications_active_outlined
                        : Icons.notifications_none_rounded,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
                title: Text(
                  '${a['child_name']} · ${level(a['severity'] as String)}',
                ),
                subtitle: Text(
                  '${a['evaluation_day']} · ${tr('تجريبي', 'Demo')} · ${a['read'] == 0 ? tr('غير مقروء', 'Unread') : tr('مقروء', 'Read')}',
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => details(a),
              ),
            ),
          ),
      ],
    ),
  );
}
