// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:firasah_child/presentation/voice_preview.dart';

void main() {
  for (final size in [const Size(390, 844), const Size(800, 1280)]) {
    testWidgets('voice preview is disclosed as non-recording at $size', (
      tester,
    ) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        const MaterialApp(home: VoicePreview(arabic: false)),
      );
      expect(find.text('Voice preview • demonstration only'), findsOneWidget);
      expect(
        find.textContaining('No microphone or audio connection'),
        findsOneWidget,
      );
      expect(
        tester
            .widget<IconButton>(
              find.byWidgetPredicate(
                (widget) =>
                    widget is IconButton &&
                    widget.tooltip == 'Microphone unavailable',
              ),
            )
            .onPressed,
        isNull,
      );
      await tester.pump(const Duration(milliseconds: 100));
    });
  }
}
