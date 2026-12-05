import 'package:flutter/material.dart';

/// Development-only requests do not verify guardianship or enable uploads.
class GuardianPanel extends StatefulWidget {
  const GuardianPanel({
    super.key,
    required this.arabic,
    required this.isParent,
    required this.request,
    required this.consentRequest,
  });
  final bool arabic, isParent;
  final Future<Map<String, dynamic>> Function(String method) request;
  final Future<Map<String, dynamic>> Function(String method) consentRequest;

  @override
  State<GuardianPanel> createState() => _GuardianPanelState();
}

class _GuardianPanelState extends State<GuardianPanel> {
  String? status, consentStatus, error;
  bool busy = false;
  String tr(String ar, String en) => widget.arabic ? ar : en;

  Future<void> run(String method) async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final result = await widget.request(method);
      status = result['status'] as String?;
    } catch (_) {
      error = tr(
        'تعذر إكمال الطلب. قد لا يكون متاحاً على الخادم بعد.',
        'Request unavailable. The server may not support this feature yet.',
      );
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> consent(String method) async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      consentStatus =
          (await widget.consentRequest(method))['status'] as String?;
    } catch (_) {
      error = tr('تعذر تحميل حالة الموافقة.', 'Consent status is unavailable.');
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
          Text(
            tr(
              'التحقق من ولي الأمر (تجريبي)',
              'Guardian verification (development)',
            ),
            style: Theme.of(context).textTheme.titleMedium,
          ),
          Text(
            tr(
              'الربط لا يثبت صلة الولاية. التحقق المستقل غير متاح والمراقبة الحقيقية غير مفعلة.',
              'Pairing does not verify guardianship. Real monitoring is unavailable; independent verification is not configured.',
            ),
          ),
          if (status != null) Text('${tr('الحالة', 'Status')}: $status'),
          if (consentStatus != null)
            Text('${tr('الموافقة', 'Consent')}: $consentStatus'),
          if (error != null) Text(error!),
          Wrap(
            spacing: 8,
            children: [
              if (widget.isParent)
                TextButton(
                  onPressed: busy ? null : () => run('POST'),
                  child: Text(tr('طلب التحقق', 'Request verification')),
                ),
              TextButton(
                onPressed: busy ? null : () => run('GET'),
                child: Text(tr('عرض الحالة', 'Check status')),
              ),
              TextButton(
                onPressed: busy ? null : () => run('DELETE'),
                child: Text(tr('سحب الطلب', 'Withdraw request')),
              ),
              TextButton(
                onPressed: busy ? null : () => consent('GET'),
                child: Text(tr('عرض الموافقة', 'Check consent')),
              ),
              TextButton(
                onPressed: busy ? null : () => consent('DELETE'),
                child: Text(tr('سحب الموافقة', 'Withdraw consent')),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}
