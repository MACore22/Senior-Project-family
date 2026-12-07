// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';

import 'synthetic_notifications.dart' show NotificationRequest;

/// Unpaired development profiles. No real monitoring or guardianship is implied.
class ConnectedFamilyProfiles extends StatefulWidget {
  const ConnectedFamilyProfiles({
    super.key,
    required this.arabic,
    required this.request,
  });
  final bool arabic;
  final NotificationRequest request;
  @override
  State<ConnectedFamilyProfiles> createState() =>
      _ConnectedFamilyProfilesState();
}

class _ConnectedFamilyProfilesState extends State<ConnectedFamilyProfiles> {
  List<dynamic> profiles = [];
  bool busy = false, failed = false, sort = false;
  String tr(String ar, String en) => widget.arabic ? ar : en;
  @override
  void initState() {
    super.initState();
    refresh();
  }

  Future<void> refresh() async {
    try {
      final rows = await widget.request(
        '/api/v1/family/profiles',
        'GET',
        null,
      ) as List<dynamic>;
      if (rows.any((r) => r is! Map || r['synthetic'] != true)) {
        throw const FormatException();
      }
      if (mounted) {
        setState(() {
          profiles = rows;
          failed = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => failed = true);
    }
  }

  Future<void> edit([Map<String, dynamic>? profile]) async {
    var name = profile?['name'] as String? ?? '';
    var age = profile == null ? '' : '${profile['age']}';
    var priority = ((profile?['importance'] as int?) ?? 50).toDouble();
    await showDialog<void>(
      context: context,
      builder: (dialog) => StatefulBuilder(
        builder: (context, update) => AlertDialog(
          title: Text(
            profile == null
                ? tr('إضافة ملف تجريبي', 'Add fictional profile')
                : tr('تعديل الملف', 'Edit profile'),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  initialValue: name,
                  onChanged: (value) => name = value,
                  decoration: InputDecoration(labelText: tr('الاسم', 'Name')),
                ),
                TextFormField(
                  initialValue: age,
                  onChanged: (value) => age = value,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(labelText: tr('العمر', 'Age')),
                ),
                Text(
                  '${tr('أولوية المتابعة', 'Review priority')}: ${priority.round()}%',
                ),
                Slider(
                  value: priority,
                  min: 0,
                  max: 100,
                  divisions: 100,
                  onChanged: (value) => update(() => priority = value),
                ),
                Text(
                  tr(
                    'أولوية يدوية وليست درجة خطر.',
                    'Manual priority, not a risk score.',
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog),
              child: Text(tr('إلغاء', 'Cancel')),
            ),
            FilledButton(
              onPressed: busy
                  ? null
                  : () async {
                      setState(() => busy = true);
                      try {
                        final path = profile == null
                            ? '/api/v1/family/profiles'
                            : '/api/v1/family/profiles/${profile['id']}';
                        await widget.request(
                          path,
                          profile == null ? 'POST' : 'PATCH',
                          {
                            'name': name,
                            'age': int.tryParse(age) ?? 0,
                            'importance': priority.round(),
                          },
                        );
                        if (dialog.mounted) Navigator.pop(dialog);
                        await refresh();
                      } catch (_) {
                        if (mounted) setState(() => failed = true);
                      } finally {
                        if (mounted) setState(() => busy = false);
                      }
                    },
              child: Text(tr('حفظ', 'Save')),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> remove(Map<String, dynamic> row) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(tr('حذف الملف التجريبي؟', 'Delete fictional profile?')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(tr('إلغاء', 'Cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(tr('حذف', 'Delete')),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await widget.request(
        '/api/v1/family/profiles/${row['id']}',
        'DELETE',
        null,
      );
      await refresh();
    } catch (_) {
      if (mounted) setState(() => failed = true);
    }
  }

  Future<void> devices(Map<String, dynamic> profile) async {
    try {
      final rows = await widget.request(
        '/api/v1/family/profiles/${profile['id']}/devices',
        'GET',
        null,
      ) as List<dynamic>;
      if (rows.any((r) => r is! Map || r['synthetic'] != true))
        throw const FormatException();
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (dialog) => AlertDialog(
          title: Text(tr('أجهزة تجريبية', 'Fictional devices')),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (rows.isEmpty)
                  Text(tr('لا توجد أجهزة مرتبطة.', 'No linked devices.')),
                for (final device in rows)
                  ListTile(
                    title: Text('${device['name']}'),
                    trailing: TextButton(
                      onPressed: () async {
                        final confirmed = await showDialog<bool>(
                          context: dialog,
                          builder: (context) => AlertDialog(
                            title: Text(
                              tr(
                                'إزالة الجهاز التجريبي؟',
                                'Remove fictional device?',
                              ),
                            ),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(context, false),
                                child: Text(tr('إلغاء', 'Cancel')),
                              ),
                              FilledButton(
                                onPressed: () => Navigator.pop(context, true),
                                child: Text(tr('إزالة', 'Remove')),
                              ),
                            ],
                          ),
                        );
                        if (confirmed != true) return;
                        try {
                          await widget.request(
                            '/api/v1/family/devices/${device['id']}',
                            'DELETE',
                            null,
                          );
                          if (dialog.mounted) Navigator.pop(dialog);
                          await refresh();
                        } catch (_) {
                          if (mounted) setState(() => failed = true);
                        }
                      },
                      child: Text(tr('إزالة', 'Remove')),
                    ),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog),
              child: Text(tr('إغلاق', 'Close')),
            ),
          ],
        ),
      );
    } catch (_) {
      if (mounted) setState(() => failed = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final rows = List<dynamic>.from(profiles);
    if (sort) {
      rows.sort(
        (a, b) => ((b['importance'] as int?) ?? 50).compareTo(
          (a['importance'] as int?) ?? 50,
        ),
      );
    }
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              tr('ملفات عائلية تجريبية', 'Fictional family profiles'),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            Text(
              tr(
                'الملفات والأجهزة تجريبية ولا تثبت الولاية.',
                'Fictional profiles and devices do not establish guardianship.',
              ),
            ),
            if (failed)
              Text(
                tr(
                  'تعذر تحميل الملفات أو حفظها.',
                  'Profiles unavailable or could not be saved.',
                ),
              ),
            SwitchListTile(
              title: Text(
                tr('الترتيب حسب الأولوية', 'Sort by review priority'),
              ),
              value: sort,
              onChanged: (value) => setState(() => sort = value),
            ),
            for (final raw in rows)
              ListTile(
                title: Text('${raw['name']} · ${raw['age']}'),
                subtitle: Text(
                  '${tr('أولوية المتابعة', 'Review priority')}: ${raw['importance']}% · ${raw['device_status'] == 'linked' ? tr('جهاز مرتبط', 'Linked device') : tr('غير متصل', 'Not connected')}',
                ),
                trailing: PopupMenuButton<String>(
                  onSelected: (value) {
                    final row = Map<String, dynamic>.from(raw as Map);
                    if (value == 'edit') edit(row);
                    if (value == 'delete') remove(row);
                    if (value == 'devices') devices(row);
                  },
                  itemBuilder: (context) => [
                    PopupMenuItem(
                      value: 'devices',
                      child: Text(tr('الأجهزة', 'Devices')),
                    ),
                    PopupMenuItem(
                      value: 'edit',
                      child: Text(tr('تعديل', 'Edit')),
                    ),
                    PopupMenuItem(
                      value: 'delete',
                      child: Text(tr('حذف', 'Delete')),
                    ),
                  ],
                ),
              ),
            TextButton(
              onPressed: busy ? null : () => edit(),
              child: Text(
                tr('إضافة ملف طفل تجريبي', 'Add fictional child profile'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
