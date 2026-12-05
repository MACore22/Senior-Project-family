import 'package:flutter/material.dart';

class RemoveTestDeviceButton extends StatelessWidget {
  const RemoveTestDeviceButton({
    super.key,
    required this.arabic,
    required this.onRemove,
    this.enabled = true,
  });
  final bool arabic, enabled;
  final Future<void> Function() onRemove;

  @override
  Widget build(BuildContext context) => OutlinedButton(
    onPressed: !enabled
        ? null
        : () async {
            final approved = await showDialog<bool>(
              context: context,
              builder: (context) => AlertDialog(
                title: Text(
                  arabic ? 'إزالة الجهاز التجريبي؟' : 'Remove test device?',
                ),
                content: Text(
                  arabic
                      ? 'سيتم إيقاف المزامنة وحذف البيانات التجريبية المخزنة لهذا الجهاز من الخادم. يتطلب ذلك اتصالاً.'
                      : 'This stops synchronization and deletes this device’s stored fictional data from the server. An internet connection is required.',
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context, false),
                    child: Text(arabic ? 'إلغاء' : 'Cancel'),
                  ),
                  FilledButton(
                    onPressed: () => Navigator.pop(context, true),
                    child: Text(arabic ? 'إزالة' : 'Remove'),
                  ),
                ],
              ),
            );
            if (approved == true) await onRemove();
          },
    child: Text(arabic ? 'إزالة الجهاز التجريبي' : 'Remove test device'),
  );
}
