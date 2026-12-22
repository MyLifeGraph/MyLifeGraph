import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_life_graph/composition/auth_providers.dart';
import 'package:my_life_graph/core/capabilities/app_surface_capabilities.dart';
import 'package:my_life_graph/core/config/app_config.dart';
import 'package:my_life_graph/features/auth/domain/app_session.dart';
import 'package:my_life_graph/features/settings/presentation/pages/settings_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _SignedIn extends AuthController {
  _SignedIn() : super(null);
  void signIn(AppSession session) => state = AsyncData(session);
}

void main() {
  testWidgets(
    'pilot account can find Website and open it without sharing identity',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final session = AppSession.authenticated(
        const AppProfile(
          id: 'account-id',
          email: 'student@example.test',
          name: 'Test Student',
          timezone: 'Europe/Berlin',
          role: AppRole.user,
          onboardingDone: true,
          authProvider: 'email',
        ),
      );
      final auth = _SignedIn();
      await auth.refresh();
      auth.signIn(session);
      const channel = MethodChannel('plugins.flutter.io/url_launcher');
      final messenger = tester.binding.defaultBinaryMessenger;
      final calls = <MethodCall>[];
      messenger.setMockMethodCallHandler(channel, (call) async {
        calls.add(call);
        return true;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authControllerProvider.overrideWith((_) => auth),
            appConfigProvider.overrideWithValue(
              const AppConfig(
                environment: 'pilot',
                supabaseUrl: '',
                aiServiceBaseUrl: '',
                useMockData: false,
              ),
            ),
            appSurfaceCapabilitiesProvider.overrideWithValue(
              AppSurfaceCapabilities.forSession(
                session: session,
                useMockData: false,
                hasSupabaseClient: true,
              ),
            ),
          ],
          child: const MaterialApp(home: Scaffold(body: SettingsPage())),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Test Student'), findsOneWidget);
      await tester.enterText(
        find.byKey(const ValueKey('settings-search')),
        'webseite',
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Website'));
      await tester.pumpAndSettle();
      final entry = find.byKey(const ValueKey('product-website-setting-entry'));
      await tester.ensureVisible(entry);
      expect(calls, isEmpty);
      await tester.tap(entry);
      await tester.pumpAndSettle();
      expect(calls.single.method, 'launch');
      expect(
        calls.single.arguments['url'],
        'https://mylifegraph-website.vercel.app/',
      );
      expect(calls.single.arguments['useWebView'], isFalse);
      expect(calls.single.arguments['headers'], isEmpty);
      expect(entry, findsOneWidget);
    },
  );
}
