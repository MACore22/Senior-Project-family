// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:firasah_parent/cloud/cloud_client.dart';

abstract class FamilySetupApi {
  Future<Map<String, dynamic>> authorize(
    String url,
    String email,
    String password,
    String previewBypass,
  );
  Future<List<dynamic>> profiles(String token);
  Future<Map<String, dynamic>> complete(String token, String id, String name);
  Future<void> revoke(String deviceToken);
}

class DevelopmentFamilySetupApi implements FamilySetupApi {
  DevelopmentFamilySetupApi() : client = CloudClient('child');
  final CloudClient client;
  @override
  Future<Map<String, dynamic>> authorize(
    String url,
    String email,
    String password,
    String previewBypass,
  ) => client.startFamilySetup(url, email, password, bypass: previewBypass);
  @override
  Future<List<dynamic>> profiles(String token) =>
      client.familySetupProfiles(token);
  @override
  Future<Map<String, dynamic>> complete(String token, String id, String name) =>
      client.completeFamilySetup(token, id, name);
  @override
  Future<void> revoke(String deviceToken) =>
      client.revokeFamilyDevice(deviceToken);
}

class FamilySetupPage extends StatefulWidget {
  const FamilySetupPage({
    super.key,
    required this.arabic,
    required this.api,
    required this.onSetup,
  });
  final bool arabic;
  final FamilySetupApi api;
  final Future<void> Function(
    String base,
    Map<String, dynamic> profile,
    Map<String, dynamic> device,
  )
  onSetup;
  @override
  State<FamilySetupPage> createState() => _FamilySetupPageState();
}

class _FamilySetupPageState extends State<FamilySetupPage> {
  final url = TextEditingController(text: 'http://10.0.2.2:18147');
  final email = TextEditingController(), password = TextEditingController();
  final previewBypass = TextEditingController();
  final deviceName = TextEditingController(text: 'Android device');
  String? setupToken, error;
  List<dynamic> profiles = [];
  Map<String, dynamic>? selected;
  bool busy = false;
  String tr(String ar, String en) => widget.arabic ? ar : en;
  @override
  void dispose() {
    setupToken = null;
    password.clear();
    previewBypass.clear();
    url.dispose();
    email.dispose();
    password.dispose();
    previewBypass.dispose();
    deviceName.dispose();
    super.dispose();
  }

  Future<void> authorize() async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final result = await widget.api.authorize(
        url.text,
        email.text,
        password.text,
        previewBypass.text,
      );
      password.clear();
      previewBypass.clear();
      if (result['synthetic'] != true || result['setup_token'] is! String)
        throw const FormatException();
      final token = result['setup_token'] as String;
      final rows = await widget.api.profiles(token);
      if (rows.any((row) => row is! Map || row['synthetic'] != true))
        throw const FormatException();
      if (mounted)
        setState(() {
          setupToken = token;
          profiles = rows;
        });
    } catch (_) {
      password.clear();
      previewBypass.clear();
      if (mounted)
        setState(
          () => error = tr(
            'تعذر تسجيل الدخول التجريبي.',
            'Fictional setup is unavailable. Check the connection and credentials.',
          ),
        );
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> complete() async {
    if (selected == null || setupToken == null) return;
    setState(() {
      busy = true;
      error = null;
    });
    Map<String, dynamic>? issued;
    try {
      final result = await widget.api.complete(
        setupToken!,
        selected!['id'] as String,
        deviceName.text.trim(),
      );
      issued = result;
      setupToken = null;
      if (result['synthetic'] != true ||
          result['real_monitoring_enabled'] != false ||
          result['profile_id'] != selected!['id'])
        throw const FormatException();
      await widget.onSetup(url.text, selected!, result);
      if (mounted && Navigator.canPop(context)) Navigator.pop(context);
    } catch (_) {
      if (issued?['device_token'] is String) {
        try {
          await widget.api.revoke(issued!['device_token'] as String);
        } catch (_) {
          /* parent can revoke it later */
        }
      }
      if (mounted)
        setState(
          () => error = tr(
            'تعذر إكمال الإعداد. حاول مجدداً.',
            'Setup failed. Please start again.',
          ),
        );
      setupToken = null;
      selected = null;
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(tr('إعداد عائلي تجريبي', 'Fictional family setup')),
    ),
    body: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 600),
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Text(
              tr(
                'بيانات تجريبية فقط؛ لا تُرفع بيانات الجهاز الحقيقية.',
                'Fictional development only; no real device activity is uploaded.',
              ),
            ),
            if (error != null)
              Text(
                error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            if (setupToken == null) ...[
              TextField(
                controller: url,
                decoration: InputDecoration(
                  labelText: tr('عنوان الخادم التجريبي', 'Development server'),
                ),
              ),
              TextField(
                controller: previewBypass,
                obscureText: true,
                decoration: InputDecoration(
                  labelText: tr(
                    'رمز حماية المعاينة (اختياري)',
                    'Preview protection (optional)',
                  ),
                ),
              ),
              TextField(
                key: const Key('setup-email'),
                controller: email,
                decoration: InputDecoration(
                  labelText: tr('بريد ولي الأمر', 'Parent email'),
                ),
              ),
              TextField(
                key: const Key('setup-password'),
                controller: password,
                obscureText: true,
                decoration: InputDecoration(
                  labelText: tr('كلمة مرور ولي الأمر', 'Parent password'),
                ),
              ),
              FilledButton(
                onPressed: busy ? null : authorize,
                child: Text(tr('متابعة', 'Continue')),
              ),
            ] else if (selected == null) ...[
              Text(
                tr('اختر ملف الطفل', 'Select a child profile'),
                style: Theme.of(context).textTheme.titleLarge,
              ),
              if (profiles.isEmpty)
                Text(
                  tr(
                    'أنشئ ملف الطفل أولاً من حساب ولي الأمر.',
                    'Create a child profile in the parent account first.',
                  ),
                ),
              for (final raw in profiles)
                ListTile(
                  leading: const CircleAvatar(
                    child: Icon(Icons.person_outline),
                  ),
                  title: Text('${raw['name']}'),
                  subtitle: Text(
                    '${raw['age']} · ${raw['device_status'] == 'linked' ? tr('مرتبط', 'Linked') : tr('غير مرتبط', 'Not linked')}',
                  ),
                  onTap: () => setState(
                    () => selected = Map<String, dynamic>.from(raw as Map),
                  ),
                ),
            ] else ...[
              Text('${selected!['name']} · ${selected!['age']}'),
              TextField(
                controller: deviceName,
                decoration: InputDecoration(
                  labelText: tr('اسم الجهاز', 'Device name'),
                ),
              ),
              Text(
                tr(
                  'هذا الاختبار ليس إثباتاً للولاية. لا يبدأ جمع الاستخدام أو المشاركة الحقيقية. يمكن مراجعة الأذونات والخصوصية من الإعدادات.',
                  'This fictional setup is not proof of guardianship. It does not enable real monitoring or sharing. Review permissions and privacy in Settings.',
                ),
              ),
              FilledButton(
                onPressed: busy ? null : complete,
                child: Text(
                  tr('تأكيد الإعداد التجريبي', 'Confirm fictional setup'),
                ),
              ),
              TextButton(
                onPressed: busy ? null : () => setState(() => selected = null),
                child: Text(tr('اختيار ملف آخر', 'Choose another profile')),
              ),
            ],
            if (busy) const LinearProgressIndicator(),
          ],
        ),
      ),
    ),
  );
}
