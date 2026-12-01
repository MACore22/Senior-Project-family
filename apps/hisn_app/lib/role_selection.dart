// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';

class RoleSelection extends StatelessWidget {
  const RoleSelection({
    super.key,
    required this.arabic,
    required this.onLanguage,
    required this.onSelect,
    this.error,
  });
  final bool arabic;
  final VoidCallback onLanguage;
  final ValueChanged<String> onSelect;
  final String? error;
  String tr(String a, String e) => arabic ? a : e;
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: TextButton(
                      onPressed: onLanguage,
                      child: Text(arabic ? 'English' : 'العربية'),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Center(
                    child: Container(
                      width: 94,
                      height: 94,
                      decoration: BoxDecoration(
                        color: scheme.primaryContainer,
                        borderRadius: BorderRadius.circular(32),
                      ),
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          Icon(
                            Icons.shield_rounded,
                            size: 68,
                            color: scheme.primary,
                          ),
                          Icon(
                            Icons.favorite_rounded,
                            size: 25,
                            color: scheme.primaryContainer,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    tr('حِصن', 'Hisn'),
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.displaySmall?.copyWith(
                      color: scheme.primary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    tr(
                      'خلف كل طفل آمن، حماية واعية',
                      'Thoughtful protection for every child',
                    ),
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                  const SizedBox(height: 32),
                  Text(
                    tr(
                      'كيف تبي تستخدم حِصن؟',
                      'How would you like to use Hisn?',
                    ),
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      color: scheme.primary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 14),
                  _RoleCard(
                    title: tr('أنا ولي أمر', 'I am a Parent'),
                    subtitle: tr(
                      'أتابع نشاط أطفالي وأفهم عاداتهم الرقمية',
                      'Understand my family’s digital habits',
                    ),
                    icon: Icons.family_restroom_rounded,
                    color: scheme.primaryContainer,
                    onTap: () => onSelect('parent'),
                  ),
                  const SizedBox(height: 12),
                  _RoleCard(
                    title: tr('أنا طفل', 'I am a Child'),
                    subtitle: tr(
                      'أتعرف على نشاطي وأستخدم مساعد حِصن',
                      'Explore my activity and use the Hisn assistant',
                    ),
                    icon: Icons.auto_stories_rounded,
                    color: Theme.of(context).brightness == Brightness.dark
                        ? scheme.surfaceContainerHighest
                        : const Color(0xfffff6da),
                    onTap: () => onSelect('child'),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    tr(
                      'الحسابات مستقلة، ولا تتم مشاركة البيانات تلقائياً.',
                      'Accounts are independent. Nothing is shared automatically.',
                    ),
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  if (error != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Text(
                        error!,
                        style: TextStyle(color: scheme.error),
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
}

class _RoleCard extends StatelessWidget {
  const _RoleCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.onTap,
  });
  final String title, subtitle;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: color,
      borderRadius: BorderRadius.circular(24),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(24),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              Container(
                width: 58,
                height: 58,
                decoration: BoxDecoration(
                  color: scheme.surface.withValues(alpha: .75),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Icon(icon, size: 32, color: scheme.primary),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: scheme.primary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                Icons.arrow_forward_ios_rounded,
                size: 16,
                color: scheme.primary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
