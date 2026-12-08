// ignore_for_file: deprecated_member_use
import 'dart:convert';
import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:firasah_parent/design/hisn_theme.dart';

import 'data/local_api.dart';
import 'domain/account_repository.dart';
import 'domain/dashboard_summary.dart';
import 'domain/local_report.dart';
import 'domain/usage_change_indicator.dart';
import 'presentation/family_usage_overview.dart';
import 'presentation/parent_home_overview.dart';
import 'presentation/usage_change_card.dart';
import 'presentation/usage_policy_dialog.dart';
import 'presentation/usage_alerts_page.dart';
import 'presentation/local_report_view.dart';
import 'presentation/permissions_page.dart';
import 'cloud/cloud_page.dart';
import 'cloud/parent_notifications.dart';
import 'cloud/cloud_client.dart';

void main() => runApp(const Firasah());

class Firasah extends StatefulWidget {
  const Firasah({
    super.key,
    this.localApi,
    this.onExit,
    this.initialArabic = true,
    this.refreshNotifications,
  });
  final LocalApi? localApi;
  final Future<void> Function()? onExit;
  final bool initialArabic;
  final Future<void> Function(bool arabic)? refreshNotifications;
  @override
  State<Firasah> createState() => _FirasahState();
}

class _FirasahState extends State<Firasah> with WidgetsBindingObserver {
  late bool arabic;
  bool dark = false;
  String? token;
  LocalApi? api;
  bool initializing = true;
  bool refreshingNotifications = false;
  final navigatorKey = GlobalKey<NavigatorState>();
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    arabic = widget.initialArabic;
    initialize();
  }

  Future<void> initialize() async {
    final local = widget.localApi ?? await LocalApi.open();
    final session = await local.accounts.restoreSession();
    if (!mounted) return;
    setState(() {
      api = local;
      token = session?.role == AccountRole.parent ? session?.id : null;
      initializing = false;
    });
    if (token != null) {
      unawaited(refreshParentNotifications());
      unawaited(startNotificationListening());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    stopListeningForParentNotificationTaps();
    super.dispose();
  }

  void openNotification(NotificationTarget target) {
    unawaited(_openNotification(target));
  }

  Future<void> startNotificationListening() async {
    try {
      await listenForParentNotificationTaps(openNotification);
    } catch (_) {
      // Notification plugin failures must not block local sign-in.
    }
  }

  Future<void> _openNotification(NotificationTarget target) async {
    if (token == null || !mounted) return;
    try {
      final client = CloudClient('parent');
      await client.restore();
      if (!mounted ||
          token == null ||
          client.userId != target.owner ||
          client.access == null)
        return;
      if (navigatorKey.currentState == null) {
        await WidgetsBinding.instance.endOfFrame;
      }
      if (!mounted || token == null) return;
      final navigator = navigatorKey.currentState;
      if (navigator == null) return;
      await navigator.push(
        MaterialPageRoute<void>(
          builder: (_) => CloudPage(
            role: 'parent',
            arabic: arabic,
            notificationTarget: target,
          ),
        ),
      );
    } catch (_) {
      // Taps must never bypass account authentication or interrupt offline use.
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && token != null) {
      unawaited(refreshParentNotifications());
    }
  }

  Future<void> refreshParentNotifications() async {
    if (refreshingNotifications) return;
    refreshingNotifications = true;
    try {
      if (widget.refreshNotifications != null) {
        await widget.refreshNotifications!(arabic);
      } else if (Platform.isAndroid && !hisnPublicBeta) {
        final client = CloudClient('parent');
        await client.restore();
        if (client.userId != null && client.access != null) {
          await runParentNotificationWorker({
            'owner': client.userId!,
            'arabic': arabic,
          });
        }
      }
    } catch (_) {
      // Offline use is unaffected; scheduled work can retry later.
    } finally {
      refreshingNotifications = false;
    }
  }

  String tr(String ar, String en) => arabic ? ar : en;
  @override
  Widget build(BuildContext context) => MaterialApp(
    navigatorKey: navigatorKey,
    debugShowCheckedModeBanner: false,
    title: 'Hisn',
    themeMode: dark ? ThemeMode.dark : ThemeMode.light,
    theme: HisnTheme.light,
    darkTheme: HisnTheme.dark,
    builder: (context, child) => Directionality(
      textDirection: arabic ? TextDirection.rtl : TextDirection.ltr,
      child: HisnResponsiveShell(child: child!),
    ),
    home: initializing
        ? const Scaffold(body: Center(child: CircularProgressIndicator()))
        : token == null
        ? login()
        : home(),
  );
  Widget login() => Scaffold(
    body: SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Column(
              children: [
                if (widget.onExit != null)
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: TextButton.icon(
                      onPressed: () => widget.onExit!(),
                      icon: const Icon(Icons.arrow_back_rounded),
                      label: Text(
                        tr('اختيار نوع الحساب', 'Choose account type'),
                      ),
                    ),
                  ),
                Login(
                  api: api!,
                  arabic: arabic,
                  onLogin: (t) {
                    setState(() => token = t);
                    unawaited(refreshParentNotifications());
                    unawaited(startNotificationListening());
                  },
                  onLanguage: () => setState(() => arabic = !arabic),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
  Widget home() => Home(
    api: api!,
    token: token!,
    arabic: arabic,
    dark: dark,
    onTheme: () => setState(() => dark = !dark),
    onLanguage: () => setState(() => arabic = !arabic),
    onLogout: () async {
      stopListeningForParentNotificationTaps();
      try {
        await cancelParentNotifications();
      } catch (_) {
        /* sign out must remain available */
      }
      await api!.accounts.signOut();
      if (widget.onExit != null) {
        await widget.onExit!();
      } else if (mounted) {
        setState(() => token = null);
      }
    },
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
  final email = TextEditingController(),
      password = TextEditingController(),
      name = TextEditingController(),
      confirmation = TextEditingController();
  bool loading = false, registering = false;
  String? error;
  String tr(String a, String e) => widget.arabic ? a : e;
  Future<void> submit(bool register) async {
    setState(() {
      loading = true;
      error = null;
    });
    try {
      if (register && password.text != confirmation.text) {
        throw StateError('Passwords do not match');
      }
      final body = {
        'email': email.text.trim(),
        'password': password.text,
        'name': name.text.trim(),
      };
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
    name.dispose();
    confirmation.dispose();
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
      const Icon(Icons.shield_rounded, size: 62, color: HisnColors.teal),
      const SizedBox(height: 20),
      Text(
        tr('حِصن', 'Hisn'),
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.displaySmall
            ?.copyWith(fontWeight: FontWeight.bold),
      ),
      const SizedBox(height: 12),
      Text(
        tr(
          'خلف كل طفل آمن، حماية واعية',
          'Thoughtful protection for every child',
        ),
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.titleMedium,
      ),
      const SizedBox(height: 38),
      if (registering)
        TextField(
          controller: name,
          decoration: InputDecoration(labelText: tr('الاسم', 'Name')),
        ),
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
      if (registering)
        TextField(
          controller: confirmation,
          obscureText: true,
          decoration: InputDecoration(
            labelText: tr('تأكيد كلمة المرور', 'Confirm password'),
          ),
        ),
      Text(
        tr(
          'حساب محلي تجريبي على هذا الجهاز فقط.',
          'Local prototype account on this device only.',
        ),
        textAlign: TextAlign.center,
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
        onPressed: loading ? null : () => submit(registering),
        child: Text(
          loading
              ? tr('جارٍ الدخول…', 'Signing in…')
              : registering
              ? tr('إنشاء حساب', 'Create account')
              : tr('تسجيل الدخول', 'Sign in'),
        ),
      ),
      TextButton(
        onPressed: loading
            ? null
            : () => setState(() => registering = !registering),
        child: Text(
          registering
              ? tr('لدي حساب', 'I have an account')
              : tr('إنشاء حساب', 'Create account'),
        ),
      ),
      OutlinedButton(
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => CloudPage(role: 'parent', arabic: widget.arabic),
          ),
        ),
        child: Text(tr('الاتصال التجريبي', 'Connected development')),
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
  List<Map<String, Object?>> recentAlerts = [];
  DashboardSummary? summary;
  UsageChangePolicy policy = const UsageChangePolicy();
  bool loading = true;
  bool sortPriority = false;
  String? error;
  int page = 0;
  List<dynamic> get orderedChildren {
    final list = List<dynamic>.from(children);
    if (sortPriority) {
      list.sort(
        (a, b) => ((b['importance'] as int?) ?? 50).compareTo(
          (a['importance'] as int?) ?? 50,
        ),
      );
    }
    return list;
  }

  String tr(String a, String e) => widget.arabic ? a : e;
  String severityLabel(String value) => switch (value) {
    'low' => tr('منخفض', 'Low'),
    'medium' => tr('متوسط', 'Medium'),
    'high' => tr('مرتفع', 'High'),
    _ => value,
  };
  @override
  void initState() {
    super.initState();
    load();
    assert(() {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final viewport = MediaQuery.of(context);
        debugPrint(
          'Hisn parent viewport: ${viewport.size.width} x ${viewport.size.height} logical pixels; DPR ${viewport.devicePixelRatio}',
        );
      });
      return true;
    }());
  }

  Future<void> load() async {
    try {
      final data = await widget.api.call('/children', token: widget.token);
      final local = widget.api;
      final nextSummary = local is LocalApi
          ? await local.dashboard(widget.token, DateTime.now())
          : null;
      final nextPolicy = local is LocalApi
          ? await local.usagePolicy(widget.token)
          : const UsageChangePolicy();
      if (local is LocalApi) {
        await local.refreshUsageAlerts(widget.token, DateTime.now());
      }
      final nextAlerts = local is LocalApi
          ? await local.usageAlerts(widget.token)
          : <Map<String, Object?>>[];
      if (mounted) {
        setState(() {
          children = data as List;
          summary = nextSummary;
          policy = nextPolicy;
          recentAlerts = nextAlerts.take(2).toList();
          error = null;
        });
      }
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> add({Map<String, dynamic>? existing}) async {
    var name = existing?['name'] as String? ?? '';
    var age = existing == null ? '' : '${existing['age']}';
    var importance = ((existing?['importance'] as int?) ?? 50).toDouble();
    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, updateDialog) => AlertDialog(
          title: Text(
            existing == null
                ? tr('إضافة طفل', 'Add child')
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
                const SizedBox(height: 12),
                Text(
                  '${tr('أولوية المتابعة', 'Review priority')}: ${importance.round()}%',
                ),
                Slider(
                  value: importance,
                  min: 0,
                  max: 100,
                  divisions: 100,
                  label: '${importance.round()}%',
                  onChanged: (value) => updateDialog(() => importance = value),
                ),
                Text(
                  tr(
                    'اختيار يدوي ولا يمثل مستوى الخطر.',
                    'A manual priority, not a risk score.',
                  ),
                ),
              ],
            ),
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
                    existing == null
                        ? '/children'
                        : '/children/${existing['id']}',
                    method: existing == null ? 'POST' : 'PATCH',
                    token: widget.token,
                    body: {
                      'name': name,
                      'age': int.tryParse(age) ?? 0,
                      'importance': importance.round(),
                    },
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
      ),
    );
  }

  Future<void> editUsagePolicy() async {
    final local = widget.api;
    if (local is! LocalApi) return;
    await showDialog<void>(
      context: context,
      builder: (_) => UsagePolicyDialog(
        initial: policy,
        arabic: widget.arabic,
        onSave: (next) async {
          await local.saveUsagePolicy(widget.token, next);
          if (mounted) setState(() => policy = next);
        },
      ),
    );
  }

  Future<void> deleteProfile(Map<String, dynamic> child) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(tr('حذف الملف التجريبي؟', 'Delete demo profile?')),
        content: Text(
          tr(
            'سيتم حذف الملف ونشاطه المحلي.',
            'This removes the profile and its local activity.',
          ),
        ),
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
      await widget.api.call(
        '/children/${child['id']}',
        method: 'DELETE',
        token: widget.token,
      );
      await load();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr('تعذر حذف الملف.', 'Could not delete the profile.'),
            ),
          ),
        );
      }
    }
  }

  Future<void> openUsageAlerts() async {
    final local = widget.api;
    if (local is! LocalApi) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => UsageAlertsPage(
          api: local,
          owner: widget.token,
          arabic: widget.arabic,
        ),
      ),
    );
    if (mounted) await load();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(tr('حِصن', 'Hisn')),
          Text(
            page == 2
                ? tr('تقرير بسيط ومفيد', 'A helpful report')
                : tr('مساحة العائلة', 'Family space'),
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
      actions: [
        if (widget.api is LocalApi)
          IconButton(
            tooltip: tr('مؤشرات الاستخدام', 'Usage alerts'),
            icon: const Icon(Icons.notifications_outlined),
            onPressed: openUsageAlerts,
          ),
        if (MediaQuery.sizeOf(context).width >= 600)
          IconButton(
            onPressed: widget.onLanguage,
            icon: const Icon(Icons.translate),
            tooltip: 'Language',
          ),
        if (MediaQuery.sizeOf(context).width >= 600)
          IconButton(
            onPressed: widget.onTheme,
            icon: Icon(widget.dark ? Icons.light_mode : Icons.dark_mode),
            tooltip: 'Theme',
          ),
        if (MediaQuery.sizeOf(context).width >= 600)
          IconButton(
            onPressed: widget.onLogout,
            icon: const Icon(Icons.logout),
            tooltip: 'Sign out',
          ),
        if (MediaQuery.sizeOf(context).width < 600)
          PopupMenuButton<String>(
            tooltip: tr('المزيد', 'More'),
            onSelected: (choice) {
              if (choice == 'language') widget.onLanguage();
              if (choice == 'theme') widget.onTheme();
              if (choice == 'logout') widget.onLogout();
            },
            itemBuilder: (_) => [
              PopupMenuItem(
                value: 'language',
                child: Text(tr('اللغة', 'Language')),
              ),
              PopupMenuItem(
                value: 'theme',
                child: Text(tr('المظهر', 'Appearance')),
              ),
              PopupMenuItem(
                value: 'logout',
                child: Text(tr('تسجيل الخروج', 'Sign out')),
              ),
            ],
          ),
      ],
    ),
    body: Row(
      children: [
        if ((MediaQuery.sizeOf(context).width >= 720 &&
            MediaQuery.sizeOf(context).height >= 520))
          NavigationRail(
            selectedIndex: page,
            onDestinationSelected: (i) => setState(() => page = i),
            labelType: NavigationRailLabelType.all,
            backgroundColor: Theme.of(context).colorScheme.surface,
            indicatorColor: Theme.of(context).colorScheme.primaryContainer,
            selectedIconTheme: IconThemeData(
              color: Theme.of(context).colorScheme.primary,
            ),
            selectedLabelTextStyle: TextStyle(
              color: Theme.of(context).colorScheme.primary,
              fontWeight: FontWeight.bold,
              fontFamily: 'Cairo',
            ),
            destinations: [
              NavigationRailDestination(
                icon: const Icon(Icons.dashboard_outlined),
                label: Text(tr('الرئيسية', 'Home')),
              ),
              NavigationRailDestination(
                icon: const Icon(Icons.bar_chart_rounded),
                label: Text(tr('النشاط', 'Activity')),
              ),
              NavigationRailDestination(
                icon: const Icon(Icons.description_outlined),
                label: Text(tr('التقارير', 'Reports')),
              ),
              NavigationRailDestination(
                icon: const Icon(Icons.lightbulb_outline),
                label: Text(tr('الإرشادات', 'Guidance')),
              ),
              NavigationRailDestination(
                icon: const Icon(Icons.settings_outlined),
                label: Text(tr('الإعدادات', 'Settings')),
              ),
              NavigationRailDestination(
                icon: const Icon(Icons.family_restroom_rounded),
                label: Text(tr('الأطفال', 'Children')),
              ),
            ],
          ),
        Expanded(
          child: SafeArea(
            child: HisnContentShell(
              child: loading
                  ? const Center(child: CircularProgressIndicator())
                  : RefreshIndicator(
                      onRefresh: load,
                      child: ListView(
                        key: ValueKey<int>(page),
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
                            ParentHomeOverview(
                              arabic: widget.arabic,
                              children: orderedChildren,
                              summary: summary,
                              alertCount: recentAlerts.length,
                              onAdd: add,
                              onAlerts: openUsageAlerts,
                              onGuidance: () => setState(() => page = 3),
                              onChild: (c) => Navigator.push(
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
                          ] else if (page == 5) ...[
                            Text(
                              tr('الأطفال', 'Children'),
                              style: Theme.of(context).textTheme.headlineSmall,
                            ),
                            const SizedBox(height: 12),
                            SwitchListTile(
                              title: Text(
                                tr(
                                  'الترتيب حسب أولوية المتابعة',
                                  'Sort by review priority',
                                ),
                              ),
                              value: sortPriority,
                              onChanged: (value) =>
                                  setState(() => sortPriority = value),
                            ),
                            for (final c in orderedChildren)
                              Card(
                                child: ListTile(
                                  leading: CircleAvatar(
                                    child: Icon(
                                      Icons.person_outline_rounded,
                                      color: Theme.of(context)
                                          .colorScheme
                                          .primary,
                                    ),
                                  ),
                                  title: Text('${c['name']}'),
                                  subtitle: Text(
                                    tr(
                                      '${c['age']} سنة · ملف تجريبي · أولوية ${c['importance'] ?? 50}%',
                                      '${c['age']} years · demo profile · priority ${c['importance'] ?? 50}%',
                                    ),
                                  ),
                                  trailing: PopupMenuButton<String>(
                                    tooltip: tr(
                                      'خيارات الملف',
                                      'Profile options',
                                    ),
                                    onSelected: (value) {
                                      final child = Map<String, dynamic>.from(
                                        c as Map,
                                      );
                                      if (value == 'edit') {
                                        add(existing: child);
                                      }
                                      if (value == 'delete') {
                                        deleteProfile(child);
                                      }
                                    },
                                    itemBuilder: (context) => [
                                      PopupMenuItem(
                                        value: 'edit',
                                        child: Text(
                                          tr('تعديل الملف', 'Edit profile'),
                                        ),
                                      ),
                                      PopupMenuItem(
                                        value: 'delete',
                                        child: Text(
                                          tr('حذف الملف', 'Delete profile'),
                                        ),
                                      ),
                                    ],
                                  ),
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
                            const SizedBox(height: 12),
                            FilledButton.icon(
                              onPressed: add,
                              icon: const Icon(Icons.add_rounded),
                              label: Text(tr('إضافة طفل', 'Add child')),
                            ),
                          ] else if (page == 1) ...[
                            Text(
                              tr('تحليلات النشاط', 'Activity analytics'),
                              style: Theme.of(context).textTheme.headlineMedium,
                            ),
                            const SizedBox(height: 12),
                            if (summary != null)
                              FamilyUsageOverview(
                                summary: summary!,
                                arabic: widget.arabic,
                              )
                            else
                              Text(
                                tr(
                                  'لا تتوفر بيانات حالياً.',
                                  'No data is available.',
                                ),
                              ),
                            if (summary != null)
                              UsageChangeCard(
                                summary: summary!,
                                arabic: widget.arabic,
                                policy: policy,
                              ),
                            Text(
                              tr('النشاط الأخير', 'Recent activity'),
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                            if (children.every((c) => c['recent'] == null))
                              Text(
                                tr('لا توجد سجلات محلية.', 'No local records.'),
                              )
                            else
                              ...children
                                  .where((c) => c['recent'] != null)
                                  .map(
                                    (c) => ListTile(
                                      title: Text(
                                        '${c['name']} · ${c['recent']['category']}',
                                      ),
                                      subtitle: Text(
                                        "DEMO · ${c['recent']['day']} · ${c['recent']['minutes']} ${tr('دقيقة', 'min')}",
                                      ),
                                    ),
                                  ),
                            Text(
                              tr(
                                'مؤشرات الاستخدام الأخيرة',
                                'Recent usage indicators',
                              ),
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                            if (recentAlerts.isEmpty)
                              Text(
                                tr(
                                  'لا توجد مؤشرات محفوظة؛ تتطلب المقارنة بيانات مكتملة.',
                                  'No stored indicators; comparison requires complete data.',
                                ),
                              )
                            else
                              ...recentAlerts.map(
                                (a) => ListTile(
                                  title: Text(
                                    '${a['child_name']} · ${severityLabel(a['severity'] as String)}',
                                  ),
                                  subtitle: Text(
                                    "${a['evaluation_day']} · DEMO · ${a['read'] == 0 ? tr('غير مقروء', 'Unread') : tr('مقروء', 'Read')}",
                                  ),
                                  onTap: openUsageAlerts,
                                ),
                              ),
                            Wrap(
                              spacing: 8,
                              children: [
                                OutlinedButton.icon(
                                  onPressed: () => setState(() => page = 2),
                                  icon: const Icon(Icons.description_outlined),
                                  label: Text(
                                    tr('فتح التقارير', 'Open reports'),
                                  ),
                                ),
                                OutlinedButton.icon(
                                  onPressed: () => setState(() => page = 3),
                                  icon: const Icon(Icons.lightbulb_outline),
                                  label: Text(
                                    tr('فتح الإرشادات', 'Open guidance'),
                                  ),
                                ),
                                TextButton.icon(
                                  onPressed: openUsageAlerts,
                                  icon: const Icon(
                                    Icons.notifications_outlined,
                                  ),
                                  label: Text(
                                    tr('سجل المؤشرات', 'Indicator history'),
                                  ),
                                ),
                              ],
                            ),
                            if (summary != null)
                              FamilyUsageOverview(
                                summary: summary!,
                                arabic: widget.arabic,
                              ),
                          ] else if (page == 2) ...[
                            if (widget.api is LocalApi)
                              LocalReportView(
                                api: widget.api as LocalApi,
                                owner: widget.token,
                                arabic: widget.arabic,
                              )
                            else
                              Text(
                                tr(
                                  '??????? ?????? ??? ????.',
                                  'Local report unavailable.',
                                ),
                              ),
                          ] else if (page == 3) ...[
                            Text(
                              tr('إرشادات الأسرة', 'Family guidance'),
                              style: Theme.of(context).textTheme.headlineMedium,
                            ),
                            const SizedBox(height: 12),
                            Card(
                              child: Padding(
                                padding: const EdgeInsets.all(20),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      tr(
                                        'إرشادات دون اتصال',
                                        'Offline guidance',
                                      ),
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleLarge,
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      tr(
                                        'هذه نصائح عامة وليست تشخيصاً أو تقييماً للطفل.',
                                        'These are general suggestions, not a diagnosis or an assessment of a child.',
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    Text(
                                      tr(
                                        '• اتفقوا معاً على فترات راحة تناسب روتين الأسرة.',
                                        '• Agree on screen breaks that fit your family’s routine.',
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      tr(
                                        '• تحدثوا عن الأنشطة الرقمية باهتمام ومن دون أحكام.',
                                        '• Talk about online activities with curiosity, without judgment.',
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      tr(
                                        '• البيانات المعروضة تجريبية وليست من جهاز طفل.',
                                        '• The displayed activity is fictional, not from a child’s device.',
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ] else ...[
                            Text(
                              tr('الإعدادات والخصوصية', 'Settings and privacy'),
                              style: Theme.of(context).textTheme.headlineMedium,
                            ),
                            SwitchListTile(
                              title: Text(tr('الوضع الداكن', 'Dark mode')),
                              value: widget.dark,
                              onChanged: (_) => widget.onTheme(),
                            ),
                            ListTile(
                              title: Text(tr('اللغة', 'Language')),
                              subtitle: Text(
                                widget.arabic ? 'العربية' : 'English',
                              ),
                              trailing: const Icon(Icons.translate),
                              onTap: widget.onLanguage,
                            ),
                            ListTile(
                              leading: const Icon(Icons.security_outlined),
                              title: Text(tr('الأذونات', 'Permissions')),
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute<void>(
                                  builder: (_) => PermissionsPage(
                                    arabic: widget.arabic,
                                    usageStatus: () async => null,
                                    notificationStatus:
                                        nativeNotificationStatus,
                                    manageUsage: null,
                                    requestNotifications:
                                        requestNativeNotificationPermission,
                                  ),
                                ),
                              ),
                            ),
                            ListTile(
                              leading: const Icon(Icons.bar_chart_rounded),
                              title: Text(tr('النشاط', 'Activity')),
                              onTap: () => setState(() => page = 1),
                            ),
                            ListTile(
                              leading: const Icon(Icons.lightbulb_outline),
                              title: Text(tr('الإرشادات', 'Guidance')),
                              onTap: () => setState(() => page = 3),
                            ),
                            ListTile(
                              title: Text(
                                tr('الاتصال التجريبي', 'Connected development'),
                              ),
                              trailing: const Icon(Icons.cloud_outlined),
                              onTap: () => Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => CloudPage(
                                    role: 'parent',
                                    arabic: widget.arabic,
                                  ),
                                ),
                              ),
                            ),
                            ListTile(
                              title: Text(
                                tr(
                                  'حدود تغير الاستخدام',
                                  'Usage change thresholds',
                                ),
                              ),
                              subtitle: Text(
                                tr(
                                  'قواعد محلية قابلة للتعديل؛ ليست تقييماً للسلامة.',
                                  'Editable local comparison rules; not a safety assessment.',
                                ),
                              ),
                              trailing: const Icon(Icons.tune),
                              onTap: editUsagePolicy,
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
                                'ربط جهاز طفل حقيقي غير متاح. الاتصال التجريبي يستخدم بيانات خيالية فقط.',
                                'Real child-device pairing is unavailable. Connected development uses fictional data only.',
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
            ),
          ),
        ),
      ],
    ),
    bottomNavigationBar:
        (MediaQuery.sizeOf(context).width >= 720 &&
            MediaQuery.sizeOf(context).height >= 520)
        ? null
        : SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 10),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surface,
                  borderRadius: BorderRadius.circular(22),
                ),
                child: SizedBox(
                  height: 60,
                  child: Row(
                    children: [
                      for (final item in <(int, String)>[
                        (0, tr('الرئيسية', 'Home')),
                        (5, tr('الأطفال', 'Children')),
                        (2, tr('التقارير', 'Reports')),
                        (4, tr('الإعدادات', 'Settings')),
                      ])
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              vertical: 6,
                              horizontal: 2,
                            ),
                            child: Material(
                              color: page == item.$1
                                  ? Theme.of(context)
                                        .colorScheme
                                        .primaryContainer
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(100),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(100),
                                onTap: () => setState(() => page = item.$1),
                                child: ConstrainedBox(
                                  constraints: const BoxConstraints(
                                    minHeight: 48,
                                  ),
                                  child: Center(
                                    child: Text(
                                      item.$2,
                                      textAlign: TextAlign.center,
                                      style: Theme.of(context)
                                          .textTheme
                                          .labelMedium
                                          ?.copyWith(
                                            color: Theme.of(context)
                                                .colorScheme
                                                .primary,
                                            fontWeight: FontWeight.w600,
                                          ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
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
  LocalReport? report;
  String? error;
  late Map<String, dynamic> prefs;
  String tr(String a, String e) => widget.arabic ? a : e;

  Widget demoWeekChart(BuildContext context) {
    final now = DateTime.now();
    final days = List.generate(
      7,
      (i) => DateTime(now.year, now.month, now.day - 6 + i),
    );
    final values = List<int>.filled(7, 0);
    final present = List<bool>.filled(7, false);
    for (final record in activities ?? []) {
      final date = DateTime.tryParse('${record['occurred_at']}')?.toLocal();
      if (date == null) continue;
      for (var i = 0; i < days.length; i++) {
        if (date.year == days[i].year &&
            date.month == days[i].month &&
            date.day == days[i].day) {
          values[i] += (record['minutes'] as num?)?.toInt() ?? 0;
          present[i] = true;
        }
      }
    }
    final max = values.fold<int>(0, (a, b) => a > b ? a : b);
    final scheme = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              tr('الاستخدام خلال الأسبوع', 'Usage this week'),
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                color: scheme.primary,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (var i = 0; i < days.length; i++)
                  Expanded(
                    child: Tooltip(
                      message:
                          '${days[i].month}/${days[i].day} · ${present[i] ? hisnDuration(values[i], widget.arabic) : tr('غير متاح', 'Unavailable')}',
                      child: Column(
                        children: [
                          SizedBox(
                            height: 100,
                            child: Align(
                              alignment: Alignment.bottomCenter,
                              child: Container(
                                width: 24,
                                height: max == 0 ? 4 : 4 + 90 * values[i] / max,
                                decoration: BoxDecoration(
                                  color: present[i]
                                      ? (i == 6
                                            ? scheme.primary
                                            : HisnColors.mint)
                                      : scheme.outlineVariant,
                                  borderRadius: BorderRadius.circular(9),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '${days[i].day}',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              tr(
                'بيانات تجريبية؛ الأيام دون سجلات غير متاحة.',
                'Fictional data; days without records are unavailable.',
              ),
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }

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
      final api = widget.api;
      final nextReport = api is LocalApi
          ? await api.localReport(
              widget.token,
              DateTime.now(),
              7,
              childId: widget.child['id'] as int,
            )
          : null;
      if (mounted) {
        setState(() {
          activities = x;
          report = nextReport;
        });
      }
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(tr('حِصن', 'Hisn')),
          Text(
            tr('تفاصيل الطفل', 'Child details'),
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    ),
    body: ListView(
      padding: const EdgeInsets.all(20),
      children: [
        HisnWelcomeCard(
          title: '${widget.child['name']}',
          subtitle: tr(
            '${widget.child['age']} سنة · ملف تجريبي غير مرتبط بجهاز',
            '${widget.child['age']} years · unlinked demo profile',
          ),
          icon: Icons.person_outline_rounded,
        ),
        if (report != null) ...[
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: HisnStatCard(
                  label: tr('اليوم', 'Today'),
                  value: report!.dailyComplete.last
                      ? hisnDuration(report!.dailyMinutes.last, widget.arabic)
                      : tr('غير متاح', 'Unavailable'),
                  caption: tr('وقت التطبيقات', 'App time'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: HisnStatCard(
                  label: tr('التغير', 'Change'),
                  value: report!.changePercent == null
                      ? '—'
                      : '${report!.changePercent!.toStringAsFixed(0)}%',
                  caption: tr('عن الأسبوع الماضي', 'Against last week'),
                  accent: true,
                ),
              ),
            ],
          ),
        ],
        if (activities != null) demoWeekChart(context),
        if (report != null && report!.categoryMinutes.isNotEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tr('الأنشطة الأكثر استخداماً', 'Most-used activities'),
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: Theme.of(context).colorScheme.primary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  for (final entry
                      in (report!.categoryMinutes.entries.toList()
                            ..sort((a, b) => b.value.compareTo(a.value)))
                          .take(3))
                    ListTile(
                      dense: true,
                      title: Text(entry.key),
                      trailing: Text(hisnDuration(entry.value, widget.arabic)),
                    ),
                ],
              ),
            ),
          ),
        if (widget.api is LocalApi)
          FilledButton.icon(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute<void>(
                builder: (_) => Scaffold(
                  appBar: AppBar(
                    title: Text(tr('تقرير أسبوعي', 'Weekly report')),
                  ),
                  body: ListView(
                    padding: const EdgeInsets.all(20),
                    children: [
                      LocalReportView(
                        api: widget.api as LocalApi,
                        owner: widget.token,
                        arabic: widget.arabic,
                        initialChildId: widget.child['id'] as int,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            icon: const Icon(Icons.description_outlined),
            label: Text(tr('عرض التقرير الأسبوعي', 'View weekly report')),
          ),
        ExpansionTile(
          title: Text(tr('التفضيلات', 'Preferences')),
          children: prefs.entries
              .map(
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
                        ScaffoldMessenger.of(
                          context,
                        ).showSnackBar(SnackBar(content: Text(e.toString())));
                      }
                    }
                  },
                ),
              )
              .toList(),
        ),
        ExpansionTile(
          title: Text(tr('سجل النشاط', 'Activity history')),
          children: [
            if (error != null) Text(error!),
            if (activities == null && error == null)
              const Center(child: CircularProgressIndicator()),
            if (activities != null && activities!.isEmpty)
              Text(tr('لا يوجد نشاط', 'No activity')),
            ...?activities?.map(
              (a) => ListTile(
                title: Text(
                  '${a['category']} · ${hisnDuration((a['minutes'] as num).toInt(), widget.arabic)}',
                ),
                subtitle: Text('${a['occurred_at']}'),
                trailing: a['source'] == 'demo'
                    ? const Chip(label: Text('DEMO'))
                    : null,
              ),
            ),
          ],
        ),
      ],
    ),
  );
}
