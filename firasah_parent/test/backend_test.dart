import 'package:flutter_test/flutter_test.dart';
import 'package:firasah_parent/main.dart';

void main() {
  test('demo backend login and activity', () async {
    final api = Api();
    final session = await api.call(
      '/auth/login',
      method: 'POST',
      body: {'email': 'parent@firasah.test', 'password': 'Demo@123456'},
    );
    final token = session['access_token'] as String;
    final children = await api.call('/children', token: token) as List;
    expect(children, isNotEmpty);
    final activities = await api.call(
      '/children/${children.first['id']}/activities',
      token: token,
    ) as List;
    expect(activities, isNotEmpty);
    expect(activities.first['source'], 'demo');
  }, skip: !const bool.fromEnvironment('RUN_BACKEND_TEST'));
}
