// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';

/// Shared visual tokens. Domain data and its source remain owned by each app.
abstract final class HisnColors {
  static const mint = Color(0xffb8e6c1);
  static const sage = Color(0xff78c99a);
  static const fresh = Color(0xff45ae83);
  static const teal = Color(0xff176b59);
  static const background = Color(0xfff7fcf8);
}

abstract final class HisnTheme {
  static ThemeData get light => _make(Brightness.light);
  static ThemeData get dark => _make(Brightness.dark);

  static ThemeData _make(Brightness brightness) {
    final dark = brightness == Brightness.dark;
    final scheme = ColorScheme.fromSeed(
      seedColor: HisnColors.teal,
      brightness: brightness,
      primary: dark ? HisnColors.sage : HisnColors.teal,
      secondary: dark ? HisnColors.mint : HisnColors.fresh,
      surface: dark ? const Color(0xff172923) : Colors.white,
      primaryContainer: dark
          ? const Color(0xff254b3b)
          : const Color(0xffe7f6ec),
      onPrimaryContainer: dark
          ? const Color(0xffdef7e5)
          : const Color(0xff124c3c),
    );
    final border = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(22),
    );
    return ThemeData(
      useMaterial3: true,
      fontFamily: 'Cairo',
      colorScheme: scheme,
      scaffoldBackgroundColor: dark
          ? const Color(0xff102019)
          : HisnColors.background,
      appBarTheme: AppBarTheme(
        backgroundColor: dark ? const Color(0xff102019) : HisnColors.background,
        foregroundColor: scheme.primary,
        centerTitle: false,
        elevation: 0,
        titleTextStyle: TextStyle(
          fontFamily: 'Cairo',
          color: scheme.primary,
          fontSize: 23,
          fontWeight: FontWeight.w700,
        ),
      ),
      cardTheme: CardThemeData(
        color: scheme.surface,
        elevation: 0,
        margin: const EdgeInsets.symmetric(vertical: 6),
        shape: border,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: scheme.surface,
        indicatorColor: scheme.primaryContainer,
        height: 70,
        labelTextStyle: WidgetStatePropertyAll(
          TextStyle(
            fontFamily: 'Cairo',
            color: scheme.onSurface,
            fontSize: 11,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(48, 48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(48, 48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 16,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: scheme.outlineVariant),
        ),
      ),
      chipTheme: ChipThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    );
  }
}

/// A consistent introductory panel that contains real application content.
class HisnWelcomeCard extends StatelessWidget {
  const HisnWelcomeCard({
    super.key,
    required this.title,
    required this.subtitle,
    this.icon = Icons.spa_outlined,
  });
  final String title;
  final String subtitle;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      color: scheme.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: scheme.onPrimaryContainer,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    subtitle,
                    style: TextStyle(color: scheme.onPrimaryContainer),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Icon(icon, size: 38, color: scheme.primary),
          ],
        ),
      ),
    );
  }
}

/// Keeps content comfortable to read on tablets without restricting text scale.
class HisnResponsiveShell extends StatelessWidget {
  const HisnResponsiveShell({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => child;
}

/// Constrain page content while allowing the scaffold and navigation full bleed.
class HisnContentShell extends StatelessWidget {
  const HisnContentShell({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 1120),
      child: child,
    ),
  );
}

String hisnDuration(int minutes, bool arabic) {
  final hours = minutes ~/ 60;
  final rest = minutes % 60;
  if (hours == 0) return arabic ? '$rest دقيقة' : '$rest min';
  if (rest == 0) return arabic ? '$hours ساعة' : '$hours hr';
  return arabic ? '$hours ساعة و $rest دقيقة' : '$hours hr $rest min';
}

class HisnStatCard extends StatelessWidget {
  const HisnStatCard({
    super.key,
    required this.label,
    required this.value,
    required this.caption,
    this.accent = false,
  });
  final String label, value, caption;
  final bool accent;
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: accent
            ? (dark ? const Color(0xff49452f) : const Color(0xfffff6da))
            : scheme.surface,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: Theme.of(context).textTheme.bodyMedium),
          const SizedBox(height: 8),
          Text(
            value,
            style: Theme.of(context).textTheme.headlineSmall
                ?.copyWith(color: scheme.primary, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Text(caption, style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
    );
  }
}

class HisnPhoneNavigation extends StatelessWidget {
  const HisnPhoneNavigation({
    super.key,
    required this.items,
    required this.selected,
    required this.onSelect,
  });
  final List<(int, String)> items;
  final int selected;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) => SafeArea(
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
              for (final item in items)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: 6,
                      horizontal: 2,
                    ),
                    child: Material(
                      color: selected == item.$1
                          ? Theme.of(context).colorScheme.primaryContainer
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(100),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(100),
                        onTap: () => onSelect(item.$1),
                        child: Center(
                          child: Text(
                            item.$2,
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.labelMedium
                                ?.copyWith(
                                  color: Theme.of(context).colorScheme.primary,
                                  fontWeight: FontWeight.w600,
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
  );
}
