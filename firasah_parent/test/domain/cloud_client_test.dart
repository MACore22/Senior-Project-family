import 'package:flutter_test/flutter_test.dart';
import 'package:firasah_parent/cloud/cloud_client.dart';
void main() {
  test('cloud URLs reject insecure remote hosts and credentials in URLs', () {
    expect(() => validateCloudBase('http://example.com'), throwsArgumentError);
    expect(() => validateCloudBase('https://user:secret@example.com'), throwsArgumentError);
    expect(validateCloudBase('https://example.com').host, 'example.com');
    expect(validateCloudBase('http://10.0.2.2:8000').host, '10.0.2.2');
  });
}
