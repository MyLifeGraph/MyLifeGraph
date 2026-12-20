import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_life_graph/features/auth/data/auth_repository.dart';
import 'package:my_life_graph/features/auth/data/pilot_participation_api_data_source.dart';
import 'package:my_life_graph/features/auth/domain/pilot_participation.dart';
import 'package:my_life_graph/features/auth/data/guest_setup_data_source.dart';
import 'package:my_life_graph/features/auth/domain/app_session.dart';
import 'package:my_life_graph/features/auth/domain/auth_captcha.dart';
import 'package:my_life_graph/features/auth/domain/auth_failure.dart';
import 'package:my_life_graph/features/auth/domain/intake_response.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  test('optional hosted account loads unconfirmed and records only voluntary acceptance', () async {
    SharedPreferences.setMockInitialValues({});
    final client = SupabaseClient(
      'http://localhost:54321', 'test-anon-key',
      authOptions: const AuthClientOptions(autoRefreshToken: false),
      httpClient: MockClient((request) async => http.Response(
        jsonEncode([{
          'id': 'profile-id', 'email': 'person@example.test',
          'display_name': 'Person', 'timezone': 'UTC', 'role': 'user',
          'auth_provider': 'email', 'onboarding_completed_at': '2026-08-01T00:00:00Z',
          'timezone_revision': 1, 'preparation_budget_revision': 1,
          'daily_preparation_budget_minutes': null,
        }]), 200, request: request, headers: {'content-type': 'application/json'},
      )),
    );
    addTearDown(client.dispose);
    await client.auth.recoverSession(jsonEncode({
      'access_token': 'synthetic-access-token', 'refresh_token': 'synthetic-refresh-token',
      'token_type': 'bearer', 'expires_in': 3600,
      'expires_at': DateTime.now().add(const Duration(hours: 1)).millisecondsSinceEpoch ~/ 1000,
      'user': {'id': 'profile-id', 'email': 'person@example.test', 'aud': 'authenticated',
        'app_metadata': {'provider': 'email'}, 'user_metadata': {}, 'created_at': '2026-08-01T00:00:00Z'},
    }));
    final gateway = _VoluntaryParticipationGateway();
    final repository = AuthRepository(client, useMockData: false,
      isHostedEnvironment: true, requiresPilotParticipation: false,
      pilotParticipationGateway: gateway);
    final session = await repository.currentSession();
    expect(session!.isAuthenticated, isTrue);
    expect(session.profile.hasCurrentPilotParticipation, isFalse);
    expect(gateway.calls, 0);
    final accepted = await repository.acceptCurrentPilotParticipation();
    expect(accepted.hasCurrentPilotParticipation, isTrue);
    expect(gateway.calls, 1);
  });

  test(
    'optional hosted participation permits OAuth but never guest access',
    () async {
      SharedPreferences.setMockInitialValues({'auth_guest_active': true});
      final client = SupabaseClient(
        'http://localhost:54321',
        'test-anon-key',
        authOptions: const AuthClientOptions(autoRefreshToken: false),
      );
      addTearDown(client.dispose);
      var launched = false;
      final repository = AuthRepository(
        client,
        useMockData: false,
        isHostedEnvironment: true,
        requiresPilotParticipation: false,
        googleOAuthLauncher: (_) async {
          launched = true;
          return true;
        },
      );
      expect(await repository.currentSession(), isNull);
      await expectLater(
        repository.continueAsGuest(),
        throwsA(isA<PilotParticipationUnavailableException>()),
      );
      await repository.signInWithGoogle();
      expect(launched, isTrue);
      final prefs = await SharedPreferences.getInstance();
      expect(
        prefs.getKeys().where((key) => key.contains('participation')),
        isEmpty,
      );
    },
  );

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('only the exact pilot alias can use its own web challenge', () {
    const team = 'https://my-life-graph-my-life-graph-s-projects.vercel.app';
    const short = 'https://my-life-graph.vercel.app';
    final challenge = Uri.parse('$team/turnstile.html');
    for (final origin in [team, short]) {
      final result = webCaptchaUrl(challenge, origin);
      expect(result.toString(), '$origin/turnstile.html');
      expect(webOAuthRedirectTo(Uri.parse('$origin/auth')), '$origin/');
    }
    for (final origin in [
      'http://my-life-graph.vercel.app',
      '$short.evil.example',
      '$short:8443',
      'https://my-life-graph-legacy.vercel.app',
      'https://another-preview.vercel.app',
    ]) {
      expect(webCaptchaUrl(challenge, origin).origin, isNot(origin));
    }
    final staging = Uri.parse('https://staging.example.test/turnstile.html');
    expect(webCaptchaUrl(staging, short), staging);
  });

  group('webOAuthRedirectTo', () {
    test('uses a hosted web origin with a trailing slash', () {
      final redirectTo = webOAuthRedirectTo(
        Uri.parse('https://app.example.test/#/auth'),
      );

      expect(redirectTo, 'https://app.example.test/');
    });

    test('uses the current localhost origin with a trailing slash', () {
      final redirectTo = webOAuthRedirectTo(
        Uri.parse('http://127.0.0.1:7357/#/auth'),
      );

      expect(redirectTo, 'http://127.0.0.1:7357/');
    });
  });

  test(
    'mock and authenticated demo profiles never migrate guest check-ins',
    () {
      final regular = _profile(email: 'person@example.test');
      final demo = _profile(email: 'demo@personal-coach.local');

      expect(
        shouldMigrateGuestCheckIns(useMockData: true, profile: regular),
        isFalse,
      );
      expect(
        shouldMigrateGuestCheckIns(useMockData: false, profile: demo),
        isFalse,
      );
      expect(
        shouldMigrateGuestCheckIns(useMockData: false, profile: regular),
        isTrue,
      );
    },
  );

  test('mock and demo auth identities skip remote profile reads at boot', () {
    expect(
      shouldReadRemoteProfileForAuthIdentity(
        useMockData: true,
        email: 'stale-auth@example.test',
        authProvider: 'email',
      ),
      isFalse,
    );
    expect(
      shouldReadRemoteProfileForAuthIdentity(
        useMockData: false,
        email: 'demo@personal-coach.local',
        authProvider: 'email',
      ),
      isFalse,
    );
    expect(
      shouldReadRemoteProfileForAuthIdentity(
        useMockData: false,
        email: 'person@example.test',
        authProvider: 'email',
      ),
      isTrue,
    );
  });

  test(
    'authenticated mock session skips pending deletion backend recovery',
    () async {
      final client = SupabaseClient(
        'http://localhost:54321',
        'test-anon-key',
        authOptions: const AuthClientOptions(autoRefreshToken: false),
      );
      addTearDown(client.dispose);
      await client.auth.recoverSession(
        jsonEncode({
          'access_token': 'synthetic-access-token',
          'refresh_token': 'synthetic-refresh-token',
          'token_type': 'bearer',
          'expires_in': 3600,
          'expires_at':
              DateTime.now()
                  .add(const Duration(hours: 1))
                  .millisecondsSinceEpoch ~/
              1000,
          'user': {
            'id': 'mock-profile-id',
            'email': 'mock-person@example.test',
            'aud': 'authenticated',
            'app_metadata': {'provider': 'google'},
            'user_metadata': {'full_name': 'Mock Person'},
            'created_at': '2026-09-10T08:00:00Z',
          },
        }),
      );
      var pendingDeletionCalls = 0;
      final repository = AuthRepository(
        client,
        useMockData: true,
        pendingAccountDeletionResolver:
            ({required userId, required accessToken}) async {
              pendingDeletionCalls += 1;
              throw StateError('Mock auth must not call FastAPI.');
            },
      );

      final session = await repository.currentSession();

      expect(session?.isAuthenticated, isTrue);
      expect(session?.profile.name, 'Mock Person');
      expect(pendingDeletionCalls, 0);
    },
  );

  test('real authenticated session still checks pending deletion recovery',
      () async {
    final client = SupabaseClient(
      'http://localhost:54321',
      'test-anon-key',
      authOptions: const AuthClientOptions(autoRefreshToken: false),
    );
    addTearDown(client.dispose);
    await client.auth.recoverSession(jsonEncode({
      'access_token': 'synthetic-access-token',
      'refresh_token': 'synthetic-refresh-token',
      'token_type': 'bearer',
      'expires_in': 3600,
      'expires_at': DateTime.now()
              .add(const Duration(hours: 1))
              .millisecondsSinceEpoch ~/
          1000,
      'user': {
        'id': 'real-profile-id',
        'email': 'real-person@example.test',
        'aud': 'authenticated',
        'app_metadata': {'provider': 'google'},
        'user_metadata': {},
        'created_at': '2026-09-10T08:00:00Z',
      },
    }));
    var pendingDeletionCalls = 0;
    final repository = AuthRepository(
      client,
      useMockData: false,
      isHostedEnvironment: true,
      pendingAccountDeletionResolver: ({
        required userId,
        required accessToken,
      }) async {
        pendingDeletionCalls += 1;
        throw StateError('expected production recovery check');
      },
    );

    await expectLater(
      repository.currentSession(),
      throwsA(
        isA<StateError>().having(
          (error) => error.message,
          'message',
          'expected production recovery check',
        ),
      ),
    );
    expect(pendingDeletionCalls, 1);
  });

  test(
    'local real session continues when pending deletion recovery fails',
    () async {
      final client = SupabaseClient(
        'http://localhost:54321',
        'test-anon-key',
        authOptions: const AuthClientOptions(autoRefreshToken: false),
        httpClient: MockClient((request) async {
          return http.Response(
            jsonEncode([
              {
                'id': 'local-profile-id',
                'email': 'student@example.test',
                'display_name': 'Maya Student Demo',
                'timezone': 'Europe/Berlin',
                'role': 'user',
                'auth_provider': 'email',
                'onboarding_completed_at': '2026-08-01T00:00:00Z',
                'timezone_revision': 1,
                'preparation_budget_revision': 1,
                'daily_preparation_budget_minutes': null,
              },
            ]),
            200,
            request: request,
            headers: {'content-type': 'application/json'},
          );
        }),
      );
      addTearDown(client.dispose);
      await client.auth.recoverSession(
        jsonEncode({
          'access_token': 'synthetic-access-token',
          'refresh_token': 'synthetic-refresh-token',
          'token_type': 'bearer',
          'expires_in': 3600,
          'expires_at':
              DateTime.now()
                  .add(const Duration(hours: 1))
                  .millisecondsSinceEpoch ~/
              1000,
          'user': {
            'id': 'local-profile-id',
            'email': 'student@example.test',
            'aud': 'authenticated',
            'app_metadata': {'provider': 'email'},
            'user_metadata': {},
            'created_at': '2026-08-01T00:00:00Z',
          },
        }),
      );
      var pendingDeletionCalls = 0;
      final repository = AuthRepository(
        client,
        useMockData: false,
        isHostedEnvironment: false,
        pendingAccountDeletionResolver: ({
          required userId,
          required accessToken,
        }) async {
          pendingDeletionCalls += 1;
          throw StateError('local FastAPI CORS');
        },
      );

      final session = await repository.currentSession();

      expect(pendingDeletionCalls, 1);
      expect(session?.isAuthenticated, isTrue);
      expect(session?.profile.email, 'student@example.test');
    },
  );

  test(
    'missing real profile fails after one read without a repair write',
    () async {
      final requests = <http.Request>[];
      final client = SupabaseClient(
        'http://localhost:54321',
        'test-anon-key',
        httpClient: MockClient((request) async {
          requests.add(request);
          return http.Response(
            '[]',
            200,
            request: request,
            headers: {'content-type': 'application/json'},
          );
        }),
        accessToken: () async => 'test-access-token',
      );
      addTearDown(client.dispose);
      final repository = AuthRepository(client, useMockData: false);
      const user = User(
        id: 'missing-profile-user',
        appMetadata: {'provider': 'email'},
        userMetadata: {'display_name': 'Profile-less Person'},
        aud: 'authenticated',
        email: 'profile-less@example.test',
        createdAt: '2026-07-31T08:00:00Z',
      );

      await expectLater(
        repository.requireProfileForAuthUser(user),
        throwsA(isA<MissingProfileInvariantException>()),
      );

      expect(requests, hasLength(1));
      expect(requests.single.method, 'GET');
      expect(requests.single.url.path, '/rest/v1/profiles');
      expect(
        requests.single.url.queryParameters['id'],
        'eq.missing-profile-user',
      );
    },
  );

  test(
    'authenticated local-demo reload overlays local setup name and state',
    () async {
      const dataSource = GuestSetupDataSource();
      await dataSource.save(
        IntakeSetupSaveRequest(
          requestId: 'd486cd80-dd1c-4252-abde-481a75f08042',
          baseRevision: 0,
          responses: _requiredDraft().copyWith(displayName: 'Local Setup Name'),
        ),
      );
      final remoteProfile = _profile(
        email: 'demo@personal-coach.local',
        name: 'Remote Profile Name',
        onboardingDone: false,
      );

      final overlaid = await overlayLocalDemoSetup(
        profile: remoteProfile,
        dataSource: dataSource,
      );

      expect(overlaid.name, 'Local Setup Name');
      expect(overlaid.onboardingDone, isTrue);
    },
  );

  test(
    'profile participation comes from backend columns, not user metadata',
    () async {
      final requests = <http.Request>[];
      final client = SupabaseClient(
        'http://localhost:54321',
        'test-anon-key',
        httpClient: MockClient((request) async {
          requests.add(request);
          return http.Response(
            '''[{"id":"profile-id","email":"person@example.test","display_name":"Person","timezone":"Europe/Berlin","daily_preparation_budget_minutes":null,"timezone_revision":1,"preparation_budget_revision":1,"auth_provider":"email","onboarding_completed_at":null,"role":"user","pilot_participation_notice_version":"pilot-participation-notice-v1","pilot_participation_accepted_at":"2026-08-19T12:00:00Z"}]''',
            200,
            request: request,
            headers: {'content-type': 'application/json'},
          );
        }),
        accessToken: () async => 'test-access-token',
      );
      addTearDown(client.dispose);
      final repository = AuthRepository(client, useMockData: false);
      const user = User(
        id: 'profile-id',
        appMetadata: {'provider': 'email'},
        userMetadata: {'pilot_participation_notice_version': 'forged-v99'},
        aud: 'authenticated',
        email: 'person@example.test',
        createdAt: '2026-08-19T08:00:00Z',
      );

      final profile = await repository.requireProfileForAuthUser(user);

      expect(profile.hasCurrentPilotParticipation, isTrue);
      expect(requests, hasLength(1));
      expect(
        requests.single.url.queryParameters['select'],
        contains('pilot_participation_accepted_at'),
      );
    },
  );

  test(
    'authenticated local-demo reload honors compatibility setup prefs',
    () async {
      SharedPreferences.setMockInitialValues({
        GuestSetupDataSource.guestNameKey: 'Compatibility Name',
        GuestSetupDataSource.guestOnboardingDoneKey: true,
      });

      final overlaid = await overlayLocalDemoSetup(
        profile: _profile(
          email: 'demo@personal-coach.local',
          name: 'Auth Metadata Name',
          onboardingDone: false,
        ),
        dataSource: const GuestSetupDataSource(),
      );

      expect(overlaid.name, 'Compatibility Name');
      expect(overlaid.onboardingDone, isTrue);
    },
  );

  test(
    'local-demo onboarding state never falls through from a remote profile',
    () async {
      final overlaid = await overlayLocalDemoSetup(
        profile: _profile(
          email: 'demo@personal-coach.local',
          onboardingDone: true,
        ),
        dataSource: const GuestSetupDataSource(),
      );

      expect(overlaid.onboardingDone, isFalse);
    },
  );

  test(
    'hosted email auth fails closed and forwards a fresh CAPTCHA token',
    () async {
      final requests = <http.Request>[];
      final client = SupabaseClient(
        'http://localhost:54321',
        'test-anon-key',
        httpClient: MockClient((request) async {
          requests.add(request);
          return http.Response(
            '{"message":"stop after request capture"}',
            400,
            request: request,
            headers: {'content-type': 'application/json'},
          );
        }),
        authOptions: const AuthClientOptions(
          autoRefreshToken: false,
          authFlowType: AuthFlowType.implicit,
        ),
      );
      addTearDown(client.dispose);
      final repository = AuthRepository(
        client,
        useMockData: false,
        requiresAuthCaptcha: true,
      );

      await expectLater(
        repository.requestPasswordReset(email: 'person@example.test'),
        throwsA(isA<AuthCaptchaException>()),
      );
      expect(requests, isEmpty);

      final operations = <Future<void> Function(String)>[
        (token) async {
          await repository.signInWithEmail(
            email: 'person@example.test',
            password: 'password',
            captchaToken: token,
          );
        },
        (token) async {
          await repository.registerWithEmail(
            email: 'person@example.test',
            password: 'password',
            captchaToken: token,
          );
        },
        (token) => repository.requestPasswordReset(
          email: 'person@example.test',
          captchaToken: token,
        ),
        (token) => repository.resendSignupConfirmation(
          email: 'person@example.test',
          captchaToken: token,
        ),
      ];

      for (var index = 0; index < operations.length; index += 1) {
        final token = 'fresh-turnstile-token-$index';
        await expectLater(
          operations[index](token),
          throwsA(isA<AuthException>()),
        );
        final body = jsonDecode(requests[index].body) as Map<String, dynamic>;
        expect(
          (body['gotrue_meta_security']
              as Map<String, dynamic>)['captcha_token'],
          token,
        );
      }
    },
  );

  test(
    'failed signup and abandoned OAuth retain no participation consent',
    () async {
      final requests = <http.Request>[];
      final client = SupabaseClient(
        'http://localhost:54321',
        'test-anon-key',
        httpClient: MockClient((request) async {
          requests.add(request);
          return http.Response(
            '{"message":"signup rejected"}',
            400,
            request: request,
            headers: {'content-type': 'application/json'},
          );
        }),
        authOptions: const AuthClientOptions(
          autoRefreshToken: false,
          authFlowType: AuthFlowType.implicit,
        ),
      );
      addTearDown(client.dispose);
      final repository = AuthRepository(
        client,
        useMockData: false,
        requiresPilotParticipation: true,
        googleOAuthLauncher: (_) async => false,
      );

      await expectLater(
        repository.registerWithEmail(
          email: 'person@example.test',
          password: 'password',
          confirmed18OrOlder: true,
        ),
        throwsA(isA<AuthException>()),
      );
      await expectLater(
        repository.signInWithGoogle(confirmed18OrOlder: true),
        throwsA(isA<AuthException>()),
      );

      final preferences = await SharedPreferences.getInstance();
      expect(
        preferences.getKeys().where((key) => key.contains('participation')),
        isEmpty,
      );
      expect(requests, hasLength(1));
    },
  );
}

AppProfile _profile({
  required String email,
  String name = 'Remote Name',
  bool onboardingDone = false,
}) {
  return AppProfile(
    id: 'profile-id',
    email: email,
    name: name,
    timezone: 'Europe/Berlin',
    role: AppRole.user,
    onboardingDone: onboardingDone,
    authProvider: 'email',
  );
}

IntakeResponseDraft _requiredDraft() {
  return const IntakeResponseDraft(
    displayName: null,
    weekdayShape: 'flexible',
    bestEnergyWindow: 'morning',
    routines: [],
    fixedCommitments: [],
    calendarConnectionIntent: null,
  );
}

class _VoluntaryParticipationGateway implements PilotParticipationGateway {
  int calls = 0;
  @override
  Future<PilotParticipationAcceptance> accept({required String accessToken}) async {
    calls++;
    return PilotParticipationAcceptance(noticeVersion: pilotParticipationNoticeVersion,
      acceptedAt: DateTime.utc(2026, 9, 7), replayed: false);
  }
}
