// ignore_for_file: deprecated_member_use
import 'dart:convert';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:firasah_parent/design/hisn_theme.dart';
import 'package:sqflite/sqflite.dart';
import 'package:firasah_parent/data/sqlite_account_repository.dart';
import 'package:firasah_parent/data/sqlite_usage_repository.dart';
import 'package:firasah_parent/domain/account_repository.dart';
import 'package:firasah_parent/domain/demo_usage.dart';

import 'presentation/child_activity_page.dart';
import 'presentation/child_home_view.dart';
import 'presentation/child_information_page.dart';
import 'presentation/usage_access_page.dart';
import 'presentation/assistant_page.dart';
import 'presentation/family_setup_page.dart';
import 'services/offline_assistant.dart';
import 'services/child_monitoring.dart';

import 'package:firasah_parent/cloud/cloud_page.dart';
import 'package:firasah_parent/cloud/cloud_client.dart' show hisnPublicBeta;
import 'package:firasah_parent/cloud/parent_notifications.dart';
import 'package:firasah_parent/presentation/permissions_page.dart';

void main() => runApp(const ChildApp());

class ChildApp extends StatefulWidget {
  const ChildApp({
    super.key,
    this.directory,
    this.iterations = 210000,
    this.onExit,
    this.initialArabic = true,
  });
  final String? directory;
  final int iterations;
  final Future<void> Function()? onExit;
  final bool initialArabic;
  @override
  State<ChildApp> createState() => _ChildAppState();
}

class _ChildAppState extends State<ChildApp> with WidgetsBindingObserver {
  SqliteAccountRepository? accounts;
  SqliteUsageRepository? usage;
  LocalAccount? user;
  ChildMonitoring? monitoring;
  OfflineAssistant? assistant;
  MonitoringStatus? monitoringStatus;
  late bool arabic;
  bool dark = false, loading = true, register = false;
  int page = 0;
  String? error;
  final name = TextEditingController(),
      age = TextEditingController(),
      email = TextEditingController(),
      password = TextEditingController(),
      confirmation = TextEditingController();
  String tr(String ar, String en) => arabic ? ar : en;
  @override
  void initState() {
    super.initState();
    arabic = widget.initialArabic;
    WidgetsBinding.instance.addObserver(this);
    initialize();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) updateMonitoringStatus();
  }

  Future<void> updateMonitoringStatus() async {
    final account = user;
    final controller = monitoring;
    if (account == null || controller == null) return;
    try {
      final next = await controller.status(account.id);
      if (mounted && user?.id == account.id) {
        setState(() => monitoringStatus = next);
      }
    } catch (_) {
      if (mounted && user?.id == account.id) {
        setState(() => monitoringStatus = null);
      }
    }
  }

  String monitoringLabel() {
    final status = monitoringStatus;
    if (status?.active == true) {
      return tr('الجمع اليدوي مفعّل', 'Manual collection enabled');
    }
    if (status?.enabled == true) {
      return tr(
        'إذن الاستخدام مسحوب أو غير متاح',
        'Android access revoked or unavailable',
      );
    }
    return tr('المراقبة غير نشطة', 'Monitoring is not active');
  }

  Future<void> openUsageAccess(BuildContext viewContext) async {
    final controller = monitoring;
    final account = user;
    final repository = usage;
    if (controller == null || account == null || repository == null) return;
    await Navigator.of(viewContext).push(
      MaterialPageRoute<void>(
        builder: (_) => UsageAccessPage(
          controller: controller,
          usage: repository,
          owner: account.id,
          arabic: arabic,
        ),
      ),
    );
    await updateMonitoringStatus();
  }

  Future<void> initialize() async {
    final dir = widget.directory ?? await getDatabasesPath();
    final accountRepo = SqliteAccountRepository(
      await SqliteAccountRepository.open('$dir/child_accounts.db'),
      iterations: widget.iterations,
    );
    final usageRepo = SqliteUsageRepository(
      await SqliteUsageRepository.open('$dir/child_usage.db'),
    );
    final monitoringController = await ChildMonitoring.open(
      accountRepo,
      usageRepo,
    );
    final assistantController = await OfflineAssistant.open(accountRepo);
    final existing = await accountRepo.db.query(
      'accounts',
      where: 'identifier = ?',
      whereArgs: ['child@firasah.test'],
    );
    if (existing.isEmpty) {
      final previous = await accountRepo.restoreSession();
      final demo = await accountRepo.register(
        displayName: 'Demo Child',
        identifier: 'child@firasah.test',
        password: 'Demo@123456',
        role: AccountRole.child,
        age: 12,
      );
      await usageRepo.upsertAll(demoUsageFor(demo.id, DateTime.now()));
      await accountRepo.signOut();
      if (previous != null) {
        await accountRepo.db.insert('session', {
          'singleton': 1,
          'account_id': previous.id,
        });
      }
    }
    final session = await accountRepo.restoreSession();
    final status = session?.role == AccountRole.child
        ? await monitoringController.status(session!.id)
        : null;
    if (mounted) {
      setState(() {
        accounts = accountRepo;
        usage = usageRepo;
        monitoring = monitoringController;
        assistant = assistantController;
        monitoringStatus = status;
        user = session?.role == AccountRole.child ? session : null;
        loading = false;
      });
    }
  }

  Future<void> finishFamilySetup(
    String base,
    Map<String, dynamic> profile,
    Map<String, dynamic> device,
  ) async {
    final profileId = profile['id'];
    final deviceId = device['device_id'];
    final credential = device['device_token'];
    if (profileId is! String ||
        deviceId is! String ||
        credential is! String ||
        profile['name'] is! String ||
        profile['age'] is! int ||
        device['synthetic'] != true ||
        device['real_monitoring_enabled'] != false) {
      throw const FormatException();
    }
    const storage = FlutterSecureStorage();
    final localKey = 'hisn_family_local_$profileId';
    var localSecret = await storage.read(key: localKey);
    if (localSecret == null) {
      final random = Random.secure();
      localSecret = base64UrlEncode(
        List<int>.generate(32, (_) => random.nextInt(256)),
      );
      await storage.write(key: localKey, value: localSecret);
    }
    final identifier = 'family-profile-$profileId';
    LocalAccount? account;
    try {
      account = await accounts!.signIn(
        identifier: identifier,
        password: localSecret,
      );
      account ??= await accounts!.register(
        displayName: profile['name'] as String,
        identifier: identifier,
        password: localSecret,
        role: AccountRole.child,
        age: profile['age'] as int,
      );
      // A fresh setup never resumes prior monitoring without a new opt-in.
      await monitoring!.disable(account.id);
      await storage.write(
        key: 'hisn_family_device_${account.id}',
        value: jsonEncode({
          'base': base,
          'device_id': deviceId,
          'device_token': credential,
          'profile_id': profileId,
        }),
      );
      final status = await monitoring!.status(account.id);
      if (mounted)
        setState(() {
          user = account;
          monitoringStatus = status;
          page = 0;
        });
    } catch (_) {
      if (account != null) {
        await storage.delete(key: 'hisn_family_device_${account.id}');
      }
      await accounts!.signOut();
      rethrow;
    }
  }

  Future<void> submit() async {
    setState(() {
      loading = true;
      error = null;
    });
    try {
      LocalAccount? result;
      if (register) {
        if (password.text != confirmation.text) {
          throw StateError('Passwords do not match');
        }
        result = await accounts!.register(
          displayName: name.text,
          identifier: email.text,
          password: password.text,
          role: AccountRole.child,
          age: int.tryParse(age.text),
        );
      } else {
        result = await accounts!.signIn(
          identifier: email.text,
          password: password.text,
        );
      }
      if (result == null || result.role != AccountRole.child) {
        await accounts!.signOut();
        throw StateError('Invalid child credentials');
      }
      final status = await monitoring!.status(result.id);
      if (mounted) {
        setState(() {
          user = result;
          monitoringStatus = status;
          page = 0;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => error = tr(
            'تحقق من البيانات وحاول مجدداً',
            'Check your details and try again',
          ),
        );
      }
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    name.dispose();
    age.dispose();
    email.dispose();
    password.dispose();
    confirmation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'Hisn',
    theme: HisnTheme.light,
    darkTheme: HisnTheme.dark,
    themeMode: dark ? ThemeMode.dark : ThemeMode.light,
    builder: (_, child) => Directionality(
      textDirection: arabic ? TextDirection.rtl : TextDirection.ltr,
      child: HisnResponsiveShell(child: child!),
    ),
    home: Builder(
      builder: (viewContext) => loading
          ? const Scaffold(body: Center(child: CircularProgressIndicator()))
          : user == null
          ? login(viewContext)
          : home(viewContext),
    ),
  );
  Widget login(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 450),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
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
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: TextButton(
                    onPressed: () => setState(() => arabic = !arabic),
                    child: Text(arabic ? 'English' : 'العربية'),
                  ),
                ),
                const Icon(Icons.shield_outlined, size: 72),
                const SizedBox(height: 12),
                Text(
                  tr('حِصن', 'Hisn'),
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineLarge,
                ),
                Text(
                  tr(
                    'خلف كل طفل آمن، حماية واعية',
                    'Thoughtful protection for every child',
                  ),
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                Text(
                  tr(
                    'حساب محلي تجريبي. لا توجد مشاركة تلقائية مع ولي الأمر.',
                    'Local prototype account. Nothing is automatically shared with a parent.',
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                if (register) ...[
                  TextField(
                    controller: name,
                    decoration: InputDecoration(
                      labelText: tr('الاسم', 'Display name'),
                    ),
                  ),
                  TextField(
                    controller: age,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(labelText: tr('العمر', 'Age')),
                  ),
                ],
                TextField(
                  controller: email,
                  decoration: InputDecoration(
                    labelText: tr('البريد أو المعرّف', 'Email or identifier'),
                  ),
                ),
                TextField(
                  controller: password,
                  obscureText: true,
                  decoration: InputDecoration(
                    labelText: tr('كلمة المرور', 'Password'),
                  ),
                ),
                if (register)
                  TextField(
                    controller: confirmation,
                    obscureText: true,
                    decoration: InputDecoration(
                      labelText: tr('تأكيد كلمة المرور', 'Confirm password'),
                    ),
                  ),
                if (error != null)
                  Text(
                    error!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                const SizedBox(height: 20),
                FilledButton(
                  onPressed: submit,
                  child: Text(
                    register
                        ? tr('إنشاء حساب', 'Create account')
                        : tr('تسجيل الدخول', 'Sign in'),
                  ),
                ),
                TextButton(
                  onPressed: () => setState(() {
                    register = !register;
                    error = null;
                  }),
                  child: Text(
                    register
                        ? tr('لدي حساب', 'I have an account')
                        : tr('إنشاء حساب', 'Create account'),
                  ),
                ),
                if (!hisnPublicBeta)
                  Builder(
                    builder: (viewContext) => OutlinedButton.icon(
                      onPressed: () => Navigator.of(viewContext).push(
                        MaterialPageRoute<void>(
                          builder: (_) => FamilySetupPage(
                            arabic: arabic,
                            api: DevelopmentFamilySetupApi(),
                            onSetup: finishFamilySetup,
                          ),
                        ),
                      ),
                      icon: const Icon(Icons.family_restroom_outlined),
                      label: Text(
                        tr(
                          'إعداد عائلي تجريبي بإذن ولي الأمر',
                          'Parent-authorized fictional setup',
                        ),
                      ),
                    ),
                  ),
                Builder(
                  builder: (viewContext) => OutlinedButton(
                    onPressed: () => Navigator.of(viewContext).push(
                      MaterialPageRoute<void>(
                        builder: (_) =>
                            CloudPage(role: 'child', arabic: arabic),
                      ),
                    ),
                    child: Text(
                      tr('الاتصال التجريبي', 'Connected development'),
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
  Widget home(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(tr('حِصن', 'Hisn')),
          Text(
            page == 1
                ? tr('نشاطي الرقمي', 'My digital activity')
                : page == 3
                ? tr('مساعد حِصن', 'Hisn assistant')
                : tr('مساحتي الآمنة', 'My safe space'),
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
      actions: [
        IconButton(
          tooltip: 'Language',
          onPressed: () => setState(() => arabic = !arabic),
          icon: const Icon(Icons.translate),
        ),
      ],
    ),
    body: Row(
      children: [
        if ((MediaQuery.sizeOf(context).width >= 720 &&
            MediaQuery.sizeOf(context).height >= 520))
          NavigationRail(
            selectedIndex: page,
            onDestinationSelected: (value) => setState(() => page = value),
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
                icon: const Icon(Icons.home_outlined),
                label: Text(tr('الرئيسية', 'Home')),
              ),
              NavigationRailDestination(
                icon: const Icon(Icons.bar_chart),
                label: Text(tr('نشاطي', 'My activity')),
              ),
              NavigationRailDestination(
                icon: const Icon(Icons.spa_outlined),
                label: Text(tr('صحتي الرقمية', 'Wellbeing')),
              ),
              NavigationRailDestination(
                icon: const Icon(Icons.chat_bubble_outline),
                label: Text(tr('مساعدي', 'Assistant')),
              ),
              NavigationRailDestination(
                icon: const Icon(Icons.settings_outlined),
                label: Text(tr('الإعدادات', 'Settings')),
              ),
            ],
          ),
        Expanded(
          child: SafeArea(
            child: HisnContentShell(
              child: page == 4
                  ? Builder(builder: (context) => settings(context))
                  : page == 3
                  ? AssistantPage(
                      assistant: assistant!,
                      owner: user!.id,
                      arabic: arabic,
                    )
                  : page == 2
                  ? Builder(builder: (context) => wellbeing(context))
                  : page == 0
                  ? ChildHomeView(
                      name: user!.displayName,
                      owner: user!.id,
                      arabic: arabic,
                      usage: usage!,
                      monitoring: monitoring!,
                      onActivity: () => setState(() => page = 1),
                      onAssistant: () => setState(() => page = 3),
                      onWellbeing: () => setState(() => page = 2),
                    )
                  : ChildActivityPage(
                      repository: usage!,
                      monitoring: monitoring!,
                      owner: user!.id,
                      arabic: arabic,
                      status: monitoringLabel(),
                      onPermissions: () => openUsageAccess(context),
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
        : HisnPhoneNavigation(
            selected: page,
            onSelect: (v) => setState(() => page = v),
            items: [
              (0, tr('الرئيسية', 'Home')),
              (1, tr('نشاطي', 'My activity')),
              (3, tr('مساعدي', 'Assistant')),
              (4, tr('الإعدادات', 'Settings')),
            ],
          ),
  );
  Widget wellbeing(BuildContext viewContext) => ListView(
    padding: const EdgeInsets.all(24),
    children: [
      Text(
        tr('صحتي الرقمية', 'Digital wellbeing'),
        style: Theme.of(viewContext).textTheme.headlineMedium,
      ),
      const SizedBox(height: 12),
      Card(
        child: ListTile(
          leading: const Icon(Icons.pause_circle_outline),
          title: Text(tr('خذ استراحة', 'Take a break')),
          subtitle: Text(
            tr(
              'اختر وقتاً مناسباً للراحة والحركة بين الأنشطة.',
              'Choose a comfortable time to rest and move between activities.',
            ),
          ),
        ),
      ),
      Card(
        child: ListTile(
          leading: const Icon(Icons.people_outline),
          title: Text(tr('تحدث مع شخص بالغ تثق به', 'Talk to a trusted adult')),
          subtitle: Text(
            tr(
              'إذا أزعجك شيء عبر الإنترنت، يمكنك طلب المساعدة من شخص آمن تثق به.',
              'If something online upsets you, you can ask a safe adult you trust for help.',
            ),
          ),
        ),
      ),
      Card(
        child: ListTile(
          leading: const Icon(Icons.shield_outlined),
          title: Text(tr('احمِ معلوماتك', 'Protect your information')),
          subtitle: Text(
            tr(
              'فكّر قبل مشاركة معلوماتك الشخصية على الإنترنت.',
              'Pause before sharing personal information online.',
            ),
          ),
        ),
      ),
    ],
  );
  Widget settings(BuildContext contentContext) => ListView(
    padding: const EdgeInsets.all(24),
    children: [
      Text(
        tr('الخصوصية والإعدادات', 'Privacy and settings'),
        style: Theme.of(contentContext).textTheme.headlineMedium,
      ),
      SwitchListTile(
        title: Text(tr('الوضع الداكن', 'Dark mode')),
        value: dark,
        onChanged: (v) => setState(() => dark = v),
      ),
      ListTile(
        leading: const Icon(Icons.spa_outlined),
        title: Text(tr('صحتي الرقمية', 'Digital wellbeing')),
        onTap: () => setState(() => page = 2),
      ),
      ListTile(
        leading: const Icon(Icons.smart_toy_outlined),
        title: Text(tr('إعدادات المساعد', 'Assistant settings')),
        subtitle: Text(tr('يعمل دون اتصال', 'Works offline')),
        onTap: () => showDialog<void>(
          context: contentContext,
          builder: (context) => AlertDialog(
            title: Text(tr('إعدادات المساعد', 'Assistant settings')),
            content: Text(
              tr(
                'المساعد المحلي مفعّل. الاتصال بمزود خارجي غير متاح حتى تكتمل حماية الأطفال والموافقة المناسبة. لا تُرسل المحادثات إلى أي جهة.',
                'The local assistant is active. External providers are unavailable until child safety and appropriate consent are in place. Conversations are not sent elsewhere.',
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(tr('حسناً', 'OK')),
              ),
            ],
          ),
        ),
      ),
      ListTile(
        title: Text(monitoringLabel()),
        subtitle: Text(
          tr(
            'لا تُشارك بيانات الجهاز تلقائياً. الربط التجريبي يستخدم بيانات خيالية فقط.',
            'Device data is not shared automatically. Development pairing uses fictional data only.',
          ),
        ),
      ),
      ListTile(
        title: Text(tr('الاتصال التجريبي', 'Connected development')),
        leading: const Icon(Icons.cloud_outlined),
        onTap: () => Navigator.of(contentContext).push(
          MaterialPageRoute<void>(
            builder: (_) => CloudPage(role: 'child', arabic: arabic),
          ),
        ),
      ),
      ListTile(
        title: Text(
          tr(
            'المراقبة ومعلومات الإذن',
            'Monitoring and permission information',
          ),
        ),
        leading: const Icon(Icons.info_outline),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => openUsageAccess(contentContext),
      ),
      ListTile(
        title: Text(tr('الخصوصية والبيانات المحلية', 'Privacy and local data')),
        leading: const Icon(Icons.privacy_tip_outlined),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => Navigator.of(contentContext).push(
          MaterialPageRoute<void>(
            builder: (_) => ChildInformationPage(
              arabic: arabic,
              privacy: true,
              repository: usage!,
              owner: user!.id,
            ),
          ),
        ),
      ),
      ListTile(
        title: Text(tr('تسجيل الخروج', 'Sign out')),
        leading: const Icon(Icons.logout),
        onTap: () async {
          await accounts!.signOut();
          if (widget.onExit != null) {
            await widget.onExit!();
          } else if (mounted) {
            setState(() => user = null);
          }
        },
      ),
      ListTile(
        title: Text(tr('الأذونات', 'Permissions')),
        leading: const Icon(Icons.security_outlined),
        onTap: () => Navigator.of(contentContext).push(
          MaterialPageRoute<void>(
            builder: (_) => PermissionsPage(
              arabic: arabic,
              usageStatus: () async {
                final status = await monitoring!.status(user!.id);
                return status.available ? status.access : null;
              },
              notificationStatus: nativeNotificationStatus,
              manageUsage: () => openUsageAccess(contentContext),
              requestNotifications: requestNativeNotificationPermission,
            ),
          ),
        ),
      ),
    ],
  );
}
