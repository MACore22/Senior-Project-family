// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';

import '../design/hisn_theme.dart';
import '../domain/dashboard_summary.dart';

/// Presentation of local fictional profiles. No device connection is implied.
class ParentHomeOverview extends StatelessWidget {
  const ParentHomeOverview({
    super.key,
    required this.arabic,
    required this.children,
    required this.summary,
    required this.alertCount,
    required this.onChild,
    required this.onAdd,
    required this.onAlerts,
    required this.onGuidance,
  });
  final bool arabic;
  final List<dynamic> children;
  final DashboardSummary? summary;
  final int alertCount;
  final void Function(Map<String, dynamic>) onChild;
  final VoidCallback onAdd, onAlerts, onGuidance;
  String tr(String ar, String en) => arabic ? ar : en;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final minutes = summary?.todayMinutes ?? 0;
    final today = summary != null && summary!.dailyComplete.last
        ? (minutes >= 60
              ? tr(
                  '${minutes ~/ 60} س ${minutes % 60} د',
                  '${minutes ~/ 60}h ${minutes % 60}m',
                )
              : tr('$minutes د', '${minutes}m'))
        : tr('غير متاح', 'Unavailable');
    final childPanel = Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              tr('أطفالي', 'My children'),
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                color: scheme.primary,
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              tr(
                'ملفات تجريبية غير مرتبطة بالأجهزة',
                'Demo profiles · not linked to devices',
              ),
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 8),
            if (children.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Text(tr('لا توجد ملفات بعد', 'No profiles yet')),
              ),
            for (final child in children)
              InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () => onChild(Map<String, dynamic>.from(child as Map)),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    children: [
                      CircleAvatar(
                        backgroundColor: scheme.primaryContainer,
                        child: Icon(
                          Icons.person_rounded,
                          color: scheme.primary,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${child['name']}',
                              style: Theme.of(context).textTheme.titleMedium
                                  ?.copyWith(fontWeight: FontWeight.bold),
                            ),
                            Text(
                              tr(
                                '${child['age']} سنة',
                                '${child['age']} years',
                              ),
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                            Text(
                              tr(
                                'أولوية المتابعة: ${child['importance'] ?? 50}%',
                                'Review priority: ${child['importance'] ?? 50}%',
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(Icons.chevron_right_rounded),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: FilledButton.tonalIcon(
                onPressed: onAdd,
                icon: const Icon(Icons.add_rounded),
                label: Text(tr('إضافة طفل', 'Add child')),
              ),
            ),
          ],
        ),
      ),
    );
    final guidance = Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: onGuidance,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.favorite_rounded, color: scheme.primary, size: 28),
              const SizedBox(height: 8),
              Text(
                tr('فكرة اليوم للعائلة', 'A family idea for today'),
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: scheme.primary,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                tr(
                  'خصصوا وقتاً قصيراً للحديث عن اهتماماتكم الرقمية.',
                  'Make a little time to talk about what you enjoy online.',
                ),
              ),
              Text(
                tr('عرض النصائح', 'View tips'),
                style: TextStyle(
                  color: scheme.primary,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: scheme.primaryContainer,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                tr(
                  'أهلاً بك في مساحتك العائلية',
                  'Welcome to your family space',
                ),
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  color: scheme.onPrimaryContainer,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                tr(
                  'نظرة مريحة على يوم عائلتك الرقمي',
                  'A thoughtful look at your family’s digital day',
                ),
                style: Theme.of(context).textTheme.bodyMedium
                    ?.copyWith(color: scheme.onPrimaryContainer),
              ),
              const SizedBox(height: 8),
              Text(
                tr('وضع تجريبي', 'Demo mode'),
                style: Theme.of(context).textTheme.labelMedium
                    ?.copyWith(color: scheme.primary),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: HisnStatCard(
                label: tr('وقت الاستخدام اليوم', 'Today’s usage'),
                value: today,
                caption: tr('ملخص اليوم', 'Today’s summary'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: HisnStatCard(
                label: tr('ملفات الأطفال', 'Child profiles'),
                value: '${children.length}',
                caption: tr('ملفات العائلة', 'Family profiles'),
                accent: true,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (context, constraints) => constraints.maxWidth >= 600
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 3, child: childPanel),
                    const SizedBox(width: 16),
                    Expanded(flex: 2, child: guidance),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [childPanel, const SizedBox(height: 8), guidance],
                ),
        ),
        const SizedBox(height: 12),
      ],
    );
  }
}
