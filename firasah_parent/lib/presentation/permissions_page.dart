// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Explains supported permissions without requesting them at startup.
class PermissionsPage extends StatefulWidget {
  const PermissionsPage({
    super.key,
    required this.arabic,
    required this.usageStatus,
    required this.notificationStatus,
    required this.manageUsage,
    required this.requestNotifications,
  });
  final bool arabic;
  final Future<bool?> Function() usageStatus, notificationStatus;
  final Future<void> Function()? manageUsage;
  final Future<bool> Function() requestNotifications;
  @override
  State<PermissionsPage> createState() => _PermissionsPageState();
}

class _PermissionsPageState extends State<PermissionsPage>
    with WidgetsBindingObserver {
  bool? usage, notifications;
  String tr(String ar, String en) => widget.arabic ? ar : en;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    refresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) refresh();
  }

  Future<void> refresh() async {
    bool? u, n;
    try {
      u = await widget.usageStatus();
    } catch (_) {
      u = null;
    }
    try {
      n = await widget.notificationStatus();
    } catch (_) {
      n = null;
    }
    if (mounted) {
      setState(() {
        usage = u;
        notifications = n;
      });
    }
  }

  String label(bool? value) => value == null
      ? tr('غير متاح', 'Unavailable')
      : value
      ? tr('مسموح', 'Granted')
      : tr('غير مسموح', 'Not granted');
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(tr('الأذونات', 'Permissions'))),
    body: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 800),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            ListTile(
              leading: const Icon(Icons.mic_none),
              title: Text(tr('الميكروفون', 'Microphone')),
              subtitle: Text(
                tr(
                  'الصوت عن بعد غير متاح؛ لا يُطلب هذا الإذن حالياً.',
                  'Remote voice is unavailable; this permission is not requested.',
                ),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt_outlined),
              title: Text(tr('الكاميرا', 'Camera')),
              subtitle: Text(
                tr(
                  'التقاط الصور غير متاح حالياً.',
                  'Camera capture is not available yet.',
                ),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.photo_outlined),
              title: Text(tr('الصور والوسائط', 'Photos and media')),
              subtitle: Text(
                tr(
                  'اختيار الصور غير متاح حالياً.',
                  'Photo selection is not available yet.',
                ),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.notifications_none),
              title: Text(tr('الإشعارات', 'Notifications')),
              subtitle: Text(label(notifications)),
              trailing: TextButton(
                onPressed: () async {
                  try {
                    await widget.requestNotifications();
                  } catch (_) {}
                  await refresh();
                },
                child: Text(tr('إدارة الإشعارات', 'Manage notifications')),
              ),
            ),
            TextButton.icon(
              onPressed: () async {
                try {
                  await const MethodChannel('firasah/usage')
                      .invokeMethod<void>('openAppSettings');
                } catch (_) {}
              },
              icon: const Icon(Icons.settings_outlined),
              label: Text(tr('فتح إعدادات التطبيق', 'Open app settings')),
            ),
            ListTile(
              leading: const Icon(Icons.query_stats),
              title: Text(tr('إذن الاستخدام', 'Usage access')),
              subtitle: Text(
                '${label(usage)} · ${tr('وقت التطبيقات فقط؛ دون قراءة الرسائل.', 'App time only; messages are not read.')}',
              ),
              trailing: widget.manageUsage == null
                  ? null
                  : TextButton(
                      onPressed: () async {
                        await widget.manageUsage!();
                        await refresh();
                      },
                      child: Text(tr('إدارة', 'Manage')),
                    ),
            ),
          ],
        ),
      ),
    ),
  );
}
