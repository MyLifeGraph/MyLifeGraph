import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:my_life_graph/core/navigation/app_routes.dart';
import 'package:my_life_graph/core/theme/app_theme.dart';
import 'package:my_life_graph/core/errors/app_exception.dart';
import 'package:my_life_graph/core/network/api_failure.dart';
import 'package:my_life_graph/features/auth/data/intake_setup_repository.dart';
import 'package:my_life_graph/features/auth/domain/app_session.dart';
import 'package:my_life_graph/features/auth/domain/intake_response.dart';
import 'package:my_life_graph/features/auth/presentation/pages/onboarding_page.dart';
import 'package:my_life_graph/features/auth/presentation/providers/setup_providers.dart';
import 'support/ui_catalog_capture.dart';

void main() {
  testWidgets(
    'editing setup keeps required and optional cards with a compact introduction',
    (tester) async {
      await loadCatalogFonts();
      final router = GoRouter(
        initialLocation: AppRoutes.onboarding,
        routes: [
          GoRoute(
            path: AppRoutes.onboarding,
            builder: (_, _) => const OnboardingPage(editing: true),
          ),
          GoRoute(
            path: AppRoutes.settings,
            builder: (_, _) =>
                const Scaffold(body: Text('Settings destination')),
          ),
        ],
      );
      addTearDown(router.dispose);
      tester.view.physicalSize = const Size(390, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final gateway = _FakeSetupGateway(
        fetched: const IntakeSetupReadState.empty(),
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            setupControllerProvider.overrideWith(
              (ref) => SetupController(
                repository: gateway,
                session: _guestSession(onboardingDone: true),
                onApplied: (_) {},
              ),
            ),
          ],
          child: MaterialApp.router(
            theme: AppTheme.liquidGlass,
            debugShowCheckedModeBanner: false,
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Your routine and study preferences.'), findsOneWidget);
      expect(find.text('Review your setup'), findsNothing);
      expect(find.byTooltip('Back to Settings'), findsOneWidget);
      expect(find.text('1 of 3'), findsNothing);
      expect(
        tester.getTopLeft(find.text('Optional setup')).dy,
        lessThan(
          tester
              .getTopLeft(find.byKey(const ValueKey('setup-display-name')))
              .dy,
        ),
      );
      if (captureUiCatalog) {
        tester.view.physicalSize = const Size(1280, 900);
        await captureCatalog(tester, 'setup-editing-wide');
        tester.view.physicalSize = const Size(390, 1000);
        await tester.pumpAndSettle();
      }
      expect(find.text('Required setup'), findsOneWidget);
      expect(find.text('Optional setup'), findsOneWidget);
      if (captureUiCatalog) await captureCatalog(tester, 'setup-editing');
      for (final label in [
        'Routines',
        'Focus setup',
        'Semester planning',
        'Fixed commitments',
      ]) {
        await tester.ensureVisible(find.text(label));
        await tester.pumpAndSettle();
        await tester.tap(find.text(label));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tester.ensureVisible(find.text(label));
        await tester.pumpAndSettle();
        await tester.tap(find.text(label));
        await tester.pumpAndSettle();
      }
      final back = find.byTooltip('Back to Settings');
      await tester.ensureVisible(back);
      await tester.tap(back);
      await tester.pumpAndSettle();
      expect(find.text('Settings destination'), findsOneWidget);
      expect(gateway.requests, isEmpty);
    },
  );
  for (final (width, scale) in [(390.0, 1.0), (1280.0, 1.0), (320.0, 2.0)]) {
    testWidgets('Setup reference layout at $width and text scale $scale', (
      tester,
    ) async {
      tester.view.physicalSize = Size(width, 1400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await (FontLoader('InstrumentSans')
            ..addFont(
              rootBundle.load('assets/fonts/InstrumentSans-Regular.ttf'),
            )
            ..addFont(
              rootBundle.load('assets/fonts/InstrumentSans-SemiBold.ttf'),
            )
            ..addFont(rootBundle.load('assets/fonts/InstrumentSans-Bold.ttf')))
          .load();
      await (FontLoader('packages/phosphor_flutter/PhosphorRegular')..addFont(
            rootBundle.load('packages/phosphor_flutter/lib/fonts/Phosphor.ttf'),
          ))
          .load();
      await (FontLoader(
        'MaterialIcons',
      )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
      final gateway = _FakeSetupGateway(
        fetched: const IntakeSetupReadState.empty(),
      );
      late SetupController controller;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            setupControllerProvider.overrideWith((ref) {
              return controller = SetupController(
                repository: gateway,
                session: _guestSession(onboardingDone: false),
                onApplied: (_) {},
              );
            }),
          ],
          child: MaterialApp(
            theme: AppTheme.dark,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: TextScaler.linear(scale)),
              child: child!,
            ),
            home: const RepaintBoundary(
              key: ValueKey('setup-preview'),
              child: OnboardingPage(editing: true),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(Stepper), findsNothing);
      expect(find.text('Required setup'), findsOneWidget);
      expect(find.text('Optional setup'), findsOneWidget);
      expect(controller.state.draft!.weekdayShape, isNull);
      expect(controller.state.draft!.bestEnergyWindow, isNull);
      expect(tester.takeException(), isNull);
      if (const bool.fromEnvironment('SETUP_PREVIEW')) {
        await expectLater(
          find.byKey(const ValueKey('setup-preview')),
          matchesGoldenFile('../../../.tools/setup-${width.toInt()}.png'),
        );
      }
      await tester.enterText(
        find.byKey(const ValueKey('setup-display-name')),
        'My name',
      );
      expect(controller.state.draft!.displayName, 'My name');
      await tester.ensureVisible(find.text('Focus setup'));
      await tester.tap(find.text('Focus setup'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('study-focus-enabled')), findsOneWidget);
      await tester.ensureVisible(
        find.byKey(const ValueKey('study-focus-enabled')),
      );
      await tester.tap(find.byKey(const ValueKey('study-focus-enabled')));
      await tester.pumpAndSettle();
      final originalItems =
          controller.state.draft!.studySetup!.focusRhythm!.preparationItems;
      expect(originalItems, hasLength(5));
      expect(tester.takeException(), isNull);
      await tester.ensureVisible(
        find.byKey(const ValueKey('study-focus-minutes')),
      );
      if (const bool.fromEnvironment('SETUP_PREVIEW')) {
        await expectLater(
          find.byKey(const ValueKey('setup-preview')),
          matchesGoldenFile('../../../.tools/setup-focus-${width.toInt()}.png'),
        );
      }
      final activeItem = find.byKey(
        ValueKey('study-ritual-active-${originalItems.first.key}'),
      );
      await tester.ensureVisible(activeItem);
      await tester.tap(activeItem);
      await tester.pumpAndSettle();
      expect(
        controller
            .state
            .draft!
            .studySetup!
            .focusRhythm!
            .preparationItems
            .first
            .active,
        isFalse,
      );
      Finder action(int index, String name) => find.byKey(
        ValueKey('study-ritual-$name-${originalItems[index].key}'),
      );
      expect(tester.widget<IconButton>(action(0, 'Move up')).onPressed, isNull);
      expect(
        tester.widget<IconButton>(action(4, 'Move down')).onPressed,
        isNull,
      );
      final label = find.byKey(
        ValueKey('study-ritual-${originalItems.first.key}'),
      );
      await tester.enterText(label, 'Fill water bottle');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      final move = action(0, 'Move down');
      final next = action(1, 'Move up');
      await tester.ensureVisible(move);
      await tester.pumpAndSettle();
      final from = tester.getCenter(move).dy;
      final to = tester.getCenter(next).dy;
      await tester.tap(move);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.getCenter(move).dy, inExclusiveRange(from, to));
      expect(tester.getCenter(next).dy, inExclusiveRange(from, to));
      await tester.pumpAndSettle();
      final updated =
          controller.state.draft!.studySetup!.focusRhythm!.preparationItems;
      expect(updated[1].key, originalItems.first.key);
      expect(updated[1].label, 'Fill water bottle');
      expect(updated[1].active, isFalse);
      expect(tester.getCenter(next).dy, lessThan(tester.getCenter(move).dy));
      final dispatcher = tester.binding.platformDispatcher;
      addTearDown(dispatcher.clearAccessibilityFeaturesTestValue);
      dispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      await tester.pumpAndSettle();
      await tester.ensureVisible(action(0, 'Move up'));
      await tester.tap(action(0, 'Move up'));
      await tester.pump();
      expect(tester.getCenter(move).dy, lessThan(tester.getCenter(next).dy));
      dispatcher.clearAccessibilityFeaturesTestValue();
      await tester.pumpAndSettle();
      expect(
        controller
            .state
            .draft!
            .studySetup!
            .focusRhythm!
            .preparationItems
            .first
            .key,
        originalItems.first.key,
      );
      final remove = action(1, 'Remove preparation item');
      await tester.ensureVisible(remove);
      await tester.tap(remove);
      await tester.pumpAndSettle();
      expect(
        controller.state.draft!.studySetup!.focusRhythm!.preparationItems,
        hasLength(4),
      );
      await tester.ensureVisible(find.text('Focus setup'));
      await tester.tap(find.text('Focus setup'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Routines'));
      await tester.tap(find.text('Routines'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Add routine candidate'));
      await tester.tap(find.text('Add routine candidate'));
      await tester.pumpAndSettle();
      final routineKey = controller.state.draft!.routines.single.key;
      final routineTitle = find.byKey(ValueKey('routine-title-$routineKey'));
      await tester.ensureVisible(routineTitle);
      await tester.enterText(routineTitle, 'Read after breakfast');
      expect(
        controller.state.draft!.routines.single.title,
        'Read after breakfast',
      );
      await _previewSetupSection(tester, routineTitle, 'routines', width);
      await tester.ensureVisible(find.text('Routines'));
      await tester.tap(find.text('Routines'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Semester planning'));
      await tester.tap(find.text('Semester planning'));
      await tester.pumpAndSettle();
      final semesterToggle = find.byKey(
        const ValueKey('study-semester-enabled'),
      );
      await tester.ensureVisible(semesterToggle);
      await tester.tap(semesterToggle);
      await tester.pumpAndSettle();
      final semesterName = find.byKey(
        const ValueKey('study-current-semester-name'),
      );
      await tester.ensureVisible(semesterName);
      await tester.enterText(semesterName, 'Autumn semester');
      await _previewSetupSection(tester, semesterName, 'semester', width);
      await tester.ensureVisible(find.text('Semester planning'));
      await tester.tap(find.text('Semester planning'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Fixed commitments'));
      await tester.tap(find.text('Fixed commitments'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Add fixed commitment'));
      await tester.tap(find.text('Add fixed commitment'));
      await tester.pumpAndSettle();
      final commitmentKey = controller.state.draft!.fixedCommitments.single.key;
      final commitmentTitle = find.byKey(
        ValueKey('commitment-title-$commitmentKey'),
      );
      await tester.ensureVisible(commitmentTitle);
      await tester.enterText(commitmentTitle, 'Algorithms lecture');
      await tester.pumpAndSettle();
      await _previewSetupSection(tester, commitmentTitle, 'commitments', width);
      final duplicate = find.byKey(
        ValueKey('commitment-duplicate-$commitmentKey'),
      );
      await tester.ensureVisible(duplicate);
      await tester.tap(duplicate);
      await tester.pumpAndSettle();
      expect(controller.state.draft!.fixedCommitments, hasLength(2));
      await tester.ensureVisible(find.byTooltip('Remove from setup').last);
      await tester.tap(find.byTooltip('Remove from setup').last);
      await tester.pumpAndSettle();
      expect(
        controller.state.draft!.fixedCommitments.single.title,
        'Algorithms lecture',
      );
      await tester.ensureVisible(find.text('Save setup'));
      expect(tester.takeException(), isNull);
      expect(gateway.requests, isEmpty);
    });
  }

  test('only first-time authenticated UTC setup requires confirmation', () {
    final utcAccount = AppSession.authenticated(
      const AppProfile(
        id: 'account',
        email: 'student@example.test',
        name: 'Student',
        timezone: 'UTC',
        role: AppRole.user,
        onboardingDone: false,
        authProvider: 'email',
      ),
    );
    final berlinAccount = AppSession.authenticated(
      utcAccount.profile.copyWith(timezone: 'Europe/Berlin'),
    );
    final utcGuest = AppSession.guest(
      utcAccount.profile.copyWith(role: AppRole.guest),
    );

    expect(
      shouldConfirmInitialUtcTimezone(editing: false, session: utcAccount),
      isTrue,
    );
    expect(
      shouldConfirmInitialUtcTimezone(editing: false, session: berlinAccount),
      isFalse,
    );
    expect(
      shouldConfirmInitialUtcTimezone(editing: false, session: utcGuest),
      isFalse,
    );
    expect(
      shouldConfirmInitialUtcTimezone(editing: true, session: utcAccount),
      isFalse,
    );
  });

  test('server failures remain exact-retry locked', () {
    expect(
      setupSaveRequiresExactRetry(
        _apiError(ApiFailureKind.response, statusCode: 503),
      ),
      isTrue,
    );
  });

  testWidgets('first run keeps entries separate and flags unfinished details', (
    tester,
  ) async {
    final gateway = _FakeSetupGateway(
      fetched: const IntakeSetupReadState.empty(),
    );
    late SetupController controller;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          setupControllerProvider.overrideWith(
            (ref) => controller = SetupController(
              repository: gateway,
              session: _guestSession(onboardingDone: false),
              onApplied: (_) {},
            ),
          ),
        ],
        child: const MaterialApp(home: OnboardingPage()),
      ),
    );
    await tester.pumpAndSettle();
    Future<void> tap(Finder f) async {
      await tester.ensureVisible(f);
      await tester.pumpAndSettle();
      await tester.tap(f);
      await tester.pumpAndSettle();
    }

    await _walkToReview(tester);
    await tap(find.text('Routines'));
    for (final title in ['Read', 'Walk', 'Run', 'Swim', 'Draw']) {
      await tap(find.text('Add routine candidate'));
      expect(
        find.widgetWithText(TextFormField, 'Routine name'),
        findsOneWidget,
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Routine name'),
        title,
      );
      await tester.pumpAndSettle();
    }
    await tap(find.text('Walk'));
    expect(find.widgetWithText(TextFormField, 'Walk'), findsOneWidget);
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Routine name'),
      'Hike',
    );
    await tester.pumpAndSettle();
    await tap(find.text('Draw'));
    await tap(find.byTooltip('Remove from setup'));
    expect(controller.state.draft!.routines.map((r) => r.title), [
      'Read',
      'Hike',
      'Run',
      'Swim',
    ]);
    await tap(find.text('Done'));
    expect(find.text('Needs review'), findsNothing);
    await tap(find.text('Semester planning'));
    await tap(find.byKey(const ValueKey('study-semester-enabled')));
    await tap(find.text('Done'));
    expect(find.text('Needs review'), findsOneWidget);
    await tap(find.text('Routines'));
    expect(find.text('Hike'), findsOneWidget);
    expect(gateway.requests, isEmpty);
  });

  testWidgets('first authenticated UTC save requires an explicit choice', (
    tester,
  ) async {
    final gateway = _FakeSetupGateway(
      fetched: const IntakeSetupReadState.empty(),
    );
    late SetupController controller;
    final router = GoRouter(
      initialLocation: AppRoutes.onboarding,
      routes: [
        GoRoute(
          path: AppRoutes.onboarding,
          builder: (_, __) => const OnboardingPage(),
        ),
        GoRoute(
          path: AppRoutes.dashboard,
          builder: (_, __) =>
              const Scaffold(body: Text('Dashboard destination')),
        ),
        GoRoute(
          path: AppRoutes.settings,
          builder: (_, __) =>
              const Scaffold(body: Text('Settings destination')),
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          setupControllerProvider.overrideWith((ref) {
            controller = SetupController(
              repository: gateway,
              session: _authenticatedUtcSession(),
              onApplied: (_) {},
            );
            return controller;
          }),
        ],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();
    await _walkToReview(tester);
    expect(controller.state.draft!.bestEnergyWindow, 'morning');
    await tester.scrollUntilVisible(
      find.text('Start with Today'),
      500,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Start with Today'));
    await tester.pumpAndSettle();

    expect(find.text('Confirm account timezone'), findsOneWidget);
    expect(find.textContaining('currently uses UTC'), findsOneWidget);
    expect(find.text('Dashboard destination'), findsNothing);

    await tester.tap(find.text('Keep UTC'));
    await tester.pumpAndSettle();
    expect(find.text('Dashboard destination'), findsOneWidget);
  });

  test('client validation error does not freeze the editable draft', () async {
    final gateway = _FakeSetupGateway(
      fetched: const IntakeSetupReadState.empty(),
    );
    final controller = SetupController(
      repository: gateway,
      session: _guestSession(onboardingDone: false),
      onApplied: (_) {},
    );
    addTearDown(controller.dispose);
    await _settleController();

    expect(await controller.save(), isFalse);
    expect(controller.state.retryLocked, isFalse);
    controller.updateDraft(_requiredDraft());
    expect(controller.state.draft?.hasRequiredAnswers, isTrue);
    expect(gateway.requests, isEmpty);
  });

  test('failed save retains draft and request id for an exact retry', () async {
    final gateway = _FakeSetupGateway(
      fetched: const IntakeSetupReadState.empty(),
      saveErrors: [_apiError(ApiFailureKind.timeout)],
    );
    IntakeResponseDraft? applied;
    final controller = SetupController(
      repository: gateway,
      session: _guestSession(onboardingDone: false),
      onApplied: (responses) => applied = responses,
    );
    addTearDown(controller.dispose);
    await _settleController();
    final requestId = controller.state.requestId;
    final draft = _requiredDraft().copyWith(
      displayName: 'Keep this exact name',
    );
    controller.updateDraft(draft);

    expect(await controller.save(), isFalse);
    expect(controller.state.requestId, requestId);
    expect(controller.state.draft?.displayName, 'Keep this exact name');
    expect(controller.state.saveError, isNotNull);
    expect(controller.state.retryLocked, isTrue);
    controller.updateDraft(
      draft.copyWith(displayName: 'A changed payload must be ignored'),
    );
    expect(controller.state.draft?.displayName, 'Keep this exact name');

    expect(await controller.save(), isTrue);
    expect(gateway.requests, hasLength(2));
    expect(gateway.requests[0].requestId, gateway.requests[1].requestId);
    expect(gateway.requests[0].baseRevision, 0);
    expect(gateway.requests[1].baseRevision, 0);
    expect(gateway.requests[1].toJson(), gateway.requests[0].toJson());
    expect(applied?.displayName, 'Keep this exact name');
  });

  test('HTTP 422 keeps the draft editable for correction and retry', () async {
    final gateway = _FakeSetupGateway(
      fetched: const IntakeSetupReadState.empty(),
      saveErrors: [_apiError(ApiFailureKind.response, statusCode: 422)],
    );
    final controller = SetupController(
      repository: gateway,
      session: _guestSession(onboardingDone: false),
      onApplied: (_) {},
    );
    addTearDown(controller.dispose);
    await _settleController();
    final original = _requiredDraft().copyWith(displayName: 'Needs fixing');
    controller.updateDraft(original);

    expect(await controller.save(), isFalse);
    expect(controller.state.retryLocked, isFalse);
    expect(controller.state.reloadSuggested, isFalse);

    final corrected = original.copyWith(displayName: 'Corrected value');
    controller.updateDraft(corrected);
    expect(controller.state.draft?.displayName, 'Corrected value');
    expect(await controller.save(), isTrue);
    expect(gateway.requests, hasLength(2));
    expect(gateway.requests.first.responses.displayName, 'Needs fixing');
    expect(gateway.requests.last.responses.displayName, 'Corrected value');
  });

  test('HTTP 409 stays editable and prompts a reload', () async {
    final gateway = _FakeSetupGateway(
      fetched: const IntakeSetupReadState.empty(),
      saveErrors: [_apiError(ApiFailureKind.response, statusCode: 409)],
    );
    final controller = SetupController(
      repository: gateway,
      session: _guestSession(onboardingDone: false),
      onApplied: (_) {},
    );
    addTearDown(controller.dispose);
    await _settleController();
    final original = _requiredDraft().copyWith(displayName: 'Stale edit');
    controller.updateDraft(original);

    expect(await controller.save(), isFalse);
    expect(controller.state.retryLocked, isFalse);
    expect(controller.state.reloadSuggested, isTrue);

    controller.updateDraft(original.copyWith(displayName: 'Still editable'));
    expect(controller.state.draft?.displayName, 'Still editable');
    expect(controller.state.reloadSuggested, isTrue);
  });

  test(
    'malformed save result locks the submitted payload for exact retry',
    () async {
      final gateway = _FakeSetupGateway(
        fetched: const IntakeSetupReadState.empty(),
        saveResults: const [IntakeSetupReadState.empty()],
      );
      final controller = SetupController(
        repository: gateway,
        session: _guestSession(onboardingDone: false),
        onApplied: (_) {},
      );
      addTearDown(controller.dispose);
      await _settleController();
      final submitted = _requiredDraft().copyWith(displayName: 'Exact payload');
      controller.updateDraft(submitted);

      expect(await controller.save(), isFalse);
      expect(controller.state.retryLocked, isTrue);
      controller.updateDraft(submitted.copyWith(displayName: 'Ignored edit'));
      expect(controller.state.draft?.displayName, 'Exact payload');
    },
  );

  test(
    'pending setup locks edits and resumes exact request and base revision',
    () async {
      const pendingRequestId = '250028f2-9a68-425a-a7d3-3a65dcaa3be5';
      final pendingDraft = _requiredDraft().copyWith(
        displayName: 'Pending exact name',
      );
      final gateway = _FakeSetupGateway(
        fetched: IntakeSetupReadState(
          exists: true,
          revision: 4,
          baseRevision: 3,
          requestId: pendingRequestId,
          status: 'pending',
          intakeResponseId: null,
          snapshotId: null,
          completedAt: null,
          responses: pendingDraft,
          summary: const {},
        ),
      );
      final controller = SetupController(
        repository: gateway,
        session: _guestSession(onboardingDone: false),
        onApplied: (_) {},
      );
      addTearDown(controller.dispose);
      await _settleController();

      expect(controller.state.isPending, isTrue);
      expect(controller.state.requestId, pendingRequestId);
      controller.updateDraft(
        pendingDraft.copyWith(displayName: 'This edit must be ignored'),
      );
      expect(controller.state.draft?.displayName, 'Pending exact name');

      expect(await controller.save(), isTrue);
      expect(gateway.requests.single.requestId, pendingRequestId);
      expect(gateway.requests.single.baseRevision, 3);
      expect(
        gateway.requests.single.responses.displayName,
        'Pending exact name',
      );
    },
  );

  testWidgets('semester sections and extra commitment fields retain edits', (
    tester,
  ) async {
    final gateway = _FakeSetupGateway(
      fetched: const IntakeSetupReadState.empty(),
    );
    late SetupController controller;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          setupControllerProvider.overrideWith(
            (ref) => controller = SetupController(
              repository: gateway,
              session: _guestSession(onboardingDone: false),
              onApplied: (_) {},
            ),
          ),
        ],
        child: const MaterialApp(home: OnboardingPage()),
      ),
    );
    await tester.pumpAndSettle();
    Future<void> tap(Finder target) async {
      await tester.ensureVisible(target);
      await tester.pumpAndSettle();
      await tester.tap(target);
      await tester.pumpAndSettle();
    }

    await _walkToReview(tester);
    await tap(find.text('Semester planning'));
    await tap(find.byKey(const ValueKey('study-semester-enabled')));
    final current = find.byKey(const ValueKey('study-current-semester-name'));
    final next = find.byKey(const ValueKey('study-next-semester-name'));
    expect(next, findsNothing);
    await tester.enterText(current, 'Spring');
    await tap(find.text('Next semester'));
    expect(current, findsNothing);
    await tester.enterText(next, 'Autumn');
    await tap(find.text('Course selection window'));
    expect(next, findsNothing);
    await tap(find.byKey(const ValueKey('study-course-selection-completed')));
    await tap(find.text('Current semester'));
    expect(find.widgetWithText(TextFormField, 'Spring'), findsOneWidget);
    final planning = controller.state.draft!.studySetup!.semesterPlanning!;
    expect(planning.nextSemester.name, 'Autumn');
    expect(planning.nextSemester.courseSelectionCompleted, isTrue);
    await tap(find.text('Done'));
    await tap(find.text('Fixed commitments'));
    await tap(find.text('Add fixed commitment'));
    final id = controller.state.draft!.fixedCommitments.single.key;
    final location = find.byKey(ValueKey('commitment-location-$id'));
    final details = find.text('Location, dates & status');
    expect(location, findsNothing);
    await tap(details);
    await tester.enterText(location, 'Room A');
    await tap(details);
    expect(location, findsNothing);
    await tap(details);
    expect(find.widgetWithText(TextFormField, 'Room A'), findsOneWidget);
    expect(gateway.requests, isEmpty);
  });

  testWidgets(
    'Setup offers semester dates and duplicates a weekly block without calendar intent UI',
    (tester) async {
      tester.view.physicalSize = const Size(1000, 1800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      const commitmentKey = '69f90455-4c64-45d4-b45e-5ab89b72c5b6';
      final draft = _requiredDraft().copyWith(
        calendarConnectionIntent: 'interested',
        fixedCommitments: [
          IntakeCommitmentDraft(
            key: commitmentKey,
            title: 'Algorithms lecture',
            location: 'Room 4',
            weekday: 1,
            startsAt: '09:00',
            endsAt: '10:30',
            validFrom: DateTime.utc(2026, 10, 1),
            validUntil: DateTime.utc(2027, 2, 15),
          ),
        ],
      );
      final gateway = _FakeSetupGateway(
        fetched: IntakeSetupReadState(
          exists: true,
          revision: 1,
          baseRevision: 0,
          requestId: null,
          status: 'applied',
          intakeResponseId: 'intake',
          snapshotId: 'snapshot',
          completedAt: DateTime.utc(2026, 7, 10),
          responses: draft,
          summary: const {},
        ),
      );
      late SetupController controller;

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            setupControllerProvider.overrideWith((ref) {
              controller = SetupController(
                repository: gateway,
                session: _guestSession(onboardingDone: true),
                onApplied: (_) {},
              );
              return controller;
            }),
          ],
          child: const MaterialApp(home: OnboardingPage(editing: true)),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Calendar connection optional'), findsNothing);
      expect(
        find.byKey(ValueKey('commitment-valid-from-$commitmentKey')),
        findsOneWidget,
      );
      final duplicate = find.byKey(
        ValueKey('commitment-duplicate-$commitmentKey'),
      );
      await tester.ensureVisible(duplicate);
      await tester.pumpAndSettle();
      await tester.tap(duplicate);
      await tester.pumpAndSettle();

      final commitments = controller.state.draft!.fixedCommitments;
      expect(commitments, hasLength(2));
      expect(commitments[1].key, isNot(commitmentKey));
      expect(commitments[1].title, 'Algorithms lecture');
      expect(commitments[1].weekday, isNull);
      expect(commitments[1].validFrom, DateTime.utc(2026, 10, 1));
      expect(commitments[1].validUntil, DateTime.utc(2027, 2, 15));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'optional study sections start closed and focus enables at 45/10',
    (tester) async {
      tester.view.physicalSize = const Size(1000, 1800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final gateway = _FakeSetupGateway(
        fetched: const IntakeSetupReadState.empty(),
      );
      late SetupController controller;

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            setupControllerProvider.overrideWith((ref) {
              controller = SetupController(
                repository: gateway,
                session: _guestSession(onboardingDone: false),
                onApplied: (_) {},
              );
              return controller;
            }),
          ],
          child: const MaterialApp(home: OnboardingPage()),
        ),
      );
      await tester.pumpAndSettle();

      await _walkToReview(tester);
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('optional-focus-setup')),
        450,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.byKey(const ValueKey('study-focus-enabled')), findsNothing);
      expect(
        find.byKey(const ValueKey('study-semester-enabled')),
        findsNothing,
      );

      await tester.tap(find.text('Focus setup'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('study-focus-enabled')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('study-focus-enabled')));
      await tester.pumpAndSettle();

      final rhythm = controller.state.draft?.studySetup?.focusRhythm;
      expect(rhythm?.focusMinutes, 45);
      expect(rhythm?.recoveryMinutes, 10);
      expect(
        rhythm?.preparationItems.map((item) => item.label),
        studyPreparationSuggestions,
      );
      expect(
        rhythm?.preparationItems.any(
          (item) => item.label.toLowerCase().contains('nicotine'),
        ),
        isFalse,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('current semester dates prefill only a new commitment', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1000, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    const existingKey = '69f90455-4c64-45d4-b45e-5ab89b72c5b6';
    final draft = _requiredDraft().copyWith(
      studySetup: _semesterOnlyStudySetup(),
      fixedCommitments: const [
        IntakeCommitmentDraft(
          key: existingKey,
          title: 'Existing lecture',
          location: null,
          weekday: 1,
          startsAt: '09:00',
          endsAt: '10:00',
        ),
      ],
    );
    final gateway = _FakeSetupGateway(
      fetched: IntakeSetupReadState(
        exists: true,
        revision: 1,
        baseRevision: 0,
        requestId: null,
        status: 'applied',
        intakeResponseId: 'intake',
        snapshotId: 'snapshot',
        completedAt: DateTime.utc(2026, 7, 10),
        responses: draft,
        summary: const {},
      ),
    );
    late SetupController controller;

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          setupControllerProvider.overrideWith((ref) {
            controller = SetupController(
              repository: gateway,
              session: _guestSession(onboardingDone: true),
              onApplied: (_) {},
            );
            return controller;
          }),
        ],
        child: const MaterialApp(home: OnboardingPage(editing: true)),
      ),
    );
    await tester.pumpAndSettle();

    final add = find.text('Add fixed commitment');
    await tester.ensureVisible(add);
    await tester.pumpAndSettle();
    await tester.tap(add);
    await tester.pumpAndSettle();

    final commitments = controller.state.draft!.fixedCommitments;
    expect(commitments, hasLength(2));
    expect(commitments.first.key, existingKey);
    expect(commitments.first.validFrom, isNull);
    expect(commitments.first.validUntil, isNull);
    expect(commitments.last.validFrom, DateTime.utc(2026, 4));
    expect(commitments.last.validUntil, DateTime.utc(2026, 9, 30));
    expect(tester.takeException(), isNull);
  });
}

Future<void> _previewSetupSection(
  WidgetTester tester,
  Finder target,
  String name,
  double width,
) async {
  expect(tester.takeException(), isNull);
  if (!const bool.fromEnvironment('SETUP_PREVIEW')) return;
  final position = Scrollable.of(
    tester.element(find.text('Required setup')),
  ).position;
  position.jumpTo(
    (position.pixels + tester.getTopLeft(target).dy - 24).clamp(
      0.0,
      position.maxScrollExtent,
    ),
  );
  await tester.pumpAndSettle();
  await expectLater(
    find.byKey(const ValueKey('setup-preview')),
    matchesGoldenFile('../../../.tools/setup-$name-${width.toInt()}.png'),
  );
}

Future<void> _settleController() async {
  await Future<void>.delayed(Duration.zero);
  await Future<void>.delayed(Duration.zero);
}

class _FakeSetupGateway implements IntakeSetupGateway {
  _FakeSetupGateway({
    required this.fetched,
    this.saveErrors = const [],
    this.saveResults = const [],
  });

  final IntakeSetupReadState fetched;
  final List<Object> saveErrors;
  final List<IntakeSetupReadState> saveResults;
  final List<IntakeSetupSaveRequest> requests = [];

  @override
  Future<IntakeSetupReadState> fetch(AppSession session) async => fetched;

  @override
  Future<IntakeSetupReadState> save(
    AppSession session,
    IntakeSetupSaveRequest request,
  ) async {
    requests.add(request);
    final attempt = requests.length - 1;
    if (attempt < saveErrors.length) {
      throw saveErrors[attempt];
    }
    final resultAttempt = attempt - saveErrors.length;
    if (resultAttempt >= 0 && resultAttempt < saveResults.length) {
      return saveResults[resultAttempt];
    }
    return IntakeSetupReadState(
      exists: true,
      revision: request.baseRevision + 1,
      baseRevision: request.baseRevision,
      requestId: request.requestId,
      status: 'applied',
      intakeResponseId: 'intake',
      snapshotId: 'snapshot',
      completedAt: DateTime.utc(2026, 7, 10),
      responses: request.responses,
      summary: const {},
    );
  }
}

AppException _apiError(ApiFailureKind kind, {int? statusCode}) {
  return AppException(
    'Network request failed',
    cause: ApiFailure(kind: kind, statusCode: statusCode),
  );
}

AppSession _guestSession({required bool onboardingDone}) {
  return AppSession.guest(
    AppProfile(
      id: 'local_guest',
      email: 'guest@personal-coach.local',
      name: 'Guest Coach User',
      timezone: 'Europe/Berlin',
      role: AppRole.guest,
      onboardingDone: onboardingDone,
      authProvider: 'guest',
    ),
  );
}

AppSession _authenticatedUtcSession() {
  return AppSession.authenticated(
    const AppProfile(
      id: 'account-id',
      email: 'student@example.test',
      name: 'Student',
      timezone: 'UTC',
      role: AppRole.user,
      onboardingDone: false,
      authProvider: 'email',
    ),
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

StudySetupDraft _semesterOnlyStudySetup() {
  return StudySetupDraft(
    focusRhythm: null,
    semesterPlanning: StudySemesterPlanningDraft(
      currentSemester: StudySemesterDraft(
        name: 'Summer 2026',
        startsOn: DateTime.utc(2026, 4),
        endsOn: DateTime.utc(2026, 9, 30),
      ),
      nextSemester: StudyNextSemesterDraft(
        name: 'Winter 2026/27',
        startsOn: DateTime.utc(2026, 10),
        endsOn: DateTime.utc(2027, 3, 31),
        courseSelectionStartsOn: DateTime.utc(2026, 8, 15),
        courseSelectionEndsOn: DateTime.utc(2026, 9, 15),
        courseNames: const [],
        courseSelectionCompleted: false,
      ),
    ),
  );
}

Future<void> _walkToReview(WidgetTester tester) async {
  for (final name in [
    'Regular school or work hours',
    'Continue',
    'Morning',
    'Continue',
  ]) {
    final target = find.text(name);
    await tester.ensureVisible(target);
    await tester.pumpAndSettle();
    await tester.tap(target);
    await tester.pumpAndSettle();
  }
}
