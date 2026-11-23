// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';

void main() => runApp(const ChildApp());

class ChildApp extends StatefulWidget {
  const ChildApp({super.key});
  @override
  State<ChildApp> createState() => _ChildAppState();
}

class _ChildAppState extends State<ChildApp> {
  bool arabic = true, dark = false;
  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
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
    themeMode: dark ? ThemeMode.dark : ThemeMode.light,
    home: Directionality(
      textDirection: arabic ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('فِراسة'),
          actions: [
            IconButton(
              onPressed: () => setState(() => arabic = !arabic),
              icon: const Icon(Icons.translate),
            ),
            IconButton(
              onPressed: () => setState(() => dark = !dark),
              icon: const Icon(Icons.brightness_6_outlined),
            ),
          ],
        ),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: ListView(
              padding: const EdgeInsets.all(28),
              children: [
                const Icon(
                  Icons.shield_outlined,
                  size: 90,
                  color: Color(0xff17604b),
                ),
                const SizedBox(height: 24),
                Text(
                  arabic ? 'مرحباً بك في فِراسة' : 'Welcome to Firasah',
                  style: Theme.of(context).textTheme.headlineMedium,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 20),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Text(
                      arabic ? 'المراقبة غير نشطة' : 'Monitoring is not active',
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  arabic
                      ? 'من حقك معرفة المعلومات التي تتم مشاركتها. هذا الإصدار لا يجمع أي نشاط ولا يتصل بجهاز ولي الأمر.'
                      : 'You have a right to know what is shared. This version does not collect activity or connect to a parent device.',
                ),
                const SizedBox(height: 16),
                Text(
                  arabic
                      ? 'الربط والأذونات ومزامنة النشاط غير متاحة بعد. تحدث مع ولي أمرك إذا كانت لديك أسئلة.'
                      : 'Pairing, permissions, and activity sync are not available yet. Talk to your parent if you have questions.',
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
