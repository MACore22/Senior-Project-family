// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:firasah_parent/data/sqlite_usage_repository.dart';
import 'package:firasah_parent/design/hisn_theme.dart';

import '../services/child_monitoring.dart';
import 'android_usage_summary.dart';

class ChildHomeView extends StatelessWidget {
  const ChildHomeView({
    super.key,
    required this.name,
    required this.owner,
    required this.arabic,
    required this.usage,
    required this.monitoring,
    required this.onActivity,
    required this.onAssistant,
    required this.onWellbeing,
  });
  final String name, owner;
  final bool arabic;
  final SqliteUsageRepository usage;
  final ChildMonitoring monitoring;
  final VoidCallback onActivity, onAssistant, onWellbeing;
  String tr(String ar, String en) => arabic ? ar : en;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final usageCard = AndroidUsageSummary(
      repository: usage,
      owner: owner,
      arabic: arabic,
      monitoring: monitoring,
      compact: true,
      onOpen: onActivity,
    );
    final shortcuts = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: InkWell(
            onTap: onActivity,
            borderRadius: BorderRadius.circular(20),
            child: HisnStatCard(
              label: tr('نشاطي', 'My activity'),
              value: tr('شوف وقتك', 'Explore'),
              caption: tr('عرض النشاط', 'View activity'),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: InkWell(
            onTap: onAssistant,
            borderRadius: BorderRadius.circular(20),
            child: HisnStatCard(
              label: tr('مساعدي', 'Assistant'),
              value: tr('دردش معي', 'Chat'),
              caption: tr('مساعد دون اتصال', 'Offline assistant'),
              accent: true,
            ),
          ),
        ),
      ],
    );
    final guidance = Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: scheme.primaryContainer,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            tr('فكرة لطيفة اليوم', 'A little idea for today'),
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: scheme.onPrimaryContainer,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            tr(
              'جرّب تأخذ استراحة قصيرة وتتحرك شوي.',
              'Try a short break and move around.',
            ),
            style: TextStyle(color: scheme.onPrimaryContainer),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton.tonal(
              onPressed: onWellbeing,
              child: Text(tr('أفكار أخرى', 'More ideas')),
            ),
          ),
        ],
      ),
    );
    return ListView(
      padding: const EdgeInsets.fromLTRB(22, 16, 22, 24),
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: dark ? scheme.primaryContainer : HisnColors.mint,
            borderRadius: BorderRadius.circular(28),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                tr('مرحباً $name', 'Hello $name'),
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  color: scheme.onPrimaryContainer,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                tr(
                  'خلنا نشوف يومك بكل بساطة',
                  'Let’s explore your day together',
                ),
                style: TextStyle(color: scheme.onPrimaryContainer),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: scheme.surface,
                  borderRadius: BorderRadius.circular(100),
                ),
                child: Text(
                  tr('خطوة صغيرة تصنع فرقاً', 'Small steps make a difference'),
                  style: TextStyle(
                    color: scheme.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (context, constraints) => constraints.maxWidth >= 680
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          usageCard,
                          const SizedBox(height: 12),
                          guidance,
                        ],
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(child: shortcuts),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    usageCard,
                    const SizedBox(height: 12),
                    shortcuts,
                    const SizedBox(height: 15),
                    guidance,
                  ],
                ),
        ),
      ],
    );
  }
}
