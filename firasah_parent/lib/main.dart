// ignore_for_file: deprecated_member_use
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';

void main() => runApp(const Firasah());

class Firasah extends StatefulWidget {
  const Firasah({super.key});
  @override
  State<Firasah> createState() => _FirasahState();
}

class _FirasahState extends State<Firasah> {
  bool arabic = true, dark = false;
  String? token;
  final api = Api();
  String tr(String ar, String en) => arabic ? ar : en;
  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'فِراسة',
    themeMode: dark ? ThemeMode.dark : ThemeMode.light,
    theme: ThemeData(
      colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xff17604b)),
      useMaterial3: true,
    ),
    darkTheme: ThemeData(
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xff75cbb0),
        brightness: Brightness.dark,
      ),
      useMaterial3: true,
    ),
    builder: (context, child) => Directionality(
      textDirection: arabic ? TextDirection.rtl : TextDirection.ltr,
      child: child!,
    ),
    home: token == null ? login() : home(),
  );
  Widget login() => Scaffold(
    body: SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Login(
              api: api,
              arabic: arabic,
              onLogin: (t) => setState(() => token = t),
              onLanguage: () => setState(() => arabic = !arabic),
            ),
          ),
        ),
      ),
    ),
  );
  Widget home() => Home(
    api: api,
    token: token!,
    arabic: arabic,
    dark: dark,
    onTheme: () => setState(() => dark = !dark),
    onLanguage: () => setState(() => arabic = !arabic),
    onLogout: () => setState(() => token = null),
  );
}

class Api {
  static const base = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:8000',
  );
  Future<dynamic> call(
    String path, {
    String method = 'GET',
    String? token,
    Object? body,
  }) async {
    final client = HttpClient();
    try {
      final uri = Uri.parse('$base$path');
      final req = await client
          .openUrl(method, uri)
          .timeout(const Duration(seconds: 10));
      req.headers.contentType = ContentType.json;
      if (token != null) req.headers.set('Authorization', 'Bearer $token');
      if (body != null) req.write(jsonEncode(body));
      final res = await req.close().timeout(const Duration(seconds: 10));
      final text = await res.transform(utf8.decoder).join();
      final value = text.isEmpty ? null : jsonDecode(text);
      if (res.statusCode >= 400) {
        throw HttpException(
          'HTTP ${res.statusCode}: ${value is Map ? value['detail'] : 'Request failed'}',
        );
      }
      return value;
    } finally {
      client.close();
    }
  }
}

class Login extends StatefulWidget {
  const Login({
    super.key,
    required this.api,
    required this.arabic,
    required this.onLogin,
    required this.onLanguage,
  });
  final Api api;
  final bool arabic;
  final ValueChanged<String> onLogin;
  final VoidCallback onLanguage;
  @override
  State<Login> createState() => _LoginState();
}

class _LoginState extends State<Login> {
  final email = TextEditingController(), password = TextEditingController();
  bool loading = false;
  String? error;
  String tr(String a, String e) => widget.arabic ? a : e;
  Future<void> submit(bool register) async {
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final body = {'email': email.text.trim(), 'password': password.text};
      if (register) {
        await widget.api.call('/auth/register', method: 'POST', body: body);
      }
      final result = await widget.api.call(
        '/auth/login',
        method: 'POST',
        body: body,
      );
      widget.onLogin(result['access_token'] as String);
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  void dispose() {
    email.dispose();
    password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Align(
        alignment: AlignmentDirectional.centerEnd,
        child: TextButton(
          onPressed: widget.onLanguage,
          child: Text(widget.arabic ? 'English' : 'العربية'),
        ),
      ),
      const Icon(
        Icons.auto_awesome_rounded,
        size: 62,
        color: Color(0xffb58b4c),
      ),
      const SizedBox(height: 20),
      Text(
        'فِراسة',
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.displaySmall
            ?.copyWith(fontWeight: FontWeight.bold),
      ),
      const SizedBox(height: 12),
      Text(
        tr('وعيٌ يبدأ بالحوار', 'Understanding begins with conversation'),
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.titleMedium,
      ),
      const SizedBox(height: 38),
      TextField(
        controller: email,
        keyboardType: TextInputType.emailAddress,
        decoration: InputDecoration(
          labelText: tr('البريد الإلكتروني', 'Email'),
          border: const OutlineInputBorder(),
        ),
      ),
      const SizedBox(height: 16),
      TextField(
        controller: password,
        obscureText: true,
        decoration: InputDecoration(
          labelText: tr('كلمة المرور', 'Password'),
          border: const OutlineInputBorder(),
        ),
      ),
      if (error != null)
        Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Text(
            error!,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        ),
      const SizedBox(height: 20),
      FilledButton(
        onPressed: loading ? null : () => submit(false),
        child: Text(
          loading
              ? tr('جارٍ الدخول…', 'Signing in…')
              : tr('تسجيل الدخول', 'Sign in'),
        ),
      ),
      TextButton(
        onPressed: loading ? null : () => submit(true),
        child: Text(tr('إنشاء حساب', 'Create account')),
      ),
      const SizedBox(height: 16),
      Text(
        tr(
          'يجب إبلاغ الأطفال بالمراقبة. لا يتم جمع المحادثات الخاصة.',
          'Children must be informed. Private conversations are not collected.',
        ),
        textAlign: TextAlign.center,
      ),
    ],
  );
}

class Home extends StatefulWidget {
  const Home({
    super.key,
    required this.api,
    required this.token,
    required this.arabic,
    required this.dark,
    required this.onTheme,
    required this.onLanguage,
    required this.onLogout,
  });
  final Api api;
  final String token;
  final bool arabic, dark;
  final VoidCallback onTheme, onLanguage, onLogout;
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  List<dynamic> children = [];
  bool loading = true;
  String? error;
  int page = 0;
  String tr(String a, String e) => widget.arabic ? a : e;
  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    try {
      final data = await widget.api.call('/children', token: widget.token);
      if (mounted) {
        setState(() {
          children = data as List;
          error = null;
        });
      }
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> add() async {
    final name = TextEditingController(), age = TextEditingController();
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(tr('إضافة طفل', 'Add child')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: name,
              decoration: InputDecoration(labelText: tr('الاسم', 'Name')),
            ),
            TextField(
              controller: age,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: tr('العمر', 'Age')),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(tr('إلغاء', 'Cancel')),
          ),
          FilledButton(
            onPressed: () async {
              try {
                await widget.api.call(
                  '/children',
                  method: 'POST',
                  token: widget.token,
                  body: {'name': name.text, 'age': int.tryParse(age.text) ?? 0},
                );
                if (ctx.mounted) Navigator.pop(ctx);
                await load();
              } catch (e) {
                if (ctx.mounted) {
                  ScaffoldMessenger.of(ctx)
                      .showSnackBar(SnackBar(content: Text(e.toString())));
                }
              }
            },
            child: Text(tr('حفظ', 'Save')),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('فِراسة'),
      actions: [
        IconButton(
          onPressed: widget.onLanguage,
          icon: const Icon(Icons.translate),
          tooltip: 'Language',
        ),
        IconButton(
          onPressed: widget.onTheme,
          icon: Icon(widget.dark ? Icons.light_mode : Icons.dark_mode),
          tooltip: 'Theme',
        ),
        IconButton(
          onPressed: widget.onLogout,
          icon: const Icon(Icons.logout),
          tooltip: 'Sign out',
        ),
      ],
    ),
    body: SafeArea(
      child: loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: load,
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  if (error != null)
                    Text(
                      error!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  if (page == 0) ...[
                    Text(
                      tr(
                        'أهلاً بك في مساحة عائلتك',
                        'Welcome to your family space',
                      ),
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      tr(
                        'نظرة واعية لعادات عائلتك الرقمية',
                        'A thoughtful view of your family’s digital habits',
                      ),
                    ),
                    const SizedBox(height: 20),
                    Card(
                      color: Theme.of(context).colorScheme.primaryContainer,
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              tr(
                                'الثقة تبدأ بالوضوح',
                                'Trust begins with transparency',
                              ),
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              tr(
                                'أخبر طفلك بما تتم مراقبته وسبب ذلك.',
                                'Tell your child what is monitored and why.',
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      tr('الأطفال', 'Children'),
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    ...children.map(
                      (c) => Card(
                        child: ListTile(
                          leading: const CircleAvatar(
                            child: Icon(Icons.person_outline),
                          ),
                          title: Text(c['name']),
                          subtitle: Text(
                            tr(
                              'عرض النشاط والتفضيلات',
                              'Activity and preferences',
                            ),
                          ),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => ChildPage(
                                api: widget.api,
                                token: widget.token,
                                child: c,
                                arabic: widget.arabic,
                                onChanged: load,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    if (children.isEmpty)
                      Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(tr('لا توجد ملفات بعد', 'No profiles yet')),
                      ),
                    FilledButton.icon(
                      onPressed: add,
                      icon: const Icon(Icons.add),
                      label: Text(tr('إضافة طفل', 'Add child')),
                    ),
                  ] else ...[
                    Text(
                      tr('الخصوصية', 'Privacy'),
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                    const SizedBox(height: 20),
                    Text(
                      tr(
                        'التطبيق لا يقرأ الرسائل أو كلمات المرور. لا يوجد جهاز مراقبة متصل تلقائياً.',
                        'The app does not read messages or passwords. No monitoring device connects automatically.',
                      ),
                    ),
                    const SizedBox(height: 24),
                    Text(
                      tr(
                        'التحليلات والتنبيهات والتقارير وربط جهاز الطفل غير متاحة بعد.',
                        'Insights, alerts, reports and child device pairing are not available yet.',
                      ),
                    ),
                  ],
                ],
              ),
            ),
    ),
    bottomNavigationBar: NavigationBar(
      selectedIndex: page,
      onDestinationSelected: (i) => setState(() => page = i),
      destinations: [
        NavigationDestination(
          icon: const Icon(Icons.dashboard_outlined),
          label: tr('الرئيسية', 'Home'),
        ),
        NavigationDestination(
          icon: const Icon(Icons.shield_outlined),
          label: tr('الخصوصية', 'Privacy'),
        ),
      ],
    ),
  );
}

class ChildPage extends StatefulWidget {
  const ChildPage({
    super.key,
    required this.api,
    required this.token,
    required this.child,
    required this.arabic,
    required this.onChanged,
  });
  final Api api;
  final String token;
  final Map<String, dynamic> child;
  final bool arabic;
  final Future<void> Function() onChanged;
  @override
  State<ChildPage> createState() => _ChildPageState();
}

class _ChildPageState extends State<ChildPage> {
  List<dynamic>? activities;
  String? error;
  late Map<String, dynamic> prefs;
  String tr(String a, String e) => widget.arabic ? a : e;
  @override
  void initState() {
    super.initState();
    prefs = Map.from(widget.child['preferences']);
    load();
  }

  Future<void> load() async {
    try {
      final x = await widget.api.call(
        '/children/${widget.child['id']}/activities',
        token: widget.token,
      );
      if (mounted) setState(() => activities = x);
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(widget.child['name'])),
    body: ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text(
          tr('تفضيلات المراقبة', 'Monitoring preferences'),
          style: Theme.of(context).textTheme.titleLarge,
        ),
        Text(
          tr(
            'أخبر طفلك بالفئات المفعلة.',
            'Tell your child which categories are enabled.',
          ),
        ),
        ...prefs.entries.map(
          (entry) => SwitchListTile(
            title: Text(entry.key),
            value: entry.value == true,
            onChanged: (value) async {
              final next = {...prefs, entry.key: value};
              try {
                await widget.api.call(
                  '/children/${widget.child['id']}/preferences',
                  method: 'PATCH',
                  token: widget.token,
                  body: next,
                );
                setState(() => prefs = next);
                await widget.onChanged();
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context)
                      .showSnackBar(SnackBar(content: Text(e.toString())));
                }
              }
            },
          ),
        ),
        const Divider(),
        Text(
          tr('سجل النشاط', 'Activity history'),
          style: Theme.of(context).textTheme.titleLarge,
        ),
        if (error != null) Text(error!),
        if (activities == null && error == null)
          const Center(child: CircularProgressIndicator()),
        if (activities != null && activities!.isEmpty)
          Text(tr('لا يوجد نشاط', 'No activity')),
        ...?activities?.map(
          (a) => ListTile(
            title: Text('${a['category']} · ${a['minutes']} min'),
            subtitle: Text('${a['occurred_at']}'),
            trailing: a['source'] == 'demo'
                ? const Chip(label: Text('DEMO'))
                : null,
          ),
        ),
      ],
    ),
  );
}
