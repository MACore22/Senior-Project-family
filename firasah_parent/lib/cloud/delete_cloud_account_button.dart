// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';

class DeleteCloudAccountButton extends StatelessWidget {
  const DeleteCloudAccountButton({
    super.key,
    required this.arabic,
    required this.onDelete,
    this.enabled = true,
  });
  final bool arabic, enabled;
  final Future<void> Function(String password) onDelete;

  @override
  Widget build(BuildContext context) => TextButton(
    onPressed: !enabled
        ? null
        : () async {
            var password = '';
            final confirmed = await showDialog<bool>(
              context: context,
              builder: (dialogContext) => AlertDialog(
                title: Text(
                  arabic
                      ? 'حذف الحساب السحابي التجريبي؟'
                      : 'Delete test cloud account?',
                ),
                content: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      arabic
                          ? 'سيُحذف الحساب التجريبي وروابطه وبياناته من الخادم. لن تُحذف بياناتك المحلية. أدخل كلمة المرور للتأكيد.'
                          : 'This deletes the test account, links and its server data. Local data is not deleted. Enter your password to confirm.',
                    ),
                    TextField(
                      obscureText: true,
                      autocorrect: false,
                      enableSuggestions: false,
                      onChanged: (value) => password = value,
                      decoration: InputDecoration(
                        labelText: arabic ? 'كلمة المرور' : 'Password',
                      ),
                    ),
                  ],
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(dialogContext, false),
                    child: Text(arabic ? 'إلغاء' : 'Cancel'),
                  ),
                  FilledButton(
                    onPressed: () => Navigator.pop(dialogContext, true),
                    child: Text(arabic ? 'حذف الحساب' : 'Delete account'),
                  ),
                ],
              ),
            );
            if (confirmed == true && password.isNotEmpty)
              await onDelete(password);
            password = '';
          },
    child: Text(
      arabic ? 'حذف الحساب السحابي التجريبي' : 'Delete test cloud account',
    ),
  );
}
