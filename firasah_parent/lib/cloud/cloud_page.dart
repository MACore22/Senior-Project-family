// ignore_for_file: deprecated_member_use
import 'dart:convert';
import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kDebugMode;

import 'cloud_client.dart';
import 'fixture_queue.dart';
import 'fixture_sync.dart';
import 'synthetic_background.dart';
import 'connected_summary.dart';
import 'guardian_panel.dart';
import 'remove_test_device_button.dart';
import 'delete_cloud_account_button.dart';
import 'synthetic_analysis_card.dart';
import 'synthetic_notifications.dart';
import 'notification_store.dart';
import 'parent_notifications.dart';
import 'synthetic_benchmark.dart';
import 'connected_family_profiles.dart';

class CloudPage extends StatefulWidget {
  const CloudPage({
    super.key,
    required this.role,
    required this.arabic,
    this.notificationTarget,
  });
  final String role;
  final bool arabic;
  final NotificationTarget? notificationTarget;
  @override
  State<CloudPage> createState() => _CloudPageState();
}

class _CloudPageState extends State<CloudPage> with WidgetsBindingObserver {
  late final CloudClient client = CloudClient(widget.role);
  FixtureQueue? queue;
  final url = TextEditingController(text: 'http://10.0.2.2:8000');
  final email = TextEditingController();
  final password = TextEditingController();
  final previewProtection = TextEditingController();
  final code = TextEditingController();
  bool loading = true, busy = false;
  bool fixtureEnabled = false;
  bool serverDisablePending = false;
  String? message,
      invitationId,
      invitationToken,
      invitationStatus,
      childEmail,
      deviceId,
      deviceCredential,
      deviceRelationshipId,
      lastSync;
  int? expires;
  Map<String, dynamic>? preview;
  List<dynamic> relationships = [], usage = [];
  String tr(String a, String e) => widget.arabic ? a : e;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (!hisnPublicBeta) initialize();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    url.dispose();
    email.dispose();
    password.dispose();
    previewProtection.dispose();
    code.dispose();
    queue?.db.close();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refreshParentNotices();
  }

  void _refreshParentNotices() {
    if (Platform.isAndroid &&
        !hisnPublicBeta &&
        widget.role == 'parent' &&
        client.userId != null) {
      unawaited(
        runParentNotificationWorker({
          'owner': client.userId!,
          'arabic': widget.arabic,
        }),
      );
    }
  }

  Future<void> initialize() async {
    try {
      await client.restore();
      if (client.base != null) url.text = client.base!;
      if (widget.role == 'child') queue = await FixtureQueue.open();
      if (client.access != null) {
        await restoreDevice();
        await restoreInvitation();
        await refreshView();
        _refreshParentNotices();
        await openNotificationTarget();
      }
    } catch (_) {
      message = tr(
        'تعذر استعادة الاتصال. يمكنك المحاولة أو العمل دون اتصال.',
        'Could not restore the connection. Retry or use offline mode.',
      );
    }
    if (mounted) setState(() => loading = false);
  }

  Future<void> openNotificationTarget() async {
    final target = widget.notificationTarget;
    if (target == null ||
        widget.role != 'parent' ||
        client.userId != target.owner ||
        !relationships.any(
          (r) => r is Map && r['relationship_id'] == target.relationship,
        ))
      return;
    final store = await NotificationStore.open();
    try {
      final rows = await store.list(target.owner);
      if (!notificationTargetAllowed(
        target,
        client.userId,
        relationships,
        rows,
      ))
        return;
    } finally {
      await store.release();
    }
    await notificationRequest(
      '/api/v1/notifications/${target.notice}/read',
      'POST',
      null,
    );
    if (!mounted) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) showReport(target.relationship);
    });
  }

  void showReport(String relationshipId) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        content: SingleChildScrollView(
          child: SyntheticAnalysisCard(
            arabic: widget.arabic,
            load: () async => await client.call(
              '/api/v1/family/children/$relationshipId/analysis',
            ) as Map<String, dynamic>,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(tr('إغلاق', 'Close')),
          ),
        ],
      ),
    );
  }

  Future<void> restoreDevice() async {
    final raw = await client.readDevice();
    if (raw != null) {
      final d = jsonDecode(raw) as Map<String, dynamic>;
      deviceId = d['id'] as String;
      deviceCredential = d['credential'] as String;
      deviceRelationshipId = d['relationship_id'] as String?;
      lastSync = d['last_sync'] as String?;
      fixtureEnabled = d['consent'] == true;
      serverDisablePending = d['pending_disable'] == true;
    }
  }

  Future<void> restoreInvitation() async {
    if (widget.role != 'parent') return;
    final raw = await client.readInvitation();
    if (raw == null) return;
    final data = jsonDecode(raw) as Map<String, dynamic>;
    invitationId = data['id'] as String;
    invitationToken = data['token'] as String;
    expires = data['expires'] as int;
  }

  Future<void> action(Future<void> Function() operation) async {
    if (busy) return;
    setState(() {
      busy = true;
      message = null;
    });
    try {
      await operation();
    } on CloudFailure catch (e) {
      message = e.message;
    } on FormatException {
      message = tr('استجابة غير متوقعة.', 'Unexpected server response.');
    } catch (_) {
      message = tr(
        'تعذرت العملية. حاول مجدداً.',
        'Action failed. Please retry.',
      );
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> refreshView() async {
    if (widget.role == 'parent') {
      relationships =
          await client.call('/api/v1/family/children') as List<dynamic>;
      usage = await client.call('/api/v1/family/usage') as List<dynamic>;
      if (invitationId != null) {
        final i = await client.call(
          '/api/v1/pairing/invitations/$invitationId',
        ) as Map<String, dynamic>;
        invitationStatus = i['status'] as String;
        childEmail = i['child_email'] as String?;
      }
    } else {
      relationships =
          await client.call('/api/v1/family/relationships') as List<dynamic>;
      if (deviceId != null &&
          (relationships.isEmpty ||
              (deviceRelationshipId != null &&
                  !relationships.any(
                    (r) => r['relationship_id'] == deviceRelationshipId,
                  )))) {
        await queue?.discardPending(client.userId!, deviceId!);
        await client.clearDevice();
        await cancelSyntheticSync();
        deviceId = null;
        deviceCredential = null;
        deviceRelationshipId = null;
        fixtureEnabled = false;
      } else if (deviceId != null) {
        await restoreDevice();
        if (serverDisablePending) {
          await finishServerDisable();
        }
      }
    }
  }

  Future<dynamic> notificationRequest(
    String path,
    String method,
    Object? body,
  ) async {
    final owner = client.userId;
    if (owner == null) throw const CloudFailure('Sign in first.');
    if (path == '/api/v1/notifications' && method == 'GET') {
      final store = await NotificationStore.open();
      try {
        try {
          final preference = await client.call(
            '/api/v1/notifications/preferences',
          ) as Map<String, dynamic>;
          await synchronizeParentNotifications(
            client,
            store,
            display: preference['enabled'] == true,
            arabic: widget.arabic,
          );
        } catch (_) {
          /* offline cache remains available */
        }
        return (await store.list(owner))
            .map(
              (row) => <String, dynamic>{
                ...row,
                'read': row['read'] == 1,
                'synthetic': true,
              },
            )
            .toList();
      } finally {
        await store.release();
      }
    }
    final match = RegExp(r'^/api/v1/notifications/([^/]+)/read$')
        .firstMatch(path);
    if (method == 'POST' && match != null) {
      final store = await NotificationStore.open();
      try {
        final id = match.group(1)!;
        await store.markRead(owner, id);
        try {
          await client.call(path, method: method);
          await store.acknowledgeRead(owner, id);
        } catch (_) {
          /* retry on next sync */
        }
        return {'read': true};
      } finally {
        await store.release();
      }
    }
    return client.call(path, method: method, body: body);
  }

  Future<void> enableLocalNotices(void Function() refresh) async {
    if (!await requestNativeNotificationPermission()) {
      throw StateError('Notification permission denied');
    }
    await scheduleParentNotifications(client.userId!, arabic: widget.arabic);
  }

  Future<void> signIn(bool register) async {
    await client.login(
      url.text,
      email.text,
      password.text,
      register: register,
      previewProtection: previewProtection.text,
    );
    password.clear();
    previewProtection.clear();
    await restoreDevice();
    await restoreInvitation();
    await refreshView();
    _refreshParentNotices();
  }

  Future<void> newInvitation() async {
    final data = await client.call(
      '/api/v1/pairing/invitations',
      method: 'POST',
    ) as Map<String, dynamic>;
    invitationId = data['invitation_id'] as String;
    invitationToken = data['token'] as String;
    expires = data['expires_at'] as int;
    invitationStatus = 'open';
    childEmail = null;
    await client.writeInvitation(
      jsonEncode({
        'id': invitationId,
        'token': invitationToken,
        'expires': expires,
      }),
    );
  }

  Future<void> review() async {
    preview = await client.call(
      '/api/v1/pairing/preview',
      method: 'POST',
      body: {'token': code.text.trim()},
    ) as Map<String, dynamic>;
  }

  Future<void> accept() async {
    await client.call(
      '/api/v1/pairing/redeem',
      method: 'POST',
      body: {'token': code.text.trim()},
    );
    preview = null;
    code.clear();
    message = tr(
      'تم القبول. انتظر موافقة ولي الأمر.',
      'Accepted. Await parent approval.',
    );
  }

  Future<void> approve() async {
    await client.call('/api/v1/pairing/$invitationId/approve', method: 'POST');
    await refreshView();
  }

  Future<void> registerDevice() async {
    final id = relationships.first['relationship_id'] as String;
    final result = await client.call(
      '/api/v1/devices/register',
      method: 'POST',
      body: {'relationship_id': id},
    ) as Map<String, dynamic>;
    deviceId = result['device_id'] as String;
    deviceCredential = result['credential'] as String;
    deviceRelationshipId = id;
    await client.writeDevice(
      jsonEncode({
        'id': deviceId,
        'credential': deviceCredential,
        'consent': false,
        'relationship_id': deviceRelationshipId,
      }),
    );
  }

  Future<void> enableFixture() async {
    if (serverDisablePending) {
      await finishServerDisable();
    }
    deviceRelationshipId ??= relationships.length == 1
        ? relationships.first['relationship_id'] as String
        : null;
    if (deviceRelationshipId == null) {
      throw const CloudFailure('A single linked test parent is required.');
    }
    await client.call(
      '/api/v1/monitoring/preferences',
      method: 'PUT',
      body: {'device_id': deviceId, 'daily_usage': true},
    );
    fixtureEnabled = true;
    await client.writeDevice(
      jsonEncode({
        'id': deviceId,
        'credential': deviceCredential,
        'last_sync': lastSync,
        'consent': true,
        'relationship_id': deviceRelationshipId,
      }),
    );
    await scheduleSyntheticSync();
    message = tr(
      'فئة البيانات الخيالية مفعلة.',
      'Fictional fixture category enabled.',
    );
  }

  Future<void> disableFixture() async {
    await cancelSyntheticSync();
    await queue?.discardPending(client.userId!, deviceId!);
    fixtureEnabled = false;
    serverDisablePending = true;
    await client.writeDevice(
      jsonEncode({
        'id': deviceId,
        'credential': deviceCredential,
        'last_sync': lastSync,
        'consent': false,
        'pending_disable': true,
        'relationship_id': deviceRelationshipId,
      }),
    );
    await finishServerDisable();
  }

  Future<void> finishServerDisable() async {
    await client.call(
      '/api/v1/monitoring/preferences',
      method: 'PUT',
      body: {'device_id': deviceId, 'daily_usage': false},
    );
    serverDisablePending = false;
    await client.writeDevice(
      jsonEncode({
        'id': deviceId,
        'credential': deviceCredential,
        'last_sync': lastSync,
        'consent': false,
        'pending_disable': false,
        'relationship_id': deviceRelationshipId,
      }),
    );
  }

  Future<void> removeTestDevice() async {
    final id = deviceId!;
    final owner = client.userId!;
    // Stop local collection before the network request. If offline, retain a
    // pending disable so synchronization cannot silently resume.
    await cancelSyntheticSync();
    await queue?.discardPending(owner, id);
    fixtureEnabled = false;
    serverDisablePending = true;
    await client.writeDevice(
      jsonEncode({
        'id': id,
        'credential': deviceCredential,
        'last_sync': lastSync,
        'consent': false,
        'pending_disable': true,
        'relationship_id': deviceRelationshipId,
      }),
    );
    await client.call('/api/v1/devices/$id', method: 'DELETE');
    await queue?.clearDevice(owner, id);
    await client.clearDevice();
    deviceId = null;
    deviceCredential = null;
    deviceRelationshipId = null;
    lastSync = null;
    serverDisablePending = false;
    message = tr(
      'تمت إزالة الجهاز والبيانات التجريبية.',
      'Test device and fictional data removed.',
    );
    await refreshView();
  }

  Future<void> deleteCloudAccount(String password) async {
    await client.call(
      '/api/v1/auth/account',
      method: 'DELETE',
      body: {'password': password},
    );
    if (widget.role == 'child') {
      await cancelSyntheticSync();
      if (client.userId != null && deviceId != null) {
        await queue?.clearDevice(client.userId!, deviceId!);
      }
    } else {
      await cancelParentNotifications();
      if (client.userId != null) {
        final store = await NotificationStore.open();
        try {
          await store.deleteOwner(client.userId!);
        } finally {
          await store.release();
        }
      }
    }
    await client.clearDevice();
    await client.clearInvitation();
    await client.clear();
    relationships = [];
    usage = [];
    deviceId = null;
    deviceCredential = null;
    message = tr(
      'تم حذف الحساب التجريبي من الخادم.',
      'Test cloud account deleted.',
    );
  }

  Future<void> syncFixture(String batch) async {
    if (deviceId == null || deviceCredential == null) {
      throw const CloudFailure('Register a test device first.');
    }
    if (!fixtureEnabled) {
      throw const CloudFailure('Enable fictional totals first.');
    }
    final q = queue!;
    final owner = client.userId!;
    final device = deviceId!;
    await q.enqueue(owner, device, batch);
    await scheduleSyntheticSync(immediate: true);
    await processPending();
  }

  Future<void> queueFictionalHistory() async {
    if (!fixtureEnabled ||
        deviceId == null ||
        client.userId == null ||
        queue == null) {
      throw const CloudFailure(
        'Enable fictional totals and register a test device first.',
      );
    }
    await queue!.enqueueHistory(client.userId!, deviceId!);
    await scheduleSyntheticSync(immediate: true);
    message = tr(
      'تم وضع ٦٠ يوماً خيالياً في قائمة المزامنة.',
      'Queued 60 fictional days for synchronization.',
    );
  }

  Future<void> processPending({
    bool manual = false,
    bool renewed = false,
  }) async {
    if (deviceId == null ||
        deviceCredential == null ||
        client.userId == null ||
        queue == null) {
      return;
    }
    final q = queue!;
    final owner = client.userId!;
    final device = deviceId!;
    try {
      final completed = await syncPendingFixtures(q, owner, device, (
        payload,
      ) async {
        final response = await client.deviceCall(
          '/api/v1/usage/batches',
          deviceCredential!,
          body: payload,
        ) as Map<String, dynamic>;
        if (response['acknowledged'] != payload['batch_id'] ||
            response['synthetic'] != true) {
          throw const CloudFailure('Invalid acknowledgement.');
        }
        return response['acknowledged'] as String;
      }, ignoreBackoff: manual);
      if (completed > 0) {
        lastSync = DateTime.now().toLocal().toString().substring(0, 16);
        await client.writeDevice(
          jsonEncode({
            'id': deviceId,
            'credential': deviceCredential,
            'last_sync': lastSync,
            'consent': fixtureEnabled,
            'relationship_id': deviceRelationshipId,
          }),
        );
      }
    } on CloudFailure catch (e) {
      if (e.status == 401 &&
          !renewed &&
          fixtureEnabled &&
          !serverDisablePending) {
        final result = await client.call(
          '/api/v1/devices/$device/renew',
          method: 'POST',
        ) as Map<String, dynamic>;
        if (result['synthetic'] != true ||
            result['device_id'] != device ||
            result['credential'] is! String) {
          throw const CloudFailure('Invalid device renewal response.');
        }
        deviceCredential = result['credential'] as String;
        await client.writeDevice(
          jsonEncode({
            'id': deviceId,
            'credential': deviceCredential,
            'last_sync': lastSync,
            'consent': fixtureEnabled,
            'relationship_id': deviceRelationshipId,
          }),
        );
        await processPending(manual: true, renewed: true);
        await scheduleSyntheticSync();
        return;
      }
      if (e.status == 403) {
        await client.clearDevice();
        await cancelSyntheticSync();
        deviceId = null;
        deviceCredential = null;
        deviceRelationshipId = null;
        fixtureEnabled = false;
      }
      rethrow;
    }
    message = tr(
      'تمت معالجة القائمة؛ قد تبقى عناصر في انتظار إعادة المحاولة.',
      'Queue processed; items may remain pending for retry.',
    );
  }

  @override
  Widget build(BuildContext context) => hisnPublicBeta
      ? Scaffold(
          appBar: AppBar(
            title: Text(tr('الاتصال السحابي', 'Cloud connection')),
          ),
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                tr(
                  'الميزات السحابية غير متاحة في هذه النسخة التجريبية.',
                  'Cloud features are unavailable in this beta.',
                ),
                textAlign: TextAlign.center,
              ),
            ),
          ),
        )
      : Scaffold(
          appBar: AppBar(
            title: Text(tr('اتصال تجريبي', 'Connected development')),
          ),
          body: loading
              ? const Center(child: CircularProgressIndicator())
              : ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    Text(
                      tr(
                        'بيانات تجريبية فقط. لا تُرسل بيانات أندرويد أو المحادثات. هذا ليس تحققاً من الولاية.',
                        'FICTIONAL TEST DATA ONLY. Android activity and conversations are never uploaded. This is not guardian verification.',
                      ),
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 12),
                    if (message != null)
                      Padding(
                        padding: const EdgeInsets.all(8),
                        child: Text(message!),
                      ),
                    if (busy) const LinearProgressIndicator(),
                    if (client.access == null) ...[
                      TextField(
                        controller: url,
                        decoration: InputDecoration(
                          labelText: tr(
                            'عنوان الخادم التجريبي',
                            'Development backend URL',
                          ),
                        ),
                      ),
                      if (kDebugMode)
                        TextField(
                          controller: previewProtection,
                          obscureText: true,
                          autocorrect: false,
                          enableSuggestions: false,
                          decoration: InputDecoration(
                            labelText: tr(
                              'رمز حماية المعاينة (اختياري)',
                              'Preview protection token (optional)',
                            ),
                          ),
                        ),
                      TextField(
                        controller: email,
                        decoration: const InputDecoration(
                          labelText: 'example.com email',
                        ),
                      ),
                      TextField(
                        controller: password,
                        obscureText: true,
                        decoration: InputDecoration(
                          labelText: tr('كلمة المرور', 'Password'),
                        ),
                      ),
                      Wrap(
                        spacing: 8,
                        children: [
                          FilledButton(
                            onPressed: busy
                                ? null
                                : () => action(() => signIn(false)),
                            child: Text(
                              tr('دخول سحابي تجريبي', 'Development sign in'),
                            ),
                          ),
                          OutlinedButton(
                            onPressed: busy
                                ? null
                                : () => action(() => signIn(true)),
                            child: Text(
                              tr('إنشاء حساب تجريبي', 'Create test account'),
                            ),
                          ),
                        ],
                      ),
                      Text(
                        tr(
                          'الاتصال غير المشفر مسموح لمحاكي أندرويد في نسخة التطوير فقط.',
                          'Cleartext is allowed only for the Android emulator host in debug builds.',
                        ),
                      ),
                    ] else ...[
                      Text(
                        '${tr('الحساب التجريبي', 'Test account')}: ${client.userId}',
                      ),
                      Wrap(
                        spacing: 8,
                        children: [
                          OutlinedButton(
                            onPressed: busy ? null : () => action(refreshView),
                            child: Text(tr('تحديث الحالة', 'Refresh status')),
                          ),
                          TextButton(
                            onPressed: busy
                                ? null
                                : () => action(() async {
                                    if (widget.role == 'child') {
                                      await cancelSyntheticSync();
                                    } else {
                                      try {
                                        await cancelParentNotifications();
                                      } catch (_) {
                                        /* session is still cleared below */
                                      }
                                    }
                                    await client.logout();
                                    relationships = [];
                                    usage = [];
                                  }),
                            child: Text(tr('خروج سحابي', 'Cloud sign out')),
                          ),
                          DeleteCloudAccountButton(
                            arabic: widget.arabic,
                            enabled: !busy,
                            onDelete: (password) =>
                                action(() => deleteCloudAccount(password)),
                          ),
                        ],
                      ),
                      if (widget.role == 'parent') ...[
                        ConnectedFamilyProfiles(
                          arabic: widget.arabic,
                          request: (path, method, body) =>
                              client.call(path, method: method, body: body),
                        ),
                        SyntheticBenchmark(
                          arabic: widget.arabic,
                          load: () async => await client.call(
                            '/api/v1/dev/synthetic-analysis-evaluation',
                          ) as Map<String, dynamic>,
                        ),
                        SyntheticNotifications(
                          arabic: widget.arabic,
                          enablePush: enableLocalNotices,
                          disablePush: cancelParentNotifications,
                          request: notificationRequest,
                          openReport: showReport,
                        ),
                        FilledButton(
                          onPressed: busy ? null : () => action(newInvitation),
                          child: Text(tr('إنشاء دعوة', 'Create invitation')),
                        ),
                        if (invitationToken != null)
                          SelectableText(
                            '${tr('رمز الدعوة', 'Invitation code')}: $invitationToken',
                          ),
                        if (expires != null)
                          Text(
                            '${tr('تنتهي', 'Expires')}: ${DateTime.fromMillisecondsSinceEpoch(expires! * 1000).toLocal()}',
                          ),
                        if (invitationStatus != null)
                          Text(
                            '${tr('الحالة', 'Status')}: $invitationStatus ${childEmail ?? ''}',
                          ),
                        if (invitationStatus == 'pending')
                          FilledButton(
                            onPressed: busy ? null : () => action(approve),
                            child: Text(
                              tr(
                                'الموافقة على الطفل التجريبي',
                                'Approve test child',
                              ),
                            ),
                          ),
                        for (final r in relationships)
                          ListTile(
                            title: Text(
                              '${tr('طفل تجريبي', 'Test child')}: ${r['child_email'] ?? r['child_id']}',
                            ),
                            subtitle: Text(
                              '${tr('أجهزة مصرح بها', 'Authorized devices')}: ${r['device_count'] ?? 0}\n${tr('آخر مزامنة', 'Last sync')}: ${r['last_sync'] ?? tr('غير متاح', 'Unavailable')}\nDEMO DATA',
                            ),
                            trailing: TextButton(
                              onPressed: busy
                                  ? null
                                  : () => action(() async {
                                      await client.call(
                                        '/api/v1/family/relationships/${r['relationship_id']}',
                                        method: 'DELETE',
                                      );
                                      await refreshView();
                                    }),
                              child: Text(tr('إلغاء الربط', 'Revoke')),
                            ),
                          ),
                        for (final r in relationships)
                          GuardianPanel(
                            key: ValueKey('guardian-${r['relationship_id']}'),
                            arabic: widget.arabic,
                            isParent: true,
                            consentRequest: (method) async => await client.call(
                              '/api/v1/real-monitoring/${r['relationship_id']}/consent',
                              method: method,
                            ) as Map<String, dynamic>,
                            request: (method) async => await client.call(
                              '/api/v1/guardian/${r['relationship_id']}${method == 'POST' ? '/requests' : ''}',
                              method: method,
                            ) as Map<String, dynamic>,
                          ),
                        for (final r in relationships)
                          SyntheticAnalysisCard(
                            key: ValueKey('analysis-${r['relationship_id']}'),
                            arabic: widget.arabic,
                            childLabel: r['child_email'] as String?,
                            load: () async => await client.call(
                              '/api/v1/family/children/${r['relationship_id']}/analysis',
                            ) as Map<String, dynamic>,
                          ),
                        for (final r in relationships)
                          TextButton(
                            onPressed: busy
                                ? null
                                : () => action(() async {
                                    final result = await client.call(
                                      '/api/v1/notifications/analysis/${r['relationship_id']}',
                                      method: 'POST',
                                    ) as Map<String, dynamic>;
                                    message = result['created'] == true
                                        ? tr(
                                            'تم إنشاء تنبيه تجريبي. حدّث قائمة التنبيهات.',
                                            'Fictional notification created. Refresh the notification list.',
                                          )
                                        : tr(
                                            'لا يوجد تغير تجريبي يستدعي تنبيهاً.',
                                            'No fictional indicator needs a notification.',
                                          );
                                  }),
                            child: Text(
                              tr(
                                'إنشاء تنبيه تجريبي للتحليل',
                                'Create fictional analysis notification',
                              ),
                            ),
                          ),
                        Text(
                          tr(
                            'الاستخدام المتزامن التجريبي',
                            'Synchronized fictional usage',
                          ),
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        ConnectedSummary(
                          records: usage,
                          arabic: widget.arabic,
                          now: DateTime.now(),
                        ),
                        if (usage.isEmpty)
                          Text(
                            tr(
                              'لا توجد بيانات متزامنة.',
                              'No synchronized data.',
                            ),
                          ),
                        for (final row in usage)
                          ListTile(
                            title: Text(
                              '${row['day']} · ${row['minutes']} min',
                            ),
                            subtitle: const Text('DEMO DATA'),
                          ),
                      ] else ...[
                        TextField(
                          controller: code,
                          decoration: InputDecoration(
                            labelText: tr('رمز الدعوة', 'Invitation code'),
                          ),
                        ),
                        OutlinedButton(
                          onPressed: busy ? null : () => action(review),
                          child: Text(tr('مراجعة الدعوة', 'Review invitation')),
                        ),
                        if (preview != null) ...[
                          Text(
                            '${tr('ولي الأمر التجريبي', 'Test parent')}: ${preview!['parent_email']}\n${tr('فقط أرقام خيالية ثابتة؛ لا بيانات جهاز.', 'Only fixed fictional totals; no device data.')}',
                          ),
                          FilledButton(
                            onPressed: busy ? null : () => action(accept),
                            child: Text(tr('قبول', 'Accept')),
                          ),
                          TextButton(
                            onPressed: () => setState(() => preview = null),
                            child: Text(tr('رفض', 'Decline')),
                          ),
                        ],
                        for (final r in relationships)
                          ListTile(
                            title: Text(
                              '${tr('ولي الأمر التجريبي', 'Test parent')}: ${r['parent_email']}',
                            ),
                            trailing: TextButton(
                              onPressed: busy
                                  ? null
                                  : () => action(() async {
                                      await client.call(
                                        '/api/v1/family/relationships/${r['relationship_id']}',
                                        method: 'DELETE',
                                      );
                                      await refreshView();
                                    }),
                              child: Text(tr('إيقاف المشاركة', 'Stop sharing')),
                            ),
                          ),
                        for (final r in relationships)
                          GuardianPanel(
                            key: ValueKey('guardian-${r['relationship_id']}'),
                            arabic: widget.arabic,
                            isParent: false,
                            consentRequest: (method) async => await client.call(
                              '/api/v1/real-monitoring/${r['relationship_id']}/consent',
                              method: method,
                            ) as Map<String, dynamic>,
                            request: (method) async => await client.call(
                              '/api/v1/guardian/${r['relationship_id']}',
                              method: method,
                            ) as Map<String, dynamic>,
                          ),
                        if (relationships.isNotEmpty && deviceId == null)
                          FilledButton(
                            onPressed: busy
                                ? null
                                : () => action(registerDevice),
                            child: Text(
                              tr('تسجيل جهاز تجريبي', 'Register test device'),
                            ),
                          ),
                        if (deviceId != null) ...[
                          RemoveTestDeviceButton(
                            arabic: widget.arabic,
                            enabled: !busy,
                            onRemove: () => action(removeTestDevice),
                          ),
                          if (serverDisablePending)
                            Text(
                              tr(
                                'تم إيقاف المشاركة محلياً؛ حدّث الحالة لإبلاغ الخادم عند الاتصال.',
                                'Sharing is stopped locally; refresh when online to notify the server.',
                              ),
                            ),
                          OutlinedButton(
                            onPressed: busy || !fixtureEnabled
                                ? null
                                : () => action(
                                    () => processPending(manual: true),
                                  ),
                            child: Text(
                              tr('مزامنة المعلّق الآن', 'Sync pending now'),
                            ),
                          ),
                          FutureBuilder<List<Map<String, Object?>>>(
                            future: queue!.counts(client.userId!, deviceId!),
                            builder: (context, snapshot) {
                              if (!snapshot.hasData) {
                                return const SizedBox.shrink();
                              }
                              final counts = {
                                for (final row in snapshot.data!)
                                  row['status'] as String: row['count'] as int,
                              };
                              return Text(
                                tr(
                                  'المعلقة: ${counts['pending'] ?? 0}، الفاشلة: ${counts['failed'] ?? 0}، المؤكدة: ${counts['acknowledged'] ?? 0}. قد يؤخر أندرويد المزامنة.',
                                  'Pending: ${counts['pending'] ?? 0}, failed: ${counts['failed'] ?? 0}, acknowledged: ${counts['acknowledged'] ?? 0}. Android may delay background sync.',
                                ),
                              );
                            },
                          ),
                          OutlinedButton(
                            onPressed: busy
                                ? null
                                : () => action(
                                    fixtureEnabled
                                        ? disableFixture
                                        : enableFixture,
                                  ),
                            child: Text(
                              fixtureEnabled
                                  ? tr(
                                      'إيقاف الأرقام الخيالية',
                                      'Disable fictional totals',
                                    )
                                  : tr(
                                      'تفعيل الأرقام الخيالية',
                                      'Enable fictional totals',
                                    ),
                            ),
                          ),
                          FilledButton(
                            onPressed: busy
                                ? null
                                : () => action(
                                    () => syncFixture('synthetic-batch-1'),
                                  ),
                            child: Text(
                              tr('مزامنة العينة 42', 'Sync fixture 42'),
                            ),
                          ),
                          OutlinedButton(
                            onPressed: busy || !fixtureEnabled
                                ? null
                                : () => action(queueFictionalHistory),
                            child: Text(
                              tr(
                                'إضافة ٦٠ يوماً خيالياً للمزامنة',
                                'Queue 60 fictional days',
                              ),
                            ),
                          ),
                          OutlinedButton(
                            onPressed: busy
                                ? null
                                : () => action(
                                    () => syncFixture('synthetic-batch-2'),
                                  ),
                            child: Text(
                              tr('مزامنة العينة 84', 'Sync fixture 84'),
                            ),
                          ),
                        ],
                        Text(
                          lastSync == null
                              ? tr(
                                  'لم تتم مزامنة في هذه الجلسة.',
                                  'No successful sync in this session.',
                                )
                              : '${tr('آخر مزامنة', 'Last sync')}: $lastSync',
                        ),
                      ],
                    ],
                  ],
                ),
        );
}
