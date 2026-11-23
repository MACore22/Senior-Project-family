// ignore_for_file: deprecated_member_use
import 'package:flutter_test/flutter_test.dart';
import 'package:firasah_child/main.dart';

void main() {
  testWidgets('Clearly reports inactive monitoring', (tester) async {
    await tester.pumpWidget(const ChildApp());
    expect(find.text('المراقبة غير نشطة'), findsOneWidget);
  });
}
