// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:firasah_child/presentation/assistant_page.dart';
import 'package:firasah_child/services/offline_assistant.dart';

class MemoryAssistant implements AssistantRepository {
  final List<AssistantMessage> history = [];
  @override
  Future<int> create(String owner) async => 1;
  @override
  Future<List<AssistantConversation>> list(String owner) async => [
    AssistantConversation(1, DateTime(2026)),
  ];
  @override
  Future<List<AssistantMessage>> messages(String owner, int id) async =>
      history;
  @override
  Future<void> send(
    String owner,
    int id,
    String text, {
    required bool arabic,
  }) async {
    history.add(AssistantMessage(text, true, DateTime(2026)));
    history.add(
      AssistantMessage(
        arabic ? 'رسالة مساعد واضحة' : 'A clear assistant reply',
        false,
        DateTime(2026),
      ),
    );
  }

  @override
  Future<void> delete(String owner, int id) async => history.clear();
  @override
  Future<void> clear(String owner) async => history.clear();
}

void main() {
  for (final size in [
    const Size(390, 844),
    const Size(800, 1280),
    const Size(1280, 800),
  ]) {
    for (final arabic in [true, false]) {
      for (final dark in [true, false]) {
        testWidgets(
          'assistant ${size.width}x${size.height} ar=$arabic dark=$dark',
          (tester) async {
            tester.view.physicalSize = size;
            tester.view.devicePixelRatio = 1;
            addTearDown(tester.view.resetPhysicalSize);
            addTearDown(tester.view.resetDevicePixelRatio);
            final repository = MemoryAssistant();
            await tester.pumpWidget(
              MaterialApp(
                theme: dark ? ThemeData.dark() : ThemeData.light(),
                home: Directionality(
                  textDirection: arabic ? TextDirection.rtl : TextDirection.ltr,
                  child: Scaffold(
                    body: AssistantPage(
                      assistant: repository,
                      owner: 'child',
                      arabic: arabic,
                    ),
                  ),
                ),
              ),
            );
            await tester.pumpAndSettle();
            await tester.tap(find.text(arabic ? 'ساعدني أذاكر' : 'Study help'));
            await tester.pumpAndSettle();
            expect(
              find.text(
                arabic ? 'رسالة مساعد واضحة' : 'A clear assistant reply',
              ),
              findsOneWidget,
            );
            expect(tester.takeException(), isNull);
          },
        );
      }
    }
  }
}
