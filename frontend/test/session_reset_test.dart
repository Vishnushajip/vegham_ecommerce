import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vegham_ecommerce/services/api/api_client.dart';
import 'package:vegham_ecommerce/services/cache/app_cache_service.dart';
import 'package:vegham_ecommerce/services/session/session_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('ApiClient.shouldEndSession', () {
    test('ends the session on a 401 from a protected endpoint', () {
      expect(
        ApiClient.shouldEndSession(
          statusCode: 401,
          requiresAuth: true,
          path: '/products',
        ),
        isTrue,
      );
    });

    test('keeps the session for other failures and when offline', () {
      for (final status in [null, 400, 403, 404, 409, 429, 500, 502, 503]) {
        expect(
          ApiClient.shouldEndSession(
            statusCode: status,
            requiresAuth: true,
            path: '/products',
          ),
          isFalse,
          reason: 'status $status must not sign the user out',
        );
      }
    });

    test('keeps the session for public requests and owner registration', () {
      expect(
        ApiClient.shouldEndSession(
          statusCode: 401,
          requiresAuth: false,
          path: '/categories',
        ),
        isFalse,
      );
      expect(
        ApiClient.shouldEndSession(
          statusCode: 401,
          requiresAuth: true,
          path: '/auth/register-owner',
        ),
        isFalse,
      );
    });
  });

  group('SessionService.handleUnauthorized', () {
    test(
      'clears cached data once and keeps the first sign-in notice',
      () async {
        final container = ProviderContainer();
        addTearDown(container.dispose);
        final cache = container.read(appCacheServiceProvider)
          ..set('shops:list', 'cached', const Duration(minutes: 5));
        final session = container.read(sessionServiceProvider);

        await Future.wait([
          session.handleUnauthorized(reason: 'Session expired.'),
          session.handleUnauthorized(reason: 'Second reset.'),
        ]);

        expect(cache.get<String>('shops:list'), isNull);
        expect(await session.consumePendingNotice(), 'Session expired.');
        expect(await session.consumePendingNotice(), isNull);
      },
    );
  });
}
