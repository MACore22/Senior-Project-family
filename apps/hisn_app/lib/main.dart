// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:firasah_parent/cloud/cloud_client.dart';
import 'package:firasah_parent/cloud/synthetic_background.dart';
import 'package:firasah_parent/cloud/parent_notifications.dart';
import 'package:firasah_parent/data/local_api.dart';
import 'package:firasah_parent/design/hisn_theme.dart';
import 'package:firasah_parent/main.dart' as parent;
import 'package:firasah_child/main.dart' as child;

import 'role_selection.dart';

void main() => runApp(const HisnApp());

abstract interface class RoleStore {
  Future<String?> read();
  Future<void> write(String role);
  Future<void> clear();
}

class SecureRoleStore implements RoleStore {
  const SecureRoleStore([this.storage = const FlutterSecureStorage()]);
  final FlutterSecureStorage storage;
  static const _key = 'hisn_unified_selected_role';
  @override
  Future<String?> read() => storage.read(key: _key);
  @override
  Future<void> write(String role) => storage.write(key: _key, value: role);
  @override
  Future<void> clear() => storage.delete(key: _key);
}

/// Role choice is navigation state only; repositories authenticate each role.
class HisnApp extends StatefulWidget {
  const HisnApp({
    super.key,
    this.roleStore = const SecureRoleStore(),
    this.parentApi,
    this.childDirectory,
    this.childIterations = 210000,
    this.cleanup,
  });
  final RoleStore roleStore;
  final LocalApi? parentApi;
  final String? childDirectory;
  final int childIterations;
  final Future<void> Function(String role)? cleanup;
  @override
  State<HisnApp> createState() => _HisnAppState();
}

class _HisnAppState extends State<HisnApp> {
  String? role, error;
  bool loading = true, arabic = true;
  @override
  void initState() {
    super.initState();
    restore();
  }

  Future<void> restore() async {
    try {
      final value = await widget.roleStore.read();
      if (mounted) {
        setState(() {
          role = value == 'parent' || value == 'child' ? value : null;
          loading = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          loading = false;
          error = 'تعذر استعادة الاختيار السابق. اختر نوع الحساب للمتابعة.';
        });
      }
    }
  }

  Future<void> select(String value) async {
    if (value != 'parent' && value != 'child') return;
    try {
      if (value == 'child') {
        // A child-device setup must not inherit an earlier parent session.
        final api = widget.parentApi ?? await LocalApi.open();
        try {
          await api.accounts.signOut();
        } finally {
          if (widget.parentApi == null) {
            await api.accounts.db.close();
            await api.profiles.close();
            await api.usage.database.close();
          }
        }
        if (widget.cleanup == null) {
          await cancelParentNotifications();
          await CloudClient('parent').clear();
        }
      }
      await widget.roleStore.write(value);
      if (mounted) {
        setState(() {
          role = value;
          error = null;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => error = arabic
              ? 'تعذر حفظ الاختيار. حاول مجدداً.'
              : 'Could not save your choice. Please try again.',
        );
      }
    }
  }

  Future<void> exitRole() async {
    final previous = role;
    if (previous == null) return;
    try {
      if (widget.cleanup != null) {
        await widget.cleanup!(previous);
      } else {
        final client = CloudClient(previous);
        try {
          await client.restore();
          if (client.userId != null) await client.clearDevice();
        } finally {
          await client.clear();
        }
        if (previous == 'child') {
          // Credentials are cleared first; a worker cannot upload without them.
          try {
            await cancelSyntheticSync();
          } catch (_) {
            /* No scheduled task. */
          }
        }
      }
      await widget.roleStore.clear();
      if (mounted) {
        setState(() {
          role = null;
          error = null;
        });
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(
          SnackBar(
            content: Text(
              arabic
                  ? 'تعذر إنهاء الجلسة بأمان. حاول مجدداً.'
                  : 'Could not safely end the session. Please retry.',
            ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'Hisn',
    theme: HisnTheme.light,
    darkTheme: HisnTheme.dark,
    builder: (context, content) => Directionality(
      textDirection: arabic ? TextDirection.rtl : TextDirection.ltr,
      child: content!,
    ),
    home: loading
        ? const Scaffold(body: Center(child: CircularProgressIndicator()))
        : role == 'parent'
        ? parent.Firasah(
            localApi: widget.parentApi,
            onExit: exitRole,
            initialArabic: arabic,
          )
        : role == 'child'
        ? child.ChildApp(
            directory: widget.childDirectory,
            iterations: widget.childIterations,
            onExit: exitRole,
            initialArabic: arabic,
          )
        : RoleSelection(
            arabic: arabic,
            onLanguage: () => setState(() => arabic = !arabic),
            onSelect: select,
            error: error,
          ),
  );
}
