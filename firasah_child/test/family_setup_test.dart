// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:firasah_child/presentation/family_setup_page.dart';

class FakeSetup implements FamilySetupApi {
  @override
  Future<Map<String, dynamic>> authorize(
    String url,
    String email,
    String password,
    String previewBypass,
  ) async => {'setup_token': 'temporary', 'synthetic': true};
  @override
  Future<List<dynamic>> profiles(String token) async => [
    {
      'id': 'profile-a',
      'name': 'Amina',
      'age': 10,
      'device_status': 'not_connected',
      'synthetic': true,
    },
    {
      'id': 'profile-b',
      'name': 'Omar',
      'age': 12,
      'device_status': 'not_connected',
      'synthetic': true,
    },
  ];
  @override
  Future<Map<String, dynamic>> complete(
    String token,
    String id,
    String name,
  ) async => {
    'device_id': 'device-a',
    'device_token': 'fictional',
    'profile_id': id,
    'synthetic': true,
    'real_monitoring_enabled': false,
  };
  @override
  Future<void> revoke(String deviceToken) async {}
}

void main() {
  testWidgets(
    'parent reviews and confirms one fictional child without a child password',
    (tester) async {
      String? selected;
      await tester.pumpWidget(
        MaterialApp(
          home: FamilySetupPage(
            arabic: false,
            api: FakeSetup(),
            onSetup: (base, profile, device) async {
              selected = profile['id'] as String;
            },
          ),
        ),
      );
      await tester.enterText(
        find.byKey(const Key('setup-email')),
        'parent@example.com',
      );
      await tester.enterText(
        find.byKey(const Key('setup-password')),
        'fictional-password',
      );
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      expect(find.text('Amina'), findsOneWidget);
      expect(find.text('Omar'), findsOneWidget);
      await tester.tap(find.text('Amina'));
      await tester.pumpAndSettle();
      expect(find.textContaining('not proof of guardianship'), findsOneWidget);
      await tester.tap(find.text('Confirm fictional setup'));
      await tester.pumpAndSettle();
      expect(selected, 'profile-a');
    },
  );
}
