@TestOn('browser')
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:my_life_graph/features/auth/data/google_oauth_web.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:web/web.dart' as web;

class _MemoryStorage extends GotrueAsyncStorage {
  final _items = <String, String>{};

  @override
  Future<String?> getItem({required String key}) async => _items[key];

  @override
  Future<void> setItem({required String key, required String value}) async {
    _items[key] = value;
  }

  @override
  Future<void> removeItem({required String key}) async {
    _items.remove(key);
  }
}

void main() {
  const origin = 'https://my-life-graph.vercel.app/';
  late SupabaseClient client;
  late _MemoryStorage storage;

  setUp(() {
    storage = _MemoryStorage();
    client = SupabaseClient(
      'https://project.invalid',
      'test-only',
      authOptions: AuthClientOptions(
        autoRefreshToken: false,
        pkceAsyncStorage: storage,
      ),
    );
    addTearDown(client.dispose);
  });

  test('uses the SDK Google PKCE URL and observes page departure', () async {
    final opened = await launchGoogleOAuth(
      client,
      origin,
      navigate: (url) {
        final uri = Uri.parse(url);
        expect(uri.origin, 'https://project.invalid');
        expect(uri.path, '/auth/v1/authorize');
        expect(uri.queryParameters['provider'], 'google');
        expect(uri.queryParameters['redirect_to'], origin);
        expect(uri.queryParameters['flow_type'], 'pkce');
        expect(uri.queryParameters['code_challenge_method'], 's256');
        expect(
          uri.queryParameters['code_challenge'],
          matches(RegExp(r'^[A-Za-z0-9_-]{43}$')),
        );
        expect(storage._items, hasLength(1));
        expect(url, isNot(contains(storage._items.values.single)));
        web.window.dispatchEvent(web.Event('pagehide'));
      },
    );
    expect(opened, isTrue);
    expect(client.auth.currentSession, isNull);
  });

  test('a silently ignored navigation fails and allows a retry', () async {
    expect(
      await launchGoogleOAuth(
        client,
        origin,
        navigate: (_) {},
        timeout: Duration.zero,
      ),
      isFalse,
    );
    expect(
      await launchGoogleOAuth(
        client,
        origin,
        navigate: (_) {
          web.window.dispatchEvent(web.Event('pagehide'));
        },
      ),
      isTrue,
    );
  });

  test('an immediate navigation exception reaches the form', () async {
    await expectLater(
      launchGoogleOAuth(
        client,
        origin,
        navigate: (_) => throw StateError('blocked'),
      ),
      throwsStateError,
    );
  });
}
