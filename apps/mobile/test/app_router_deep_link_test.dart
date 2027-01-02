import 'dart:async';
import 'dart:ui' show Size;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:my_life_graph/app.dart';
import 'package:my_life_graph/composition/dashboard_providers.dart';
import 'package:my_life_graph/composition/projection_refresh_providers.dart';
import 'package:my_life_graph/features/dashboard/presentation/pages/dashboard_page.dart';
import 'package:my_life_graph/features/insights/presentation/pages/insights_page.dart';
import 'package:my_life_graph/core/supabase/supabase_providers.dart';
import 'package:my_life_graph/core/config/app_config.dart';
import 'package:my_life_graph/core/navigation/app_router.dart';
import 'package:my_life_graph/core/navigation/app_routes.dart';
import 'package:my_life_graph/features/auth/data/auth_repository.dart';
import 'package:my_life_graph/features/auth/domain/app_session.dart';
import 'package:my_life_graph/composition/auth_providers.dart';
import 'package:my_life_graph/features/insights/presentation/providers/insights_providers.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets(
    'a direct Today to Planner tab jump skips Insights reads until visited',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      SharedPreferences.setMockInitialValues({'app_theme_mode': 'liquidGlass'});
      final repository = _DelayedAuthRepository(
        Future.value(AppSession.guest(_guestProfile)),
      );
      var insightsReads = 0;
      var todayReads = 0;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appConfigProvider.overrideWithValue(_testConfig),
            authRepositoryProvider.overrideWithValue(repository),
            dashboardSnapshotProvider.overrideWith((ref) {
              todayReads++;
              return ref.watch(dashboardRepositoryProvider).getSnapshot();
            }),
            insightsProvider.overrideWith((ref) async {
              insightsReads++;
              return const [];
            }),
          ],
          child: const PersonalOptimizationApp(),
        ),
      );
      await tester.pumpAndSettle();
      final router = ProviderScope.containerOf(
        tester.element(find.byType(PersonalOptimizationApp)),
      ).read(appRouterProvider);
      router.go(AppRoutes.dashboard);
      await tester.pumpAndSettle();
      for (final target in [
        AppRoutes.planner,
        AppRoutes.dashboard,
        AppRoutes.planner,
      ]) {
        router.go(target);
        await tester.pumpAndSettle(const Duration(milliseconds: 16));
        expect(router.routeInformationProvider.value.uri.path, target);
        expect(insightsReads, 0);
      }
      router.go(AppRoutes.insights);
      await tester.pump();
      expect(find.byType(InsightsPage), findsNothing);
      expect(insightsReads, 1);
      await tester.pumpAndSettle(const Duration(milliseconds: 16));
      expect(insightsReads, 1);
      expect(find.text('Overview'), findsWidgets);
      final beforeReturn = todayReads;
      router.go(AppRoutes.dashboard);
      await tester.pump();
      expect(find.byType(DashboardPage), findsNothing);
      expect(todayReads, beforeReturn + 1);
      await tester.pumpAndSettle(const Duration(milliseconds: 16));
      expect(todayReads, beforeReturn + 1);
      expect(find.byType(DashboardPage), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('foreign changes invalidate previews while tabs are unmounted', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appConfigProvider.overrideWithValue(_testConfig),
          authRepositoryProvider.overrideWithValue(
            _DelayedAuthRepository(
              Future.value(AppSession.guest(_guestProfile)),
            ),
          ),
        ],
        child: const PersonalOptimizationApp(),
      ),
    );
    await tester.pumpAndSettle();
    final container = ProviderScope.containerOf(
      tester.element(find.byType(PersonalOptimizationApp)),
    );
    final router = container.read(appRouterProvider);
    router.go(AppRoutes.insights);
    await tester.pumpAndSettle();
    expect(find.byType(DashboardPage), findsNothing);
    final today = container.read(todayTabPreviewProvider);
    final planner = container.read(plannerTabPreviewProvider);
    expect(today.current, isNotNull);
    final coordinator = container.read(projectionRefreshCoordinatorProvider);
    await coordinator.plannerChanged();
    await tester.pumpAndSettle();
    expect(container.read(todayTabPreviewProvider).current, isNull);
    expect(container.read(plannerTabPreviewProvider), same(planner));
    await coordinator.setupChanged();
    await tester.pumpAndSettle();
    expect(container.read(plannerTabPreviewProvider), isNot(same(planner)));
    expect(container.exists(dashboardSnapshotProvider), isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'root pager keeps imperative Planner push and Settings back intact',
    (tester) async {
      final repository = _DelayedAuthRepository(
        Future.value(AppSession.guest(_guestProfile)),
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appConfigProvider.overrideWithValue(_testConfig),
            authRepositoryProvider.overrideWithValue(repository),
          ],
          child: const PersonalOptimizationApp(),
        ),
      );
      await tester.pumpAndSettle();
      final router = ProviderScope.containerOf(
        tester.element(find.byType(PersonalOptimizationApp)),
      ).read(appRouterProvider);
      router.go(AppRoutes.dashboard);
      await tester.pumpAndSettle();
      await tester.dragFrom(const Offset(350, 160), const Offset(-220, 0));
      await tester.pumpAndSettle();
      expect(
        router.routeInformationProvider.value.uri.path,
        AppRoutes.insights,
      );
      router.go(AppRoutes.dashboard);
      await tester.pumpAndSettle();
      router.push(AppRoutes.planner);
      await tester.pumpAndSettle();
      expect(router.canPop(), isTrue);
      expect(tester.takeException(), isNull);
      router.pop();
      await tester.pumpAndSettle();
      expect(
        router.routeInformationProvider.value.uri.path,
        AppRoutes.dashboard,
      );
      router.go(AppRoutes.planner);
      await tester.pumpAndSettle();
      router.push(AppRoutes.settings);
      await tester.pumpAndSettle();
      router.pop();
      await tester.pumpAndSettle();
      expect(router.routeInformationProvider.value.uri.path, AppRoutes.planner);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'optional hosted confirmation is reachable without gating product routes',
    (tester) async {
      const profile = AppProfile(
        id: 'pilot-user',
        email: 'person@example.test',
        name: 'Pilot User',
        timezone: 'UTC',
        role: AppRole.user,
        onboardingDone: true,
        authProvider: 'email',
      );
      final repository = _DelayedAuthRepository(
        Future.value(AppSession.authenticated(profile)),
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appConfigProvider.overrideWithValue(
              const AppConfig(
                environment: 'pilot',
                supabaseUrl: 'https://abcdefghijklmnopqrst.supabase.co',
                supabasePublishableKey: 'sb_publishable_test',
                pilotSupabaseProjectRef: 'abcdefghijklmnopqrst',
                stagingSupabaseProjectRef: 'zyxwvutsrqponmlkjihg',
                aiServiceBaseUrl: 'https://api.example.test',
                useMockData: false,
                pilotParticipationRequired: false,
                pilotContactEmail: 'contact@example.test',
              ),
            ),
            authRepositoryProvider.overrideWithValue(repository),
            supabaseClientProvider.overrideWithValue(null),
          ],
          child: const PersonalOptimizationApp(),
        ),
      );
      await tester.pumpAndSettle();
      final container = ProviderScope.containerOf(
        tester.element(find.byType(PersonalOptimizationApp)),
      );
      final router = container.read(appRouterProvider);
      router.go(AppRoutes.calendarIntegration);
      await tester.pumpAndSettle();
      expect(
        router.routeInformationProvider.value.uri.path,
        AppRoutes.calendarIntegration,
      );
      router.go(AppRoutes.pilotParticipation);
      await tester.pumpAndSettle();
      expect(
        router.routeInformationProvider.value.uri.path,
        AppRoutes.pilotParticipation,
      );
      expect(
        find.text('Optional. You can use the app without this confirmation.'),
        findsOneWidget,
      );
      router.go(AppRoutes.calendarIntegration);
      await tester.pumpAndSettle();
      expect(
        router.routeInformationProvider.value.uri.path,
        AppRoutes.calendarIntegration,
      );
    },
  );

  testWidgets('startup hides both sign-in and private tabs until verified', (
    tester,
  ) async {
    final pending = Completer<AppSession?>();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appConfigProvider.overrideWithValue(_testConfig),
          authRepositoryProvider.overrideWithValue(
            _DelayedAuthRepository(pending.future),
          ),
        ],
        child: const PersonalOptimizationApp(),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Continue with Google'), findsNothing);
    expect(find.text('Today'), findsNothing);
    pending.complete(null);
    await tester.pumpAndSettle();
    expect(find.text('Continue with Google'), findsOneWidget);
    expect(find.text('Today'), findsNothing);
  });

  testWidgets('deep link survives asynchronous guest session restoration', (
    tester,
  ) async {
    final restoredSession = Completer<AppSession?>();
    final repository = _DelayedAuthRepository(restoredSession.future);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appConfigProvider.overrideWithValue(_testConfig),
          authRepositoryProvider.overrideWithValue(repository),
        ],
        child: const PersonalOptimizationApp(),
      ),
    );
    await tester.pump();

    final container = ProviderScope.containerOf(
      tester.element(find.byType(PersonalOptimizationApp)),
    );
    final router = container.read(appRouterProvider);
    expect(GoRouter.optionURLReflectsImperativeAPIs, isTrue);
    final visitedLocations = <Uri>[];
    void recordLocation() {
      visitedLocations.add(router.routeInformationProvider.value.uri);
    }

    router.routeInformationProvider.addListener(recordLocation);
    addTearDown(
      () => router.routeInformationProvider.removeListener(recordLocation),
    );
    router.go(AppRoutes.calendarIntegration);
    await tester.pump();

    expect(router.routeInformationProvider.value.uri.path, AppRoutes.auth);
    expect(
      router.routeInformationProvider.value.uri.queryParameters['continue'],
      AppRoutes.calendarIntegration,
    );

    restoredSession.complete(AppSession.guest(_guestProfile));
    await tester.pumpAndSettle();

    expect(
      router.routeInformationProvider.value.uri.path,
      AppRoutes.calendarIntegration,
      reason: visitedLocations.toString(),
    );
    expect(
      find.text('Calendar import unavailable in local demo'),
      findsOneWidget,
    );
  });

  testWidgets('post-auth continuation rejects an external URL', (tester) async {
    final repository = _DelayedAuthRepository(
      Future.value(AppSession.guest(_guestProfile)),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appConfigProvider.overrideWithValue(_testConfig),
          authRepositoryProvider.overrideWithValue(repository),
        ],
        child: const PersonalOptimizationApp(),
      ),
    );
    await tester.pumpAndSettle();

    final container = ProviderScope.containerOf(
      tester.element(find.byType(PersonalOptimizationApp)),
    );
    final router = container.read(appRouterProvider);
    router.go(
      Uri(
        path: AppRoutes.auth,
        queryParameters: const {'continue': 'https://example.test/account'},
      ).toString(),
    );
    await tester.pumpAndSettle();

    expect(router.routeInformationProvider.value.uri.path, AppRoutes.dashboard);
  });

  testWidgets('Exam balance deep link keeps its owner-scoped balance id', (
    tester,
  ) async {
    final repository = _DelayedAuthRepository(
      Future.value(AppSession.guest(_guestProfile)),
    );
    const balanceId = '92000000-0000-4000-8000-000000000001';

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appConfigProvider.overrideWithValue(_testConfig),
          authRepositoryProvider.overrideWithValue(repository),
        ],
        child: const PersonalOptimizationApp(),
      ),
    );
    await tester.pumpAndSettle();

    final container = ProviderScope.containerOf(
      tester.element(find.byType(PersonalOptimizationApp)),
    );
    final router = container.read(appRouterProvider);
    router.go(
      Uri(
        path: AppRoutes.preparationPlans,
        queryParameters: const {'balance_id': balanceId},
      ).toString(),
    );
    await tester.pumpAndSettle();

    expect(
      router.routeInformationProvider.value.uri.queryParameters['balance_id'],
      balanceId,
    );
    expect(find.text('Synced preparation plans unavailable'), findsOneWidget);
  });
}

const _testConfig = AppConfig(
  environment: 'test',
  supabaseUrl: '',
  supabaseAnonKey: '',
  aiServiceBaseUrl: 'http://localhost:8000',
  useMockData: true,
);

const _guestProfile = AppProfile(
  id: 'local_guest',
  email: 'guest@personal-coach.local',
  name: 'Deep Link Guest',
  timezone: localDeviceTimezoneMarker,
  role: AppRole.guest,
  onboardingDone: true,
  authProvider: 'guest',
);

class _DelayedAuthRepository extends AuthRepository {
  _DelayedAuthRepository(this.session)
    : super(
        SupabaseClient(
          'http://localhost:54321',
          'test-anon-key',
          authOptions: const AuthClientOptions(autoRefreshToken: false),
        ),
        useMockData: true,
      );

  final Future<AppSession?> session;

  @override
  Stream<AuthState> get authStateChanges => const Stream.empty();

  @override
  Future<AppSession?> currentSession() => session;
}
