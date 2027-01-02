@TestOn('vm')
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:my_life_graph/composition/auth_providers.dart';
import 'package:my_life_graph/core/bootstrap/windows_auth_storage.dart';
import 'package:my_life_graph/core/config/app_config.dart';
import 'package:my_life_graph/core/theme/app_theme.dart';
import 'package:my_life_graph/features/auth/application/desktop_auth_links.dart';
import 'package:my_life_graph/features/auth/data/auth_repository.dart';
import 'package:my_life_graph/features/auth/data/windows_auth_links.dart';
import 'package:my_life_graph/features/auth/domain/auth_captcha.dart';
import 'package:my_life_graph/features/auth/presentation/captcha/auth_captcha_platform_windows.dart';
import 'package:my_life_graph/features/auth/presentation/pages/auth_page.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const _project = 'https://project.invalid';
const _code = 'synthetic-for-local-tests-only';

void main() {
  late SupabaseClient client;
  late WindowsAuthLinks links;
  late AuthRepository repository;
  late List<http.Request> requests;
  late Uri opened;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    requests = [];
    client = SupabaseClient(
      _project,
      'test-only',
      authOptions: windowsAuthOptions(
        Uri.parse(_project),
      ).copyWith(autoRefreshToken: false),
      httpClient: MockClient((request) async {
        requests.add(request);
        final response = switch (request.url.path) {
          '/auth/v1/token' => _session,
          '/auth/v1/signup' => _session['user'],
          '/auth/v1/recover' || '/auth/v1/resend' => <String, Object>{},
          _ => throw StateError('Unexpected request'),
        };
        return http.Response(
          jsonEncode(response),
          200,
          headers: {'content-type': 'application/json'},
          request: request,
        );
      }),
    );
    links = WindowsAuthLinks(
      client,
      port: 0,
      launch: (url) async {
        opened = url;
        return true;
      },
    );
    repository = AuthRepository(
      client,
      useMockData: false,
      requiresAuthCaptcha: true,
      isHostedEnvironment: true,
      desktopAuthLinks: links,
    );
    addTearDown(client.dispose);
    addTearDown(links.cancel);
  });

  test(
    'Windows uses project-scoped secure sessions and process-only PKCE',
    () async {
      final options = windowsAuthOptions(Uri.parse(_project));
      final next = windowsAuthOptions(Uri.parse(_project));
      final other = windowsAuthOptions(Uri.parse('https://another.invalid'));
      expect(options.detectSessionInUri, isFalse);
      expect(options.authFlowType, AuthFlowType.pkce);
      await options.pkceAsyncStorage!.setItem(key: 'test', value: 'sample');
      expect(await next.pkceAsyncStorage!.getItem(key: 'test'), isNull);
      final store = options.localStorage!;
      await store.initialize();
      await store.persistSession('example');
      expect(await next.localStorage!.accessToken(), 'example');
      expect(await other.localStorage!.hasAccessToken(), isFalse);
      await Future.wait([
        store.persistSession('older'),
        store.removePersistedSession(),
      ]);
      expect(await next.localStorage!.hasAccessToken(), isFalse);
      expect((await SharedPreferences.getInstance()).getKeys(), isEmpty);
    },
  );

  test(
    'account smoke neither restores nor changes the Windows session',
    () async {
      final project = Uri.parse(_project);
      final account = windowsAuthOptions(project);
      final smoke = windowsAuthOptions(project, isolated: true);
      await account.localStorage!.persistSession('existing');
      expect(smoke.detectSessionInUri, isFalse);
      expect(await smoke.localStorage!.accessToken(), isNull);
      await smoke.localStorage!.persistSession('temporary');
      await smoke.localStorage!.removePersistedSession();
      expect(await account.localStorage!.accessToken(), 'existing');
    },
  );

  test(
    'Google uses one exclusive, unpredictable callback and SDK PKCE exchange',
    () async {
      await repository.signInWithGoogle();
      expect(links.value, DesktopAuthStep.browser);
      expect(opened.origin, _project);
      expect(opened.path, '/auth/v1/authorize');
      final query = opened.queryParameters;
      expect(query['provider'], 'google');
      expect(query['flow_type'], 'pkce');
      expect(query['code_challenge_method'], 's256');
      final redirect = Uri.parse(query['redirect_to']!);
      expect(redirect.host, '127.0.0.1');
      expect(redirect.path, matches(RegExp(r'^/windows/[A-Za-z0-9_-]{32}/$')));
      await expectLater(repository.signInWithGoogle(), throwsStateError);
      await expectLater(
        ServerSocket.bind(InternetAddress.loopbackIPv4, redirect.port),
        throwsA(isA<SocketException>()),
      );
      final callback = redirect.replace(query: 'code=$_code');
      for (final request in [
        _get(callback.replace(path: '/windows/different/')),
        _get(callback, host: 'attacker.invalid'),
        _get(callback, host: 'localhost:${redirect.port}'),
        _get(callback, method: 'POST'),
        _get(callback.replace(query: 'code=short')),
        _get(callback.replace(query: 'code=$_code&code=$_code')),
        _get(callback.replace(query: 'code=$_code&extra=bad')),
        _get(callback.replace(query: 'error=access_denied&code=$_code')),
        _get(callback.replace(query: 'access_token=ignored')),
      ]) {
        expect(await request, startsWith('HTTP/1.1 400'));
      }
      expect(requests, isEmpty);
      final event = client.auth.onAuthStateChange.firstWhere(
        (state) => state.event == AuthChangeEvent.signedIn,
      );
      final response = await _get(callback);
      expect(response, startsWith('HTTP/1.1 200'));
      expect(response.toLowerCase(), contains('cache-control: no-store'));
      expect(response, isNot(contains(_code)));
      expect(
        (await event.timeout(const Duration(seconds: 3))).session?.user.id,
        'mock-user',
      );
      final token = requests.single;
      expect(token.url.queryParameters['grant_type'], 'pkce');
      final body = jsonDecode(token.body) as Map<String, dynamic>;
      expect(body['auth_code'], _code);
      final verifier = body['code_verifier'] as String;
      expect(opened.toString(), isNot(contains(verifier)));
      final expected = base64Url
          .encode(sha256.convert(utf8.encode(verifier)).bytes)
          .replaceAll('=', '');
      expect(expected, query['code_challenge']);
      await expectLater(_get(callback), throwsA(isA<SocketException>()));
      expect(requests, hasLength(1));
    },
  );

  test(
    'browser cancellation closes the old listener and permits retry',
    () async {
      await links.openGoogle();
      final first = Uri.parse(opened.queryParameters['redirect_to']!);
      final status = _changed(links);
      expect(
        await _get(first.replace(query: 'error=access_denied')),
        contains('cancelled'),
      );
      await status;
      expect(links.value, isNull);
      await links.openGoogle();
      final second = Uri.parse(opened.queryParameters['redirect_to']!);
      expect(second.path, isNot(first.path));
      links.cancel();
      expect(links.value, isNull);
      expect(requests, isEmpty);
      expect(client.auth.currentSession, isNull);
    },
  );

  test('launch failure and timeout release the callback port', () async {
    final failed = WindowsAuthLinks(
      client,
      port: 0,
      launch: (url) async {
        opened = url;
        return false;
      },
    );
    expect(await failed.openGoogle(), isFalse);
    final port = Uri.parse(opened.queryParameters['redirect_to']!).port;
    final timed = WindowsAuthLinks(
      client,
      port: port,
      timeout: const Duration(milliseconds: 25),
      launch: (_) async => true,
    );
    addTearDown(timed.cancel);
    for (var i = 0; i < 4; i++) {
      expect(await timed.openGoogle(), isTrue);
      timed.cancel();
    }
    await timed.openGoogle();
    await _changed(timed);
    expect(timed.value, DesktopAuthStep.expired);
    final socket = await ServerSocket.bind(InternetAddress.loopbackIPv4, port);
    await socket.close();
    expect(requests, isEmpty);
  });

  test(
    'email signup, resend and recovery create distinct native links',
    () async {
      const email = 'person@example.test';
      await repository.registerWithEmail(
        email: email,
        password: 'synthetic-password',
        captchaToken: 'signup-sample',
      );
      expect(links.value, DesktopAuthStep.confirmation);
      links.cancel();
      await repository.resendSignupConfirmation(
        email: email,
        captchaToken: 'resend-sample',
      );
      expect(links.value, DesktopAuthStep.confirmation);
      links.cancel();
      await repository.requestPasswordReset(
        email: email,
        captchaToken: 'reset-sample',
      );
      expect(links.value, DesktopAuthStep.recovery);
      final redirects = requests
          .map((r) => Uri.parse(r.url.queryParameters['redirect_to']!))
          .toList();
      expect(redirects.map((r) => r.path).toSet(), hasLength(3));
      for (final url in redirects) {
        expect(url.host, '127.0.0.1');
      }
      final event = client.auth.onAuthStateChange.firstWhere(
        (state) => state.event == AuthChangeEvent.passwordRecovery,
      );
      await _get(redirects.last.replace(query: 'code=$_code'));
      expect(
        (await event.timeout(const Duration(seconds: 3))).session?.user.id,
        'mock-user',
      );
      expect(requests.last.url.path, '/auth/v1/token');
    },
  );

  test('verification rejects stale, mismatched and malformed messages', () {
    final sample = {
      'kind': 'mylifegraph_turnstile',
      'nonce': 'fresh',
      'action': 'signin',
      'token': 'sample',
    };
    String validate(String message) =>
        validateWindowsChallenge(message, action: 'signin', nonce: 'fresh');
    expect(validate(jsonEncode(sample)), 'sample');
    for (final message in [
      'invalid',
      ...[
        {'nonce': 'old'},
        {'kind': 'other'},
        {'action': 'signup'},
        {'error': 'cancelled'},
        {'token': 1},
        {'token': 'a' * 2049},
      ].map((override) => jsonEncode({...sample, ...override})),
    ]) {
      expect(() => validate(message), throwsA(isA<AuthCaptchaException>()));
    }
  });

  testWidgets('browser wait is cancellable at 320 pixels and 200% text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appConfigProvider.overrideWithValue(
            const AppConfig(
              environment: 'pilot',
              supabaseUrl: '',
              supabaseAnonKey: '',
              aiServiceBaseUrl: 'https://api.invalid',
              useMockData: false,
              pilotParticipationRequired: false,
            ),
          ),
          authRepositoryProvider.overrideWithValue(repository),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: const TextScaler.linear(2)),
            child: child!,
          ),
          home: const AuthPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    links.value = DesktopAuthStep.browser;
    await tester.pumpAndSettle();
    expect(find.text('Continue in your browser'), findsOneWidget);
    final cancel = find.text('Cancel sign-in');
    await tester.ensureVisible(cancel);
    await tester.pumpAndSettle();
    await tester.tap(cancel);
    await tester.pumpAndSettle();
    expect(find.text('Continue with Google'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

Future<void> _changed(WindowsAuthLinks links) async {
  final changed = Completer<void>();
  void check() {
    if (links.value != DesktopAuthStep.exchanging && !changed.isCompleted) {
      changed.complete();
    }
  }

  links.addListener(check);
  try {
    await changed.future.timeout(const Duration(seconds: 3));
  } finally {
    links.removeListener(check);
  }
}

Future<String> _get(Uri url, {String? host, String method = 'GET'}) async {
  final socket = await Socket.connect(url.host, url.port);
  try {
    socket.write(
      '$method ${url.path}?${url.query} HTTP/1.1\r\nHost: ${host ?? url.authority}\r\nConnection: close\r\n\r\n',
    );
    await socket.flush();
    return await utf8.decoder
        .bind(socket)
        .join()
        .timeout(const Duration(seconds: 3));
  } finally {
    socket.destroy();
  }
}

const _session = <String, Object>{
  'access_token': 'test-only',
  'refresh_token': 'test-only',
  'token_type': 'bearer',
  'expires_in': 3600,
  'user': {
    'id': 'mock-user',
    'email': 'person@example.test',
    'aud': 'authenticated',
    'app_metadata': {'provider': 'google'},
    'user_metadata': <String, Object>{},
    'created_at': '2026-10-01T00:00:00Z',
  },
};
