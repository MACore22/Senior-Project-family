// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';

typedef NotificationRequest = Future<dynamic> Function(
  String path,
  String method,
  Object? body,
);

/// Connected-development history only. This does not activate push messaging.
class SyntheticNotifications extends StatefulWidget {
  const SyntheticNotifications({
    super.key,
    required this.arabic,
    required this.request,
    required this.openReport,
    this.enablePush,
    this.disablePush,
  });
  final bool arabic;
  final NotificationRequest request;
  final void Function(String) openReport;
  final Future<void> Function(void Function())? enablePush;
  final Future<void> Function()? disablePush;

  @override
  State<SyntheticNotifications> createState() => _SyntheticNotificationsState();
}

class _SyntheticNotificationsState extends State<SyntheticNotifications> {
  List<dynamic> rows = [];
  bool loading = true, failed = false, pushEnabled = false;
  String tr(String ar, String en) => widget.arabic ? ar : en;

  @override
  void initState() {
    super.initState();
    refresh();
  }

  Future<void> refresh() async {
    try {
      final result = await widget.request(
        '/api/v1/notifications',
        'GET',
        null,
      ) as List<dynamic>;
      Map<String, dynamic>? preference;
      try {
        preference = await widget.request(
          '/api/v1/notifications/preferences',
          'GET',
          null,
        ) as Map<String, dynamic>;
      } catch (_) {
        /* show cached history while offline */
      }
      if (!mounted) return;
      setState(() {
        rows = result;
        if (preference != null) pushEnabled = preference['enabled'] == true;
        failed = false;
        loading = false;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          failed = true;
          loading = false;
        });
      }
    }
  }

  Future<void> open(Map<String, dynamic> row) async {
    try {
      await widget.request(
        '/api/v1/notifications/${row['id']}/read',
        'POST',
        null,
      );
      if (!mounted) return;
      setState(() => row['read'] = true);
      widget.openReport(row['relationship_id'] as String);
    } catch (_) {
      if (mounted) setState(() => failed = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final unread = rows.where((row) => row['read'] != true).length;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              tr('تنبيهات تجريبية', 'Fictional notifications'),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            if (loading) const LinearProgressIndicator(),
            if (failed)
              Text(
                tr(
                  'تعذر تحميل التنبيهات. حاول مجدداً.',
                  'Notifications unavailable. Please retry.',
                ),
              ),
            Text(tr('$unread غير مقروء', '$unread unread')),
            Text(
              tr(
                'يتم فحص التحديثات دورياً وقد تتأخر بسبب إعدادات الجهاز.',
                'Updates are checked periodically and may be delayed by Android.',
              ),
            ),
            SwitchListTile(
              title: Text(
                tr(
                  'السماح بالإشعارات التجريبية',
                  'Allow fictional local notifications',
                ),
              ),
              value: pushEnabled,
              onChanged: (value) async {
                try {
                  if (value) {
                    if (widget.enablePush == null) {
                      throw StateError('Push unavailable');
                    }
                    await widget.enablePush!(refresh);
                  } else {
                    await widget.disablePush?.call();
                  }
                  await widget.request(
                    '/api/v1/notifications/preferences',
                    'PUT',
                    {'enabled': value},
                  );
                  if (mounted) setState(() => pushEnabled = value);
                } catch (_) {
                  if (mounted) setState(() => failed = true);
                }
              },
            ),
            for (final item in rows)
              ListTile(
                title: Text(
                  tr(
                    'يوجد تحديث تجريبي للاستخدام',
                    'A fictional usage update is available',
                  ),
                ),
                subtitle: Text(
                  item['read'] == true
                      ? tr('مقروء', 'Read')
                      : tr('جديد', 'New'),
                ),
                trailing: TextButton(
                  onPressed: () => open(item as Map<String, dynamic>),
                  child: Text(
                    tr('عرض التقرير التجريبي', 'View fictional report'),
                  ),
                ),
              ),
            TextButton(onPressed: refresh, child: Text(tr('تحديث', 'Refresh'))),
          ],
        ),
      ),
    );
  }
}
