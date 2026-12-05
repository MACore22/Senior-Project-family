// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:firasah_parent/data/sqlite_usage_repository.dart';
import 'package:firasah_parent/domain/usage_repository.dart';

import '../services/child_monitoring.dart';

class UsageAccessPage extends StatefulWidget {
  const UsageAccessPage({
    super.key,
    required this.controller,
    required this.usage,
    required this.owner,
    required this.arabic,
  });
  final ChildMonitoring controller;
  final SqliteUsageRepository usage;
  final String owner;
  final bool arabic;
  @override
  State<UsageAccessPage> createState() => _UsageAccessPageState();
}

class _UsageAccessPageState extends State<UsageAccessPage>
    with WidgetsBindingObserver {
  MonitoringStatus? status;
  List<UsageRecord> records = [];
  bool guardian = false, busy = false, includeEvents = false;
  DateTime? lastRefresh;
  Map<String, String> labels = {};
  int? sessionCount, nightMinutes;
  String? message;
  String tr(String ar, String en) => widget.arabic ? ar : en;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    reload();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) reload();
  }

  Future<void> reload() async {
    try {
      final next = await widget.controller.status(widget.owner);
      final items = await widget.usage.forOwner(
        widget.owner,
        UsageSource.androidUsageStats,
        DateTime(2000),
        DateTime(2100),
      );
      final timestamp = await widget.controller.lastRefresh(widget.owner);
      final appLabels = await widget.controller.labels(widget.owner);
      final sessions = await widget.controller.sessions(widget.owner);
      if (mounted) {
        setState(() {
          lastRefresh = timestamp;
          labels = appLabels;
          sessionCount = sessions.length;
          nightMinutes = sessions
              .fold<Duration>(
                Duration.zero,
                (sum, session) => sum + session.nighttime,
              )
              .inMinutes;
          status = next;
          records = items.reversed.toList();
        });
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => message = tr(
            'تعذر التحقق من الحالة المحلية.',
            'Could not check local status.',
          ),
        );
      }
    }
  }

  Future<void> act(Future<void> Function() action, String failure) async {
    if (busy) return;
    setState(() {
      busy = true;
      message = null;
    });
    try {
      await action();
      await reload();
    } catch (_) {
      if (mounted) setState(() => message = failure);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  String statusText(MonitoringStatus value) {
    if (!value.available) {
      return tr(
        'المراقبة غير نشطة؛ إذن الاستخدام غير متاح هنا',
        'Monitoring is not active · Android usage access is unavailable',
      );
    }
    if (value.enabled && !value.access) {
      return tr(
        'إذن أندرويد مسحوب أو غير متاح',
        'Android access revoked or unavailable',
      );
    }
    if (value.active) {
      return tr('الجمع اليدوي مفعّل', 'Manual collection enabled');
    }
    if (value.access) return tr('إذن أندرويد ممنوح', 'Android access granted');
    return tr('المراقبة غير نشطة', 'Monitoring is not active');
  }

  Future<void> deleteAndroidData() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          tr('حذف بيانات أندرويد المحلية؟', 'Delete local Android data?'),
        ),
        content: Text(
          tr(
            'سيتم حذف بيانات الاستخدام المحفوظة لهذا الحساب فقط. لن تتغير إعدادات أندرويد أو البيانات التجريبية.',
            'Only this account’s stored Android usage is deleted. Android settings and demo data remain unchanged.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(tr('إلغاء', 'Cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(tr('حذف', 'Delete')),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await act(
      () => widget.controller.deleteData(widget.owner),
      tr('تعذر حذف البيانات.', 'Could not delete data.'),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(tr('حول إذن الاستخدام', 'About usage access'))),
    body: SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              tr('ماذا يمكن جمعه؟', 'What can be collected?'),
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(
              tr(
                'بعد الإذن والتفعيل، يمكن تحديث مدد التطبيقات المتاحة لآخر ٣٠ يوماً يدوياً. تُحفظ أسماء التطبيقات والحزم والمدد محلياً ولا تُشارك تلقائياً مع ولي الأمر.',
                'After permission and enablement, you can manually refresh available app foreground durations for up to 30 days. App labels, package names and durations stay on this device and are not automatically shared with a parent.',
              ),
            ),
            const SizedBox(height: 8),
            Text(
              tr(
                'يُستخدم نشاط التطبيقات لعرض ملخصك على هذا الجهاز. لا يُرفع نشاط التطبيقات الحقيقي ولا يُشارك مع ولي الأمر. يمكنك إيقاف الجمع وحذف البيانات المحفوظة من هذه الصفحة.',
                'Your app activity is used for your overview on this device. Real app activity is not uploaded or shared with a parent. You can stop collection and delete saved activity on this page.',
              ),
            ),
            const SizedBox(height: 8),
            Text(
              tr(
                'لا تُقرأ الرسائل أو محتويات التطبيقات أو لوحة المفاتيح، ولا يوجد تسجيل للشاشة أو جمع في الخلفية. قد تتداخل مدد التطبيقات ولا تعادل وقت الشاشة بدقة.',
                'Messages, app content and keyboard activity are not read. There is no screen recording or background collection. App durations may overlap and are not an exact screen-time total.',
              ),
            ),
            const SizedBox(height: 12),
            Text(
              tr(
                'تأكيد ولي الأمر هنا إقرار تجريبي غير متحقق من الهوية، وليس نظام موافقة إنتاجياً.',
                'Guardian confirmation here is a prototype self-attestation; identity is not verified and this is not a production consent system.',
              ),
              style: Theme.of(context).textTheme.bodySmall,
            ),
            CheckboxListTile(
              value: guardian,
              onChanged: busy
                  ? null
                  : (value) => setState(() => guardian = value ?? false),
              title: Text(
                tr(
                  'أنا ولي أمر مخوّل وقد راجعت هذا الشرح مع الطفل.',
                  'I am an authorized guardian and reviewed this explanation with the child.',
                ),
              ),
            ),
            CheckboxListTile(
              value: includeEvents,
              onChanged: busy
                  ? null
                  : (value) => setState(() => includeEvents = value ?? false),
              title: Text(
                tr(
                  'تضمين جلسات التطبيقات المؤقتة (اختياري)',
                  'Include timestamped app sessions (optional)',
                ),
              ),
              subtitle: Text(
                tr(
                  'تُحفظ أوقات بداية الجلسة ونهايتها على هذا الجهاز لحساب الاستخدام الليلي. لا تُحتسب الجلسات غير المكتملة.',
                  'Session start and end times are stored on this device to calculate nighttime usage. Incomplete sessions are omitted.',
                ),
              ),
            ),
            if (status == null)
              const Center(child: CircularProgressIndicator())
            else ...[
              Card(
                child: ListTile(
                  title: Text(statusText(status!)),
                  subtitle: Text(
                    tr(
                      'الإذن قابل للسحب من إعدادات أندرويد في أي وقت.',
                      'Android access can be revoked in system settings at any time.',
                    ),
                  ),
                ),
              ),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  OutlinedButton(
                    onPressed: busy || !guardian || !status!.available
                        ? null
                        : () => act(
                            () => widget.controller.openSettings(
                              widget.owner,
                              guardianConfirmed: guardian,
                            ),
                            tr(
                              'تعذر فتح إعدادات أندرويد.',
                              'Could not open Android settings.',
                            ),
                          ),
                    child: Text(
                      tr(
                        'فتح إذن الاستخدام في أندرويد',
                        'Open Android usage access',
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: busy
                        ? null
                        : () => act(
                            () async {},
                            tr('تعذر التحقق.', 'Could not recheck.'),
                          ),
                    child: Text(
                      tr('إعادة التحقق من الإذن', 'Recheck permission'),
                    ),
                  ),
                  if (!status!.enabled)
                    FilledButton(
                      onPressed: busy || !guardian || !status!.access
                          ? null
                          : () => act(
                              () => widget.controller.enable(
                                widget.owner,
                                guardianConfirmed: guardian,
                              ),
                              tr(
                                'تعذر التفعيل. تحقق من الإذن.',
                                'Could not enable. Check permission.',
                              ),
                            ),
                      child: Text(
                        tr('تفعيل الجمع اليدوي', 'Enable manual collection'),
                      ),
                    )
                  else
                    OutlinedButton(
                      onPressed: busy
                          ? null
                          : () => act(
                              () => widget.controller.disable(widget.owner),
                              tr(
                                'تعذر إيقاف الجمع.',
                                'Could not disable collection.',
                              ),
                            ),
                      child: Text(tr('إيقاف الجمع', 'Disable collection')),
                    ),
                  FilledButton.tonal(
                    onPressed:
                        busy || !status!.active || (includeEvents && !guardian)
                        ? null
                        : () => act(
                            () async {
                              final count = await widget.controller.refresh(
                                widget.owner,
                                includeEvents: includeEvents,
                              );
                              if (mounted) {
                                setState(
                                  () => message = count == 0
                                      ? tr(
                                          'لم يُرجع أندرويد بيانات متاحة.',
                                          'Android returned no available data.',
                                        )
                                      : tr(
                                          'تم تحديث البيانات المحلية.',
                                          'Local data refreshed.',
                                        ),
                                );
                              }
                            },
                            tr(
                              'تعذر التحديث؛ تحقق من الإذن وإلغاء قفل الجهاز.',
                              'Refresh failed; check permission and unlock the device.',
                            ),
                          ),
                    child: Text(
                      tr('تحديث البيانات المتاحة', 'Refresh available history'),
                    ),
                  ),
                ],
              ),
            ],
            if (message != null)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(message!),
              ),
            if (lastRefresh != null)
              Text(
                '${tr('آخر تحديث', 'Last refresh')}: ${lastRefresh!.toLocal().toString().substring(0, 16)}',
              ),
            if ((sessionCount ?? 0) > 0)
              Text(
                '${tr('الجلسات المرصودة', 'Observed sessions')}: $sessionCount · ${tr('الليل', 'Nighttime')} (22:00–06:00): $nightMinutes min',
              ),
            if ((sessionCount ?? 0) == 0)
              Text(
                tr(
                  'الجلسات الليلية: البيانات غير متاحة',
                  'Nighttime sessions: data unavailable',
                ),
              ),
            const Divider(),
            Text(
              tr(
                'بيانات أندرويد المحفوظة محلياً',
                'Locally stored Android data',
              ),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            Text(
              tr(
                'مدد تقريبية لكل تطبيق بالدقائق؛ لا تتضمن المحتوى.',
                'Approximate per-app minutes; no content is included.',
              ),
            ),
            if (records.isEmpty)
              Text(
                tr(
                  'لا توجد بيانات أندرويد محفوظة.',
                  'No stored Android usage data.',
                ),
              )
            else
              ...records
                  .take(50)
                  .map(
                    (r) => ListTile(
                      title: Text(labels[r.appId] ?? r.appId),
                      subtitle: Text(r.day.toIso8601String().substring(0, 10)),
                      trailing: Text('${r.minutes} min · ANDROID'),
                    ),
                  ),
            OutlinedButton.icon(
              onPressed:
                  busy ||
                      (records.isEmpty &&
                          (sessionCount ?? 0) == 0 &&
                          lastRefresh == null)
                  ? null
                  : deleteAndroidData,
              icon: const Icon(Icons.delete_outline),
              label: Text(
                tr('حذف بيانات أندرويد المحلية', 'Delete local Android data'),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
