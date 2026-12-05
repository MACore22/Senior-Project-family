import 'package:flutter_test/flutter_test.dart';
import 'package:firasah_parent/cloud/cloud_client.dart';

void main() {
  test('cloud URLs reject insecure remote hosts and credentials in URLs', () {
    expect(() => validateCloudBase('http://example.com'), throwsArgumentError);
    expect(
      () => validateCloudBase('https://user:secret@example.com'),
      throwsArgumentError,
    );
    expect(validateCloudBase('https://example.com').host, 'example.com');
    expect(validateCloudBase('http://10.0.2.2:8000').host, '10.0.2.2');
  });

  test(
    'preview protection credentials are restricted to HTTPS Vercel hosts',
    () {
      expect(
        validatePreviewBypass(
          'https://hisn-preview.vercel.app',
          'test-bypass',
          allowedHost: 'hisn-preview.vercel.app',
        ),
        'test-bypass',
      );
      expect(
        () => validatePreviewBypass('https://example.com', 'test-bypass'),
        throwsArgumentError,
      );
      expect(
        () => validatePreviewBypass(
          'https://other.vercel.app',
          'test-bypass',
          allowedHost: 'hisn-preview.vercel.app',
        ),
        throwsArgumentError,
      );
      expect(
        () => validatePreviewBypass('http://10.0.2.2:8000', 'test-bypass'),
        throwsArgumentError,
      );
      expect(validatePreviewBypass('https://example.com', ''), isNull);
    },
  );
  test(
    'preview endpoint migration only accepts the explicitly trusted old host',
    () {
      expect(
        resolvePreviewBase(
          'https://old.vercel.app',
          previousHost: 'old.vercel.app',
          currentHost: 'new.vercel.app',
        ),
        'https://new.vercel.app',
      );
      expect(
        resolvePreviewBase(
          'https://other.vercel.app',
          previousHost: 'old.vercel.app',
          currentHost: 'new.vercel.app',
        ),
        'https://other.vercel.app',
      );
    },
  );
  test('concurrent refresh accepts only a newer session for the same account and server', () {
    final current = {
      'user_id': 'child',
      'base': 'https://example.com',
      'access': 'new-access',
      'refresh': 'new-refresh',
    };
    expect(
      newerCloudSession(
        current,
        userId: 'child',
        base: 'https://example.com',
        attemptedRefresh: 'old-refresh',
      ),
      isTrue,
    );
    expect(
      newerCloudSession(
        current,
        userId: 'other',
        base: 'https://example.com',
        attemptedRefresh: 'old-refresh',
      ),
      isFalse,
    );
    expect(
      newerCloudSession(
        current,
        userId: 'child',
        base: 'https://other.example.com',
        attemptedRefresh: 'old-refresh',
      ),
      isFalse,
    );
    expect(
      newerCloudSession(
        current,
        userId: 'child',
        base: 'https://example.com',
        attemptedRefresh: 'new-refresh',
      ),
      isFalse,
    );
  });
}
