// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:firasah_parent/data/sqlite_usage_repository.dart';
import 'package:firasah_parent/domain/usage_repository.dart';

class ChildInformationPage extends StatefulWidget {
  const ChildInformationPage({
    super.key,
    required this.arabic,
    required this.privacy,
    required this.repository,
    required this.owner,
  });
  final bool arabic, privacy;
  final SqliteUsageRepository repository;
  final String owner;
  @override
  State<ChildInformationPage> createState() => _ChildInformationPageState();
}

class _ChildInformationPageState extends State<ChildInformationPage> {
  bool deleting = false;
  String? message;
  String tr(String ar, String en) => widget.arabic ? ar : en;
  Future<void> deleteDemo() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(tr('حذف النشاط التجريبي؟', 'Delete demo activity?')),
        content: Text(
          tr(
            'سيتم حذف النشاط الخيالي لهذا الحساب من هذا الجهاز.',
            'Fictional activity for this account will be removed from this device.',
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
    setState(() => deleting = true);
    try {
      await widget.repository.deleteForOwner(widget.owner, UsageSource.demo);
      if (mounted) {
        setState(
          () =>
              message = tr('تم حذف النشاط التجريبي.', 'Demo activity deleted.'),
        );
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => message = tr(
            'تعذر حذف النشاط. حاول مرة أخرى.',
            'Could not delete activity. Try again.',
          ),
        );
      }
    } finally {
      if (mounted) setState(() => deleting = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(
        widget.privacy
            ? tr('خصوصيتك', 'Your privacy')
            : tr('حول إذن الاستخدام', 'About usage access'),
      ),
    ),
    body: ListView(
      padding: const EdgeInsets.all(24),
      children: widget.privacy
          ? [
              Text(
                tr(
                  'تبقى بيانات هذا الحساب على هذا الجهاز، ولا تُشارك تلقائياً مع حساب ولي الأمر.',
                  'Account data stays on this device and is not automatically shared with a parent account.',
                ),
              ),
              const SizedBox(height: 16),
              Text(
                tr(
                  'النشاط التجريبي خيالي. لا يقرأ التطبيق رسائل التطبيقات الأخرى. تُحفظ محادثاتك مع المساعد محلياً ويمكن حذفها من صفحة المساعد.',
                  'Demo activity is fictional. The app does not read messages from other apps. Your assistant conversations are stored locally and can be deleted from the assistant page.',
                ),
              ),
              const SizedBox(height: 20),
              OutlinedButton.icon(
                onPressed: deleting ? null : deleteDemo,
                icon: const Icon(Icons.delete_outline),
                label: Text(tr('حذف النشاط التجريبي', 'Delete demo activity')),
              ),
              if (message != null) Text(message!),
            ]
          : [
              Text(
                tr(
                  'المراقبة غير نشطة في هذا الإصدار.',
                  'Monitoring is not active in this version.',
                ),
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 16),
              Text(
                tr(
                  'قد يتيح إذن الوصول إلى الاستخدام مستقبلاً معرفة مدة استخدام التطبيقات فقط بعد شرح الإذن وموافقة ولي أمر مخوّل.',
                  'In a future version, usage access may show time spent in apps after an explanation and authorization from a guardian.',
                ),
              ),
              const SizedBox(height: 16),
              Text(
                tr(
                  'لا يتيح هذا الإذن قراءة الرسائل أو رؤية محتوى التطبيقات. لا يتم تفعيل أي إذن من هذه الصفحة.',
                  'This permission does not reveal messages or app content. No permission is enabled by this page.',
                ),
              ),
            ],
    ),
  );
}
