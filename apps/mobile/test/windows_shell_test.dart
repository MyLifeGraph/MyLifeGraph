@TestOn('vm')
library;

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:my_life_graph/features/auth/data/auth_repository.dart';
import 'package:my_life_graph/features/focus_protection/presentation/pages/windows_blocking_page.dart';
import 'package:my_life_graph/main_windows.dart' as desktop;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  testWidgets(
    'native tabs load on demand and retain the correct form and device status',
    (tester) async {
      final visits = <desktop.DesktopTab>[];
      var reads = 0;
      await tester.pumpWidget(
        desktop.WindowsShell(
          initial: desktop.DesktopTab.account,
          buildPane: (tab) {
            visits.add(tab);
            return MaterialApp(
              home: Scaffold(
                body: tab == desktop.DesktopTab.blocking
                    ? WindowsBlockingPage(
                        standalone: true,
                        command: (name, [args]) async {
                          expect(name, 'status');
                          reads++;
                          return {'enabled': false, 'revision': 1, 'plans': []};
                        },
                      )
                    : TextField(key: ValueKey(tab)),
              ),
            );
          },
        ),
      );
      await tester.pumpAndSettle();
      expect(visits, [desktop.DesktopTab.account]);
      await tester.enterText(find.byType(TextField), 'unfinished form');
      await tester.tap(find.text('Guest'));
      await tester.pumpAndSettle();
      expect(find.text('unfinished form'), findsNothing);
      await tester.enterText(find.byType(TextField), 'guest only');
      await tester.tap(find.text('App blocking'));
      await tester.pumpAndSettle();
      expect(find.text('Block on this PC'), findsOneWidget);
      expect(reads, 1);
      await tester.tap(find.text('Account'));
      await tester.pumpAndSettle();
      expect(find.text('unfinished form'), findsOneWidget);
      expect(find.text('guest only'), findsNothing);
      await tester.tap(find.text('App blocking'));
      await tester.pumpAndSettle();
      expect(reads, 2);
      expect(visits, desktop.DesktopTab.values);
    },
  );

  testWidgets('narrow desktop keeps every tab reachable by name', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 480);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      desktop.WindowsShell(
        initial: desktop.DesktopTab.account,
        buildPane: (tab) => Text('pane ${tab.name}'),
      ),
    );
    for (final item in desktop.DesktopTab.values) {
      await tester.tap(find.byTooltip(item.label));
      await tester.pumpAndSettle();
      expect(find.text('pane ${item.name}'), findsOneWidget);
    }
    expect(tester.takeException(), isNull);
  });

  test(
    'native client rejects changed origin, guest fallback or incorrect channel',
    () {
      final input = <String, String>{
        'APP_ENV': 'pilot',
        'USE_MOCK_DATA': 'false',
        'COACH_SURFACE_ENABLED': 'true',
        'APP_PUBLIC_ORIGIN': 'https://my-life-graph.vercel.app',
        'AI_SERVICE_BASE_URL': 'https://mylifegraph.duckdns.org',
        'SUPABASE_URL': 'https://oscrunlndfrecjilojja.supabase.co',
        'PILOT_PARTICIPATION_REQUIRED': 'false',
        'APP_RELEASE_TAG': 'windows-v0.1.0',
        'SUPABASE_PUBLISHABLE_KEY': 'test-only',
        'STAGING_SUPABASE_PROJECT_REF': 'a' * 20,
        'PILOT_SUPABASE_PROJECT_REF': 'oscrunlndfrecjilojja',
        'PILOT_CONTACT_EMAIL': 'person@example.test',
        'TURNSTILE_SITE_KEY': 'synthetic',
        'APP_BUILD_SHA': 'a' * 40,
      };
      final config = desktop.windowsAccountConfig(input);
      expect(config.useMockData, isFalse);
      expect(config.isHostedEnvironment, isTrue);
      for (final key in [
        'APP_ENV',
        'APP_PUBLIC_ORIGIN',
        'AI_SERVICE_BASE_URL',
        'SUPABASE_URL',
        'APP_RELEASE_TAG',
        'USE_MOCK_DATA',
      ]) {
        expect(
          () => desktop.windowsAccountConfig({...input, key: 'unexpected'}),
          throwsFormatException,
        );
      }
    },
  );

  test(
    'Windows account restore leaves guest profile and check-ins alone',
    () async {
      SharedPreferences.setMockInitialValues({'auth_guest_active': true});
      final client = SupabaseClient(
        'https://project.invalid',
        'test-only',
        authOptions: const AuthClientOptions(autoRefreshToken: false),
        httpClient: MockClient((req) async {
          expect(req.url.path, '/rest/v1/profiles');
          expect(req.url.queryParameters['id'], 'eq.profile-id');
          return http.Response(
            jsonEncode([
              {
                'id': 'profile-id',
                'email': 'person@example.test',
                'display_name': 'Synced',
                'role': 'user',
                'timezone': 'UTC',
                'auth_provider': 'email',
              },
            ]),
            200,
            request: req,
            headers: {'content-type': 'application/json'},
          );
        }),
      );
      addTearDown(client.dispose);
      var imported = false;
      final repo = AuthRepository(
        client,
        useMockData: false,
        isHostedEnvironment: true,
        guestCheckInMigrator: (_) async {
          imported = true;
        },
      );
      expect(await repo.currentSession(), isNull);
      await client.auth.recoverSession(
        jsonEncode({
          'access_token': 'synthetic',
          'refresh_token': 'synthetic',
          'token_type': 'bearer',
          'expires_in': 3600,
          'expires_at':
              DateTime.now()
                  .add(const Duration(hours: 1))
                  .millisecondsSinceEpoch ~/
              1000,
          'user': {
            'id': 'profile-id',
            'email': 'person@example.test',
            'aud': 'authenticated',
            'app_metadata': {'provider': 'email'},
            'user_metadata': {},
            'created_at': '2026-10-01T00:00:00Z',
          },
        }),
      );
      expect((await repo.currentSession())?.profile.name, 'Synced');
      expect(imported, isFalse);
      expect(
        (await SharedPreferences.getInstance()).getBool('auth_guest_active'),
        isTrue,
      );
    },
    skip: !const bool.fromEnvironment('MYLIFEGRAPH_WINDOWS'),
  );
}
