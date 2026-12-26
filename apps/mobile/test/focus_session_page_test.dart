import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_life_graph/core/widgets/app_editor.dart';
import 'package:my_life_graph/composition/profile_local_date_providers.dart';
import 'package:my_life_graph/composition/focus_session_providers.dart'
    show focusSessionControllerProvider;
import 'package:my_life_graph/features/focus/application/focus_session_controller.dart'
    show FocusSessionLaunch;
import 'package:my_life_graph/features/auth/application/profile_local_date_source.dart';
import 'package:my_life_graph/features/auth/domain/app_session.dart';
import 'package:my_life_graph/core/config/app_config.dart';
import 'package:my_life_graph/features/focus/data/focus_session_supabase_data_source.dart';
import 'package:my_life_graph/features/focus/domain/focus_session.dart';
import 'package:my_life_graph/features/focus/presentation/pages/focus_session_page.dart';
import 'package:my_life_graph/features/snapshots/application/snapshot_refresh_service.dart';
import 'package:my_life_graph/features/snapshots/presentation/providers/snapshot_providers.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:my_life_graph/core/theme/app_theme.dart';
import 'package:my_life_graph/core/widgets/app_backdrop.dart';
import 'package:my_life_graph/features/focus_protection/application/focus_protection_gateway.dart';
import 'support/ui_catalog_capture.dart';
import 'package:go_router/go_router.dart';
import 'package:my_life_graph/core/navigation/app_routes.dart';
import 'package:my_life_graph/features/focus_protection/application/phone_lock_gateway.dart';
import 'package:my_life_graph/features/focus_protection/domain/phone_lock.dart';

void main() {
  for (final theme in [AppTheme.dark, AppTheme.light, AppTheme.space, AppTheme.liquidGlass]) {
    testWidgets('No limit active controls fit 320px and 200% text in ${theme.brightness}/${theme.colorScheme.primary}', (tester) async {
      tester.view.physicalSize = const Size(320, 780);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final start = DateTime.now().subtract(const Duration(minutes: 23));
      final source = _OpenEndFocusSource()..active = FocusSession(id: 'open-end', status: FocusSessionStatus.active, startedAt: start, plannedMinutes: null, updatedAt: start);
      await tester.pumpWidget(ProviderScope(overrides: [
        appConfigProvider.overrideWithValue(_realConfig),
        focusSessionPageDataSourceProvider.overrideWithValue(source),
        profileLocalDateSourceProvider.overrideWithValue(const SessionProfileLocalDateSource(session: null)),
      ], child: MaterialApp(theme: theme, builder: (context, child) => MediaQuery(data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(2)), child: child!), home: const Scaffold(body: FocusSessionPage()))));
      await tester.pumpAndSettle();
      expect(find.text('Time focused'), findsOneWidget);
      expect(find.text('No limit'), findsOneWidget);
      await tester.ensureVisible(find.text('Finish focus session'));
      await tester.pumpAndSettle();
      expect(tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Finish focus session')).onPressed, isNotNull);
      final history = find.text('Recent focus history');
      await tester.ensureVisible(history);
      await tester.pumpAndSettle();
      await tester.tap(history);
      await tester.pumpAndSettle();
      final correction = find.byTooltip('Correct time');
      await tester.ensureVisible(correction);
      await tester.pumpAndSettle();
      expect(find.text('30 min · completed'), findsOneWidget);
      expect(
        tester.getRect(find.text('30 min · completed')).bottom,
        lessThanOrEqualTo(tester.getRect(correction).top),
      );
      await tester.tap(correction);
      await tester.pumpAndSettle();
      expect(find.widgetWithText(TextField, '30'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }

  testWidgets('No limit choices align and stopwatch survives shade, reload and manual Finish', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({});
    if (captureUiCatalog) await loadCatalogFonts();
    final source = _OpenEndFocusSource();
    await tester.pumpWidget(ProviderScope(overrides: [
      appConfigProvider.overrideWithValue(_realConfig),
      focusProtectionPlatformSupportedProvider.overrideWithValue(true),
      focusProtectionGatewayProvider.overrideWithValue(UnsupportedFocusProtectionGateway()),
      phoneLockGatewayProvider.overrideWithValue(_FocusPhoneDevice()),
      focusSessionPageDataSourceProvider.overrideWithValue(source),
      profileLocalDateSourceProvider.overrideWithValue(const SessionProfileLocalDateSource(session: null)),
      snapshotRefreshServiceProvider.overrideWithValue(_CountingSnapshotRefresh()),
    ], child: MaterialApp(debugShowCheckedModeBanner: false, theme: AppTheme.liquidGlass,
      home: const AppBackdrop(child: Scaffold(backgroundColor: Colors.transparent, body: FocusSessionPage())))));
    await tester.pumpAndSettle();
    final cells = [for(final n in [25,45,50,90]) find.byKey(ValueKey('focus-duration-$n')), find.byKey(const ValueKey('focus-duration-open-end')), find.widgetWithText(ChoiceChip, 'Custom')];
    final rects = [for(final c in cells) tester.getRect(c)];
    for(final rect in rects) {expect(rect.width, closeTo(rects.first.width, .1)); expect(rect.height, rects.first.height);}
    expect(rects[0].top, rects[1].top); expect(rects[1].top, rects[2].top);
    expect(rects[3].top, rects[4].top); expect(rects[4].top, rects[5].top);
    expect(rects[0].left, rects[3].left); expect(rects[2].right, rects[5].right);
    await tester.tap(cells[4]); await tester.pumpAndSettle();
    expect(tester.widget<ChoiceChip>(cells[4]).selected, isTrue);
    if (captureUiCatalog) await captureCatalog(tester, 'focus-no-limit-setup');
    await tester.ensureVisible(find.text('Start focus session'));
    await tester.tap(find.text('Start focus session')); await tester.pumpAndSettle();
    expect(source.lastDraft!.plannedMinutes, isNull);
    expect(find.text('Time focused'), findsOneWidget);
    expect(find.textContaining('Ends at'), findsNothing);
    await tester.pump(const Duration(seconds: 3));
    expect(tester.widget<Text>(find.byKey(const ValueKey('focus-countdown'))).data, isNot('00:00'));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Finish focus session')).onPressed, isNotNull);
    if (captureUiCatalog) { await tester.pump(const Duration(seconds: 4)); await captureCatalog(tester, 'focus-no-limit-running'); }
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(find.text('Time focused'), findsOneWidget);
    await tester.tap(find.text('Finish focus session')); await tester.pumpAndSettle();
    expect(source.finished, isTrue);
    expect(find.text('Time focused'), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  for (final failOnce in [false, true]) {
    testWidgets(
      'Phone lock follows canonical Focus start and retries independently: $failOnce',
      (tester) async {
        final source = _PhoneFocusSource();
        final phone = _FocusPhoneDevice()..failOnce = failOnce;
        final router = GoRouter(
          routes: [
            GoRoute(
              path: '/',
              builder: (_, _) => const Scaffold(
                body: FocusSessionPage(initialPlannedMinutes: 45),
              ),
            ),
            GoRoute(
              path: AppRoutes.phoneLock,
              builder: (context, _) => Scaffold(
                body: TextButton(
                  onPressed: () => Navigator.pop(context, PhoneLockOptions()),
                  child: const Text('Use test options'),
                ),
              ),
            ),
          ],
        );
        addTearDown(router.dispose);
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              appConfigProvider.overrideWithValue(_realConfig),
              focusProtectionPlatformSupportedProvider.overrideWithValue(true),
              focusProtectionGatewayProvider.overrideWithValue(
                UnsupportedFocusProtectionGateway(),
              ),
              phoneLockGatewayProvider.overrideWithValue(phone),
              snapshotRefreshServiceProvider.overrideWithValue(
                _CountingSnapshotRefresh(),
              ),
              focusSessionPageDataSourceProvider.overrideWithValue(source),
              profileLocalDateSourceProvider.overrideWithValue(
                const SessionProfileLocalDateSource(session: null),
              ),
            ],
            child: MaterialApp.router(routerConfig: router),
          ),
        );
        await tester.pumpAndSettle();
        await tester.scrollUntilVisible(
          find.text('Phone lock'),
          140,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.tap(find.text('Phone lock'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Use test options'));
        await tester.pumpAndSettle();
        expect(phone.starts, 0);
        await tester.ensureVisible(find.text('Start focus session'));
        await tester.tap(find.text('Start focus session'));
        await tester.pumpAndSettle();
        expect(source.startCalls, 1);
        expect(phone.starts, 1);
        expect(phone.requestId, 'focus-${source.active!.id}');
        expect(
          phone.endsAt,
          source.active!.startedAt.add(const Duration(minutes: 45)),
        );
        if (failOnce) {
          expect(
            find.textContaining('Focus is running; Phone lock did not start.'),
            findsOneWidget,
          );
          await tester.scrollUntilVisible(
            find.text('Retry Phone lock'),
            140,
            scrollable: find.byType(Scrollable).first,
          );
          expect(find.text('Retry Phone lock').hitTestable(), findsOneWidget);
          await tester.tap(find.text('Retry Phone lock'));
          await tester.pumpAndSettle();
          expect(source.startCalls, 1);
          expect(phone.starts, 2);
          expect(
            find.textContaining('Focus is running; Phone lock did not start.'),
            findsNothing,
          );
        }
      },
    );
  }
  if (captureUiCatalog) {
    testWidgets('current Focus setup with Phone lock visual catalog', (
      tester,
    ) async {
      await loadCatalogFonts();
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 844);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      final source = _StudyFocusSource();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appConfigProvider.overrideWithValue(_realConfig),
            focusProtectionPlatformSupportedProvider.overrideWithValue(true),
            focusProtectionGatewayProvider.overrideWithValue(
              UnsupportedFocusProtectionGateway(),
            ),
            focusSessionPageDataSourceProvider.overrideWithValue(source),
            profileLocalDateSourceProvider.overrideWithValue(
              const SessionProfileLocalDateSource(session: null),
            ),
          ],
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: AppTheme.liquidGlass,
            builder: (context, child) => AppBackdrop(child: child!),
            home: const Scaffold(
              body: FocusSessionPage(initialPlannedMinutes: 45),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await captureCatalog(tester, 'focus-phone-lock-top');
      await tester.scrollUntilVisible(
        find.text('Start focus session'),
        160,
        scrollable: find.byType(Scrollable).first,
      );
      await captureCatalog(tester, 'focus-phone-lock-entry');
    });
  }
  testWidgets('notification shade does not reload or disable active Focus actions', (tester) async {
    final source = _DelayedResumeFocusSource();
    await tester.pumpWidget(ProviderScope(
      overrides: [
        appConfigProvider.overrideWithValue(_realConfig),
        focusSessionPageDataSourceProvider.overrideWithValue(source),
        profileLocalDateSourceProvider.overrideWithValue(
          const SessionProfileLocalDateSource(session: null),
        ),
      ],
      child: const MaterialApp(home: Scaffold(body: FocusSessionPage())),
    ));
    await tester.pumpAndSettle();
    source.pending = Completer<FocusSession?>();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(source.reads, 1);
    expect(tester.widget<FilledButton>(find.widgetWithText(
      FilledButton, 'Finish focus session')).onPressed, isNotNull);
    expect(tester.widget<TextButton>(find.widgetWithText(
      TextButton, 'Abandon')).onPressed, isNotNull);
    expect(find.byKey(const ValueKey('focus-countdown')), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
  for (final minutes in [25, null]) {
    testWidgets('only the running clock rebuilds on tick, plan=$minutes',
        (tester) async {
      final start = DateTime.utc(2026, 8, 2, 10);
      final source = _OpenEndFocusSource()
        ..active = FocusSession(
          id: 'clock',
          status: FocusSessionStatus.active,
          startedAt: start,
          plannedMinutes: minutes,
          updatedAt: start,
        );
      await tester.pumpWidget(ProviderScope(
        overrides: [
          appConfigProvider.overrideWithValue(_realConfig),
          focusSessionPageDataSourceProvider.overrideWithValue(source),
          profileLocalDateSourceProvider.overrideWithValue(
            const SessionProfileLocalDateSource(session: null),
          ),
        ],
        child: const MaterialApp(home: Scaffold(body: FocusSessionPage())),
      ));
      await tester.pumpAndSettle();
      final controller = ProviderScope.containerOf(
        tester.element(find.byType(FocusSessionPage)),
      ).read(focusSessionControllerProvider(const FocusSessionLaunch()).notifier);
      final actions = find.byKey(const ValueKey('active-focus-actions'));
      final before = tester.widget(actions);
      final clock = find.byKey(const ValueKey('focus-countdown'));
      for (final seconds in [1499, 1500, 1501]) {
        controller.tick(start.add(Duration(seconds: seconds)));
        await tester.pump();
        expect(tester.widget(actions), same(before));
        expect(tester.widget<Text>(clock).data, switch ((minutes, seconds)) {
          (null, 1499) => '24:59',
          (null, 1500) => '25:00',
          (null, _) => '25:01',
          (_, 1499) => '00:01',
          (_, 1500) => '+00:00',
          _ => '+00:01',
        });
      }
      expect(find.text('Planned time reached'),
          minutes == null ? findsNothing : findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    });
  }
  for (final outcome in ['active', 'ended', 'error']) {
    testWidgets('resume keeps the timer visible until sync resolves: $outcome',
        (tester) async {
      final source = _DelayedResumeFocusSource();
      await tester.pumpWidget(ProviderScope(
        overrides: [
          appConfigProvider.overrideWithValue(_realConfig),
          focusSessionPageDataSourceProvider.overrideWithValue(source),
          profileLocalDateSourceProvider.overrideWithValue(
            const SessionProfileLocalDateSource(session: null),
          ),
        ],
        child: const MaterialApp(home: Scaffold(body: FocusSessionPage())),
      ));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('focus-countdown')), findsOneWidget);

      source.pending = Completer<FocusSession?>();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      expect(find.byKey(const ValueKey('focus-countdown')), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(tester.widget<FilledButton>(find.widgetWithText(
        FilledButton, 'Finish focus session')).onPressed, isNull);
      expect(tester.widget<TextButton>(find.widgetWithText(
        TextButton, 'Abandon')).onPressed, isNull);

      if (outcome == 'error') {
        source.pending!.completeError(StateError('offline'));
      } else {
        source.pending!.complete(outcome == 'active'
            ? await _ActiveFocusSource().fetchActiveSession() : null);
      }
      await tester.pumpAndSettle();
      if (outcome == 'active') {
        expect(find.byKey(const ValueKey('focus-countdown')), findsOneWidget);
        expect(tester.widget<FilledButton>(find.widgetWithText(
          FilledButton, 'Finish focus session')).onPressed, isNotNull);
      } else {
        expect(find.byKey(const ValueKey('focus-countdown')), findsNothing);
        expect(find.text(outcome == 'ended'
            ? 'Start a focus block' : 'Could not load focus sessions.'),
            findsOneWidget);
      }
      expect(tester.takeException(), isNull);
    });
  }
  for (final sample in [('Europe/Berlin', '10:30'), ('UTC', '08:30'), ('Asia/Kathmandu', '14:15')]) {
    testWidgets('active Focus displays the profile clock ${sample.$1}', (tester) async {
      await tester.pumpWidget(ProviderScope(overrides: [
        appConfigProvider.overrideWithValue(_realConfig),
        focusSessionPageDataSourceProvider.overrideWithValue(_ActiveFocusSource()),
        profileLocalDateSourceProvider.overrideWithValue(SessionProfileLocalDateSource(
          session: AppSession.authenticated(AppProfile(
            id: 'clock-user', email: 'clock@example.test', name: 'Clock',
            timezone: sample.$1, role: AppRole.user, onboardingDone: true, authProvider: 'email',
          )),
        )),
      ], child: const MaterialApp(home: Scaffold(body: FocusSessionPage()))));
      await tester.pumpAndSettle();
      expect(find.textContaining('Started ${sample.$2}'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('initial focus read failure stays visible until retry succeeds',
      (tester) async {
    final source = _FailOnceFocusSource();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          profileLocalDateSourceProvider.overrideWithValue(const SessionProfileLocalDateSource(session: null)),
          appConfigProvider.overrideWithValue(_realConfig),
          focusSessionPageDataSourceProvider.overrideWithValue(source),
        ],
        child: const MaterialApp(home: Scaffold(body: FocusSessionPage())),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Could not load focus sessions.'), findsOneWidget);
    expect(
      find.textContaining('Your saved Focus state was not changed'),
      findsOneWidget,
    );
    expect(find.text('Start a focus block'), findsNothing);
    expect(find.text('No finished sessions yet.'), findsNothing);

    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();

    expect(find.text('Could not load focus sessions.'), findsNothing);
    expect(find.text('Start a focus block'), findsOneWidget);
    expect(find.text('No finished sessions yet.'), findsOneWidget);
    expect(source.activeLoads, 2);
    expect(
      _selectedFocusDuration(tester),
      25,
    );
  });

  testWidgets('active focus actions wrap at 320 pixels with larger text',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 568));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          profileLocalDateSourceProvider.overrideWithValue(const SessionProfileLocalDateSource(session: null)),
          appConfigProvider.overrideWithValue(_realConfig),
          focusSessionPageDataSourceProvider.overrideWithValue(
            _ActiveFocusSource(),
          ),
        ],
        child: MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: const TextScaler.linear(1.5),
            ),
            child: child!,
          ),
          home: const Scaffold(body: FocusSessionPage()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Focus active'), findsOneWidget);
    expect(find.byKey(const ValueKey('focus-countdown')), findsOneWidget);
    expect(find.text('Planned time reached'), findsOneWidget);
    expect(find.byKey(const ValueKey('active-focus-actions')), findsOneWidget);
    expect(find.text('Abandon'), findsOneWidget);
    expect(find.text('Finish focus session'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('Finish focus session')).dy,
      greaterThan(tester.getTopLeft(find.text('Abandon')).dy),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('active timer survives stale scheduled and exact route context',
      (tester) async {
    final source = _ActiveWithBrokenRouteContextFocusSource();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          profileLocalDateSourceProvider.overrideWithValue(const SessionProfileLocalDateSource(session: null)),
          appConfigProvider.overrideWithValue(_realConfig),
          focusSessionPageDataSourceProvider.overrideWithValue(source),
        ],
        child: const MaterialApp(
          home: Scaffold(
            body: FocusSessionPage(
              initialSourceKind: FocusScheduleSourceKind.plannerTaskBlock,
              initialSourceBlockId: 'f5000000-0000-4000-8000-000000000001',
              initialSessionId: 'terminal-session-no-longer-readable',
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Focus active'), findsOneWidget);
    expect(find.byKey(const ValueKey('focus-countdown')), findsOneWidget);
    expect(find.text('Could not load focus sessions.'), findsNothing);
    expect(source.scheduledContextLoads, 0);
    expect(source.exactSessionLoads, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('start duration choices wrap at 320 pixels and 200% text',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 568));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          profileLocalDateSourceProvider.overrideWithValue(const SessionProfileLocalDateSource(session: null)),
          appConfigProvider.overrideWithValue(_realConfig),
          focusSessionPageDataSourceProvider.overrideWithValue(
            _LongTargetFocusSource(),
          ),
        ],
        child: MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: const TextScaler.linear(2),
            ),
            child: child!,
          ),
          home: const Scaffold(
            body: FocusSessionPage(initialPlannedMinutes: 45),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Start a focus block'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(find.text('Start a focus block'), findsOneWidget);
    expect(find.text('25 min'), findsOneWidget);
    expect(find.text('45 min'), findsOneWidget);
    expect(
      find.text('Custom').evaluate().isNotEmpty ||
          find.text('Custom duration').evaluate().isNotEmpty,
      isTrue,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('reload clears a selected target that is no longer available',
      (tester) async {
    final source = _TargetRemovedOnReloadFocusSource();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          profileLocalDateSourceProvider.overrideWithValue(const SessionProfileLocalDateSource(session: null)),
          appConfigProvider.overrideWithValue(_realConfig),
          focusSessionPageDataSourceProvider.overrideWithValue(source),
        ],
        child: const MaterialApp(
          home: Scaffold(
            body: FocusSessionPage(
              initialTargetKind: FocusTargetKind.task,
              initialTargetId: 'task-1',
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      tester
          .widget<DropdownButtonFormField<String?>>(
            find.byType(DropdownButtonFormField<String?>),
          )
          .initialValue,
      'task:task-1',
    );

    expect(find.byTooltip('Refresh focus sessions'), findsNothing);
    await tester.drag(find.byType(CustomScrollView).first, const Offset(0, 350));
    await tester.pump();
    await tester.pumpAndSettle();

    expect(source.targetLoads, 2);
    expect(
      tester
          .widget<DropdownButtonFormField<String?>>(
            find.byType(DropdownButtonFormField<String?>),
          )
          .initialValue,
      isNull,
    );
    expect(find.text('Link task or habit'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('long focus targets fit at 320 pixels with larger text',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 568));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          profileLocalDateSourceProvider.overrideWithValue(const SessionProfileLocalDateSource(session: null)),
          appConfigProvider.overrideWithValue(_realConfig),
          focusSessionPageDataSourceProvider.overrideWithValue(
            _LongTargetFocusSource(),
          ),
        ],
        child: MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: const TextScaler.linear(1.5),
            ),
            child: child!,
          ),
          home: const Scaffold(
            body: FocusSessionPage(
              initialTargetKind: FocusTargetKind.task,
              initialTargetId: 'long-task',
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final selector = tester.widget<DropdownButton<String?>>(
      find.byType(DropdownButton<String?>),
    );
    expect(selector.isExpanded, isTrue);
    expect(selector.menuMaxHeight, lessThanOrEqualTo(320));
    await tester.ensureVisible(find.byType(DropdownButton<String?>));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(DropdownButton<String?>));
    await tester.pumpAndSettle();
    final lastOption = find.textContaining('A very long focus target').last;
    await tester.ensureVisible(lastOption);
    await tester.pumpAndSettle();
    expect(tester.getBottomLeft(lastOption).dy, lessThan(568));
    await tester.tap(lastOption);
    await tester.pumpAndSettle();
    final targetLabel = tester.widget<Text>(
      find
          .textContaining(
            'A very long focus target',
            skipOffstage: false,
          )
          .first,
    );
    expect(targetLabel.maxLines, 1);
    expect(targetLabel.overflow, TextOverflow.ellipsis);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'leaving during a committed focus start has no disposed-ref error',
      (tester) async {
    final source = _PendingStartFocusSource();
    final snapshotRefresh = _CountingSnapshotRefresh();
    final showFocus = ValueNotifier(true);
    addTearDown(showFocus.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          profileLocalDateSourceProvider.overrideWithValue(const SessionProfileLocalDateSource(session: null)),
          appConfigProvider.overrideWithValue(_realConfig),
          focusSessionPageDataSourceProvider.overrideWithValue(source),
          snapshotRefreshServiceProvider.overrideWithValue(snapshotRefresh),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: ValueListenableBuilder<bool>(
              valueListenable: showFocus,
              builder: (_, visible, __) => visible
                  ? const FocusSessionPage()
                  : const Text('Different destination'),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Start focus session'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Start focus session'));
    await tester.pump();
    showFocus.value = false;
    await tester.pump();
    expect(find.text('Different destination'), findsOneWidget);

    source.completeStart();
    await tester.pumpAndSettle();

    expect(snapshotRefresh.focusCalls, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('planned duration wins over setup and recent-session defaults',
      (tester) async {
    final source = _StudyFocusSource();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          profileLocalDateSourceProvider.overrideWithValue(const SessionProfileLocalDateSource(session: null)),
          appConfigProvider.overrideWithValue(_realConfig),
          focusSessionPageDataSourceProvider.overrideWithValue(source),
          focusStudySettingsDataSourceProvider.overrideWithValue(source),
        ],
        child: const MaterialApp(
          home: Scaffold(
            body: FocusSessionPage(
              initialPlannedMinutes: 60,
              initialRecoveryMinutes: 15,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      _selectedFocusDuration(tester),
      60,
    );
    expect(find.text('60 min focus + 15 min recovery'), findsOneWidget);
  });

  testWidgets(
      'study default beats recent duration and reminders need one confirmation',
      (tester) async {
    final source = _StudyFocusSource();
    final snapshotRefresh = _CountingSnapshotRefresh();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          profileLocalDateSourceProvider.overrideWithValue(const SessionProfileLocalDateSource(session: null)),
          appConfigProvider.overrideWithValue(_realConfig),
          focusSessionPageDataSourceProvider.overrideWithValue(source),
          focusStudySettingsDataSourceProvider.overrideWithValue(source),
          snapshotRefreshServiceProvider.overrideWithValue(snapshotRefresh),
        ],
        child: const MaterialApp(
          home: Scaffold(body: FocusSessionPage()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      _selectedFocusDuration(tester),
      45,
    );
    expect(find.text('45 min focus + 10 min recovery'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Start focus session'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Start focus session'));
    await tester.pumpAndSettle();

    expect(find.byType(AppEditorDialog), findsOneWidget);
    expect(find.text('Prepare to focus'), findsOneWidget);
    expect(find.text('Water'), findsOneWidget);
    expect(find.text('Study materials'), findsOneWidget);
    expect(source.startCalls, 0);
    expect(
      tester
          .widget<FilledButton>(
            find.byKey(const ValueKey('focus-preparation-start')),
          )
          .onPressed,
      isNotNull,
    );
    expect(find.text('Ready & start'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(AppEditorDialog),
        matching: find.byType(ChoiceChip),
      ),
      findsNothing,
    );
    expect(
      find.descendant(
        of: find.byType(AppEditorDialog),
        matching: find.byType(Checkbox),
      ),
      findsNothing,
    );
    await tester.tap(
      find.byKey(const ValueKey('focus-preparation-start')),
    );
    await tester.pumpAndSettle();

    expect(source.startCalls, 1);
    expect(source.lastDraft?.plannedMinutes, 45);
    expect(source.lastDraft?.recoveryMinutes, 10);
    expect(snapshotRefresh.focusCalls, 1);
    expect(find.text('Focus active'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('unavailable Study Setup blocks start until retry succeeds',
      (tester) async {
    final source = _FailOnceStudySettingsSource();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          profileLocalDateSourceProvider.overrideWithValue(const SessionProfileLocalDateSource(session: null)),
          appConfigProvider.overrideWithValue(_realConfig),
          focusSessionPageDataSourceProvider.overrideWithValue(source),
          snapshotRefreshServiceProvider.overrideWithValue(
            _CountingSnapshotRefresh(),
          ),
        ],
        child: const MaterialApp(
          home: Scaffold(body: FocusSessionPage()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.textContaining('Saved Study Setup could not be loaded.'),
      findsOneWidget,
    );
    expect(find.text('No finished sessions yet.'), findsNothing);
    expect(
      tester
          .widget<FilledButton>(
            find.widgetWithText(FilledButton, 'Start focus session'),
          )
          .onPressed,
      isNull,
    );

    await tester.tap(find.text('Retry Study Setup'));
    await tester.pumpAndSettle();

    expect(
      find.textContaining('Saved Study Setup could not be loaded.'),
      findsNothing,
    );
    expect(
      _selectedFocusDuration(tester),
      45,
    );
    expect(
      tester
          .widget<FilledButton>(
            find.widgetWithText(FilledButton, 'Start focus session'),
          )
          .onPressed,
      isNotNull,
    );
  });

  testWidgets('explicit unavailable-Setup fallback is session-only and safe',
      (tester) async {
    final source = _UnavailableStudySettingsSource();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          profileLocalDateSourceProvider.overrideWithValue(const SessionProfileLocalDateSource(session: null)),
          appConfigProvider.overrideWithValue(_realConfig),
          focusSessionPageDataSourceProvider.overrideWithValue(source),
          snapshotRefreshServiceProvider.overrideWithValue(
            _CountingSnapshotRefresh(),
          ),
        ],
        child: const MaterialApp(
          home: Scaffold(body: FocusSessionPage()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Continue without saved Study Setup'));
    await tester.pumpAndSettle();
    expect(find.text('Saved Study Setup is unavailable'), findsNothing);
    expect(
      _selectedFocusDuration(tester),
      30,
    );
    expect(find.textContaining('recovery'), findsNothing);

    await tester.scrollUntilVisible(
      find.text('Start focus session'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Start focus session'));
    await tester.pumpAndSettle();

    expect(source.startCalls, 1);
    expect(source.lastDraft?.plannedMinutes, 30);
    expect(source.lastDraft?.recoveryMinutes, 0);
    expect(find.text('Prepare to focus'), findsNothing);
    expect(find.text('Focus active'), findsOneWidget);
  });

  testWidgets('reminders can be cancelled and confirmed once on a small screen',
      (tester) async {
    // Use real glyph widths for the 360px side-by-side layout check.
    await loadCatalogFonts();
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final source = _StudyFocusSource();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          profileLocalDateSourceProvider.overrideWithValue(const SessionProfileLocalDateSource(session: null)),
          appConfigProvider.overrideWithValue(_realConfig),
          focusSessionPageDataSourceProvider.overrideWithValue(source),
          focusStudySettingsDataSourceProvider.overrideWithValue(source),
          snapshotRefreshServiceProvider.overrideWithValue(
            _CountingSnapshotRefresh(),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.liquidGlass,
          home: const Scaffold(body: FocusSessionPage()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Start focus session'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Start focus session'));
    await tester.pumpAndSettle();
    final cancel = find.widgetWithText(TextButton, 'Cancel');
    final start = find.byKey(const ValueKey('focus-preparation-start'));
    expect(tester.getCenter(cancel).dy, tester.getCenter(start).dy);
    expect(tester.getRect(start).left - tester.getRect(cancel).right, 8);
    expect(tester.getRect(start).width, lessThan(160));
    expect(tester.takeException(), isNull);
    await tester.tap(cancel);
    await tester.pumpAndSettle();
    expect(source.startCalls, 0);
    await tester.tap(find.text('Start focus session'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const ValueKey('focus-preparation-start')),
    );
    await tester.pumpAndSettle();

    expect(source.startCalls, 1);
    expect(source.lastDraft?.plannedMinutes, 45);
    expect(source.lastDraft?.recoveryMinutes, 10);
    expect(tester.takeException(), isNull);
  });

  testWidgets('saved local recovery countdown restores and can be skipped',
      (tester) async {
    final source = _RecoveryFocusSource();
    final endsAt = DateTime.now().add(const Duration(minutes: 10));
    SharedPreferences.setMockInitialValues({
      'focus-recovery-countdown-v1':
          'completed-with-recovery|${endsAt.toUtc().toIso8601String()}',
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          profileLocalDateSourceProvider.overrideWithValue(const SessionProfileLocalDateSource(session: null)),
          appConfigProvider.overrideWithValue(_realConfig),
          focusSessionPageDataSourceProvider.overrideWithValue(source),
          focusStudySettingsDataSourceProvider.overrideWithValue(source),
        ],
        child: const MaterialApp(
          home: Scaffold(body: FocusSessionPage()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Recovery break'), findsOneWidget);
    expect(
      find.textContaining('does not add progress or preparation time'),
      findsOneWidget,
    );
    final controller = ProviderScope.containerOf(
      tester.element(find.byType(FocusSessionPage)),
    ).read(focusSessionControllerProvider(const FocusSessionLaunch()).notifier);
    final endLabel = find.textContaining('Reserved recovery ends at');
    final before = tester.widget(endLabel);
    final countdown = find.byKey(const ValueKey('recovery-countdown'));
    for (final seconds in [61, 60, 59]) {
      controller.tick(endsAt.subtract(Duration(seconds: seconds)));
      await tester.pump();
      expect(tester.widget<Text>(countdown).data, switch (seconds) {
        61 => '01:01',
        60 => '01:00',
        _ => '00:59',
      });
      expect(tester.widget(endLabel), same(before));
    }
    await tester.tap(find.byKey(const ValueKey('skip-recovery')));
    await tester.pumpAndSettle();

    expect(find.text('Recovery break'), findsNothing);
    expect(find.text('Start a focus block'), findsOneWidget);
    expect(
      _selectedFocusDuration(tester),
      30,
    );
    final preferences = await SharedPreferences.getInstance();
    expect(
      preferences.getString('focus-recovery-countdown-v1'),
      isNull,
    );
  });

  testWidgets(
      'finish is durable and recovery starts before the reflection prompt',
      (tester) async {
    final source = _TerminalPromptFocusSource(recoveryMinutes: 10);
    final snapshotRefresh = _BlockingSnapshotRefresh();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          profileLocalDateSourceProvider.overrideWithValue(const SessionProfileLocalDateSource(session: null)),
          appConfigProvider.overrideWithValue(_realConfig),
          focusSessionPageDataSourceProvider.overrideWithValue(source),
          snapshotRefreshServiceProvider.overrideWithValue(snapshotRefresh),
        ],
        child: const MaterialApp(
          home: Scaffold(body: FocusSessionPage()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Focus active'), findsOneWidget);

    await tester.tap(find.text('Finish focus session'));
    await tester.pumpAndSettle();

    expect(source.finishCalls, 1);
    expect(
      find.byKey(const ValueKey('focus-reflection-sheet')),
      findsOneWidget,
    );
    expect(
      find.textContaining('Recovery continues while you reflect'),
      findsOneWidget,
    );
    expect(find.text('Recovery break'), findsOneWidget);
    expect(snapshotRefresh.focusCalls, 1);

    await tester.tap(find.byKey(const ValueKey('focus-quality-rating-4')));
    await tester.tap(find.byKey(const ValueKey('useful-progress-rating-5')));
    await tester.ensureVisible(
      find.byKey(const ValueKey('save-focus-reflection')),
    );
    await tester.drag(
      find.byType(SingleChildScrollView).last,
      const Offset(0, -180),
    );
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('save-focus-reflection')));
    await tester.pumpAndSettle();

    expect(source.savedDraft?.focusQuality, 4);
    expect(source.savedDraft?.usefulProgress, 5);
    expect(find.byKey(const ValueKey('focus-reflection-sheet')), findsNothing);
    expect(find.text('Recovery break'), findsOneWidget);
    expect(source.finishCalls, 1);
  });

  testWidgets('abandon prompts after confirmation and can be skipped',
      (tester) async {
    final source = _TerminalPromptFocusSource(recoveryMinutes: 0);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          profileLocalDateSourceProvider.overrideWithValue(const SessionProfileLocalDateSource(session: null)),
          appConfigProvider.overrideWithValue(_realConfig),
          focusSessionPageDataSourceProvider.overrideWithValue(source),
          snapshotRefreshServiceProvider.overrideWithValue(
            _CountingSnapshotRefresh(),
          ),
        ],
        child: const MaterialApp(
          home: Scaffold(body: FocusSessionPage()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Abandon'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Abandon session'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(source.abandonCalls, 1);
    expect(
      find.byKey(const ValueKey('focus-reflection-sheet')),
      findsOneWidget,
    );
    expect(
      find.text('What got in the way?'),
      findsOneWidget,
    );
    await tester.ensureVisible(
      find.byKey(const ValueKey('skip-focus-reflection')),
    );
    await tester.drag(
      find.byType(SingleChildScrollView).last,
      const Offset(0, -180),
    );
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('skip-focus-reflection')));
    await tester.pumpAndSettle();
    expect(find.text('Start a focus block'), findsOneWidget);
    expect(source.savedDraft, isNull);
  });

  testWidgets(
    'custom minutes explain the scheduled limit and keep the typed value',
    (tester) async {
      tester.view.physicalSize = const Size(320, 740);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetViewInsets);
      final source = _ScheduledFocusSource();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            profileLocalDateSourceProvider.overrideWithValue(
              const SessionProfileLocalDateSource(session: null),
            ),
            appConfigProvider.overrideWithValue(_realConfig),
            focusSessionPageDataSourceProvider.overrideWithValue(source),
          ],
          child: MaterialApp(
            theme: AppTheme.liquidGlass,
            home: const Scaffold(
              body: FocusSessionPage(
                initialSourceKind: FocusScheduleSourceKind.plannerTaskBlock,
                initialSourceBlockId: 'f5000000-0000-4000-8000-000000000001',
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final custom = find.widgetWithText(ChoiceChip, 'Custom');
      await tester.scrollUntilVisible(
        custom, 200, scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(custom);
      await tester.pumpAndSettle();
      final input = find.byKey(const ValueKey('custom-focus-duration'));
      await tester.enterText(input, '21');
      tester.view.viewInsets = const FakeViewPadding(bottom: 360);
      await tester.pumpAndSettle();
      final apply = find.text('Use duration');
      await tester.ensureVisible(apply);
      await tester.pumpAndSettle();
      await tester.tap(apply);
      await tester.pumpAndSettle();
      expect(find.text('Enter 5–20 whole minutes.'), findsOneWidget);
      expect(find.text('21'), findsOneWidget);
      expect(source.scheduledStarts, 0);
      await tester.enterText(input, '15');
      await tester.pumpAndSettle();
      expect(find.text('Enter 5–20 whole minutes.'), findsNothing);
      await tester.testTextInput.receiveAction(TextInputAction.done);
      tester.view.resetViewInsets();
      await tester.pumpAndSettle();
      expect(input, findsNothing);
      expect(_selectedFocusDuration(tester), 15);
      expect(source.scheduledStarts, 0);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
      'scheduled source locks target and recovery, then starts by block id',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(800, 1000));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final source = _ScheduledFocusSource();
    final snapshotRefresh = _CountingSnapshotRefresh();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          profileLocalDateSourceProvider.overrideWithValue(const SessionProfileLocalDateSource(session: null)),
          appConfigProvider.overrideWithValue(_realConfig),
          focusSessionPageDataSourceProvider.overrideWithValue(source),
          snapshotRefreshServiceProvider.overrideWithValue(snapshotRefresh),
        ],
        child: const MaterialApp(
          home: Scaffold(
            body: FocusSessionPage(
              initialSourceKind: FocusScheduleSourceKind.plannerTaskBlock,
              initialSourceBlockId: 'f5000000-0000-4000-8000-000000000001',
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey('focus-scheduled-origin')),
      findsOneWidget,
    );
    expect(find.textContaining('20 min remaining'), findsOneWidget);
    expect(find.text('10 min recovery is fixed by the plan.'), findsOneWidget);
    expect(
      _selectedFocusDuration(tester),
      20,
    );
    expect(find.text('25 min'), findsNothing);
    expect(
      tester
          .widget<DropdownButtonFormField<String?>>(
            find.byType(DropdownButtonFormField<String?>),
          )
          .onChanged,
      isNull,
    );

    await tester.tap(find.text('Start focus session'));
    await tester.pumpAndSettle();

    expect(source.scheduledStarts, 1);
    expect(source.lastBlockId, 'f5000000-0000-4000-8000-000000000001');
    expect(source.lastPlannedMinutes, 20);
    expect(source.manualStarts, 0);
    expect(find.text('Focus active'), findsOneWidget);
    expect(snapshotRefresh.focusCalls, 1);
  });

  testWidgets(
      'completed past scheduled source stays inline without invalid duration controls',
      (tester) async {
    final source = _ScheduledFocusSource(
      context: _scheduledContext(
        originalStartsAt: DateTime.utc(2026, 8, 1, 8),
        originalEndsAt: DateTime.utc(2026, 8, 1, 8, 30),
        remainingMinutes: 0,
        sourceState: 'completed',
        canStart: false,
        blockingReason: 'source_fully_credited',
      ),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          profileLocalDateSourceProvider.overrideWithValue(const SessionProfileLocalDateSource(session: null)),
          appConfigProvider.overrideWithValue(_realConfig),
          focusSessionPageDataSourceProvider.overrideWithValue(source),
        ],
        child: const MaterialApp(
          home: Scaffold(
            body: FocusSessionPage(
              initialSourceKind: FocusScheduleSourceKind.plannerTaskBlock,
              initialSourceBlockId: 'f5000000-0000-4000-8000-000000000001',
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('0 min remaining'), findsOneWidget);
    expect(
      find.text(
        'This planned block has already received all of its focus credit.',
      ),
      findsOneWidget,
    );
    expect(find.byType(SegmentedButton<int>), findsNothing);
    expect(find.text('Custom duration'), findsNothing);
    expect(find.textContaining('This session starts now.'), findsNothing);
    _expectInlineConflictLiveRegion(tester);
    expect(
      tester
          .widget<FilledButton>(
            find.widgetWithText(FilledButton, 'Start focus session'),
          )
          .onPressed,
      isNull,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'future scheduled source below five minutes stays inline without assertion',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 568));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final plannedStart = DateTime.now().toUtc().add(const Duration(days: 2));
    final source = _ScheduledFocusSource(
      context: _scheduledContext(
        originalStartsAt: plannedStart,
        originalEndsAt: plannedStart.add(const Duration(minutes: 30)),
        remainingMinutes: 4,
        sourceState: 'partial',
        canStart: false,
        blockingReason: 'source_remaining_too_short',
      ),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          profileLocalDateSourceProvider.overrideWithValue(const SessionProfileLocalDateSource(session: null)),
          appConfigProvider.overrideWithValue(_realConfig),
          focusSessionPageDataSourceProvider.overrideWithValue(source),
        ],
        child: MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: const TextScaler.linear(2),
            ),
            child: child!,
          ),
          home: const Scaffold(
            body: FocusSessionPage(
              initialSourceKind: FocusScheduleSourceKind.plannerTaskBlock,
              initialSourceBlockId: 'f5000000-0000-4000-8000-000000000001',
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('focus-scheduled-origin')),
      200,
      scrollable: find.byType(Scrollable).first,
    );

    expect(find.textContaining('4 min remaining'), findsOneWidget);
    expect(
      find.text(
        'Fewer than five planned minutes remain, so another session cannot be started.',
      ),
      findsOneWidget,
    );
    expect(find.byType(SegmentedButton<int>), findsNothing);
    expect(find.text('Custom duration'), findsNothing);
    expect(find.textContaining('This session starts now.'), findsNothing);
    _expectInlineConflictLiveRegion(tester);
    expect(
      tester
          .widget<FilledButton>(
            find.widgetWithText(FilledButton, 'Start focus session'),
          )
          .onPressed,
      isNull,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'future fixed-commitment conflict keeps valid duration controls and announces inline',
      (tester) async {
    final plannedStart = DateTime.now().toUtc().add(const Duration(days: 2));
    final source = _ScheduledFocusSource(
      context: _scheduledContext(
        originalStartsAt: plannedStart,
        originalEndsAt: plannedStart.add(const Duration(minutes: 30)),
        remainingMinutes: 20,
        sourceState: 'upcoming',
        canStart: false,
        blockingReason: 'fixed_commitment',
      ),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          profileLocalDateSourceProvider.overrideWithValue(const SessionProfileLocalDateSource(session: null)),
          appConfigProvider.overrideWithValue(_realConfig),
          focusSessionPageDataSourceProvider.overrideWithValue(source),
        ],
        child: const MaterialApp(
          home: Scaffold(
            body: FocusSessionPage(
              initialSourceKind: FocusScheduleSourceKind.plannerTaskBlock,
              initialSourceBlockId: 'f5000000-0000-4000-8000-000000000001',
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('20 min remaining'), findsOneWidget);
    expect(
      find.text('A fixed commitment overlaps this focus and recovery time.'),
      findsOneWidget,
    );
    expect(
      _selectedFocusDuration(tester),
      20,
    );
    expect(find.text('Custom duration'), findsOneWidget);
    expect(find.textContaining('This session starts now.'), findsNothing);
    _expectInlineConflictLiveRegion(tester);
    expect(
      tester
          .widget<FilledButton>(
            find.widgetWithText(FilledButton, 'Start focus session'),
          )
          .onPressed,
      isNull,
    );
    expect(tester.takeException(), isNull);
  });

  for (final remainingMinutes in [4, 0]) {
    testWidgets(
        'same scheduled source refresh clamps 20 to $remainingMinutes inline',
        (tester) async {
      final narrowLargeText = remainingMinutes == 4;
      await tester.binding.setSurfaceSize(
        narrowLargeText ? const Size(320, 568) : const Size(800, 1000),
      );
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final source = _ScheduledFocusSource();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            profileLocalDateSourceProvider.overrideWithValue(const SessionProfileLocalDateSource(session: null)),
            appConfigProvider.overrideWithValue(_realConfig),
            focusSessionPageDataSourceProvider.overrideWithValue(source),
          ],
          child: MaterialApp(
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: TextScaler.linear(narrowLargeText ? 2 : 1),
              ),
              child: child!,
            ),
            home: const Scaffold(
              body: FocusSessionPage(
                initialSourceKind: FocusScheduleSourceKind.plannerTaskBlock,
                initialSourceBlockId: 'f5000000-0000-4000-8000-000000000001',
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      if (narrowLargeText) {
        await tester.scrollUntilVisible(
          find.text('Custom'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(
          tester
              .widget<ChoiceChip>(find.widgetWithText(ChoiceChip, 'Custom'))
              .selected,
          isTrue,
        );
      } else {
        expect(_selectedFocusDuration(tester), 20);
      }

      source.context = _scheduledContext(
        remainingMinutes: remainingMinutes,
        sourceState: remainingMinutes == 0 ? 'completed' : 'partial',
        canStart: false,
        blockingReason: remainingMinutes == 0
            ? 'source_fully_credited'
            : 'source_remaining_too_short',
      );
      if (narrowLargeText) {
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.paused,
        );
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
      } else {
        await tester.widget<RefreshIndicator>(find.byType(RefreshIndicator)).onRefresh();
      }
      await tester.pumpAndSettle();

      expect(
        find.textContaining('$remainingMinutes min remaining'),
        findsOneWidget,
      );
      expect(find.byType(SegmentedButton<int>), findsNothing);
      expect(find.text('Custom duration'), findsNothing);
      expect(find.textContaining('This session starts now.'), findsNothing);
      _expectInlineConflictLiveRegion(tester);
      expect(
        tester
            .widget<FilledButton>(
              find.widgetWithText(FilledButton, 'Start focus session'),
            )
            .onPressed,
        isNull,
      );
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('future scheduled source starts now and retains its route block',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(800, 1000));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final plannedStart = DateTime.now().toUtc().add(const Duration(days: 2));
    final source = _ScheduledFocusSource(
      context: _scheduledContext(
        originalStartsAt: plannedStart,
        originalEndsAt: plannedStart.add(const Duration(minutes: 20)),
        remainingMinutes: 20,
        sourceState: 'upcoming',
      ),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          profileLocalDateSourceProvider.overrideWithValue(const SessionProfileLocalDateSource(session: null)),
          appConfigProvider.overrideWithValue(_realConfig),
          focusSessionPageDataSourceProvider.overrideWithValue(source),
          snapshotRefreshServiceProvider.overrideWithValue(
            _CountingSnapshotRefresh(),
          ),
        ],
        child: const MaterialApp(
          home: Scaffold(
            body: FocusSessionPage(
              initialSourceKind: FocusScheduleSourceKind.plannerTaskBlock,
              initialSourceBlockId: 'f5000000-0000-4000-8000-000000000001',
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey('focus-scheduled-origin')),
      findsOneWidget,
    );
    expect(find.textContaining('This session starts now.'), findsOneWidget);
    await tester.tap(find.text('Start focus session'));
    await tester.pumpAndSettle();

    expect(source.scheduledStarts, 1);
    expect(source.lastBlockId, 'f5000000-0000-4000-8000-000000000001');
    expect(source.lastPlannedMinutes, 20);
    expect(source.manualStarts, 0);
    expect(find.text('Focus active'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'exact terminal session opens reflection even outside recent history and with prompts off',
      (tester) async {
    final source = _ExactTerminalFocusSource();
    Widget page({String? sessionId}) => ProviderScope(
          overrides: [
            profileLocalDateSourceProvider.overrideWithValue(const SessionProfileLocalDateSource(session: null)),
            appConfigProvider.overrideWithValue(_realConfig),
            focusSessionPageDataSourceProvider.overrideWithValue(source),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: FocusSessionPage(initialSessionId: sessionId),
            ),
          ),
        );

    await tester.pumpWidget(page());
    await tester.pumpAndSettle();
    expect(find.text('Start a focus block'), findsOneWidget);

    await tester.pumpWidget(
      page(sessionId: 'f5000000-0000-4000-8000-000000000099'),
    );
    await tester.pumpAndSettle();

    expect(source.requestedSessionId, 'f5000000-0000-4000-8000-000000000099');
    expect(source.promptEnabledLoads, 2);
    expect(
      find.byKey(const ValueKey('focus-reflection-sheet')),
      findsOneWidget,
    );
    expect(find.text('How focused did the session feel?'), findsOneWidget);
  });
}

int? _selectedFocusDuration(WidgetTester tester) {
  final segmented = find.byType(SegmentedButton<int>);
  if (segmented.evaluate().isNotEmpty) {
    final selected =
        tester.widget<SegmentedButton<int>>(segmented).selected;
    return selected.isEmpty ? null : selected.single;
  }
  for (final minutes in [20, 25, 45, 50, 60, 90]) {
    final chip = find.widgetWithText(ChoiceChip, '$minutes min');
    if (chip.evaluate().isEmpty) {
      continue;
    }
    if (tester.widget<ChoiceChip>(chip).selected) {
      return minutes;
    }
  }
  final custom = find.widgetWithText(ChoiceChip, 'Custom');
  if (custom.evaluate().isNotEmpty && tester.widget<ChoiceChip>(custom).selected) {
    for (final text in tester.widgetList<Text>(find.byType(Text))) {
      final match = RegExp(r'^(\d+) min focus').firstMatch(text.data ?? '');
      if (match != null) return int.parse(match.group(1)!);
    }
  }
  return null;
}

void _expectInlineConflictLiveRegion(WidgetTester tester) {
  final conflict = find.byKey(const ValueKey('focus-start-inline-conflict'));
  expect(conflict, findsOneWidget);
  final semantics = tester.widgetList<Semantics>(
    find.ancestor(of: conflict, matching: find.byType(Semantics)),
  );
  expect(
    semantics.any((widget) => widget.properties.liveRegion == true),
    isTrue,
  );
}

const _realConfig = AppConfig(
  environment: 'test',
  supabaseUrl: 'http://localhost:54321',
  supabaseAnonKey: 'test-anon-key',
  aiServiceBaseUrl: 'http://localhost:8000',
  useMockData: false,
);

class _FailOnceFocusSource extends FocusSessionSupabaseDataSource {
  _FailOnceFocusSource()
      : super(
          SupabaseClient(
            'http://localhost:54321',
            'test-anon-key',
            authOptions: const AuthClientOptions(autoRefreshToken: false),
          ),
        );

  int activeLoads = 0;

  @override
  Future<FocusSession?> fetchActiveSession() async {
    activeLoads += 1;
    if (activeLoads == 1) {
      throw StateError('account read failed');
    }
    return null;
  }

  @override
  Future<List<FocusSession>> fetchRecentSessions({int limit = 10}) async {
    return const [];
  }

  @override
  Future<List<FocusTargetOption>> fetchAvailableTargets() async {
    return const [];
  }

  @override
  Future<StudyFocusSettings?> fetchStudyFocusSettings() async => null;
}

class _DelayedResumeFocusSource extends _ActiveFocusSource {
  Completer<FocusSession?>? pending;
  int reads = 0;

  @override
  Future<FocusSession?> fetchActiveSession() {
    reads++;
    return pending?.future ?? super.fetchActiveSession();
  }
}

class _ActiveFocusSource extends FocusSessionSupabaseDataSource {
  _ActiveFocusSource()
      : super(
          SupabaseClient(
            'http://localhost:54321',
            'test-anon-key',
            authOptions: const AuthClientOptions(autoRefreshToken: false),
          ),
        );

  static final _startedAt = DateTime.utc(2026, 7, 13, 8, 30);

  @override
  Future<FocusSession?> fetchActiveSession() async {
    return FocusSession(
      id: 'focus-active',
      status: FocusSessionStatus.active,
      startedAt: _startedAt,
      plannedMinutes: 50,
      label: 'Prepare the weekly review',
      updatedAt: _startedAt,
    );
  }

  @override
  Future<List<FocusSession>> fetchRecentSessions({int limit = 10}) async {
    return const [];
  }

  @override
  Future<List<FocusTargetOption>> fetchAvailableTargets() async {
    return const [];
  }
}

class _ActiveWithBrokenRouteContextFocusSource extends _ActiveFocusSource {
  int scheduledContextLoads = 0;
  int exactSessionLoads = 0;

  @override
  Future<FocusSession> fetchSessionById(String sessionId) async {
    exactSessionLoads += 1;
    throw StateError('terminal session was removed');
  }

  @override
  Future<FocusStartContext> fetchScheduledStartContext({
    required FocusScheduleSourceKind sourceKind,
    required String blockId,
  }) async {
    scheduledContextLoads += 1;
    throw StateError('source plan is stale');
  }
}

class _TargetRemovedOnReloadFocusSource extends FocusSessionSupabaseDataSource {
  _TargetRemovedOnReloadFocusSource()
      : super(
          SupabaseClient(
            'http://localhost:54321',
            'test-anon-key',
            authOptions: const AuthClientOptions(autoRefreshToken: false),
          ),
        );

  int targetLoads = 0;

  @override
  Future<FocusSession?> fetchActiveSession() async => null;

  @override
  Future<List<FocusSession>> fetchRecentSessions({int limit = 10}) async =>
      const [];

  @override
  Future<List<FocusTargetOption>> fetchAvailableTargets() async {
    targetLoads += 1;
    if (targetLoads > 1) {
      return const [];
    }
    return const [
      FocusTargetOption(
        kind: FocusTargetKind.task,
        id: 'task-1',
        title: 'Prepare the plan',
      ),
    ];
  }
}

class _LongTargetFocusSource extends FocusSessionSupabaseDataSource {
  _LongTargetFocusSource()
      : super(
          SupabaseClient(
            'http://localhost:54321',
            'test-anon-key',
            authOptions: const AuthClientOptions(autoRefreshToken: false),
          ),
        );

  @override
  Future<FocusSession?> fetchActiveSession() async => null;

  @override
  Future<List<FocusSession>> fetchRecentSessions({int limit = 10}) async =>
      const [];

  @override
  Future<List<FocusTargetOption>> fetchAvailableTargets() async => const [
        FocusTargetOption(
          kind: FocusTargetKind.task,
          id: 'long-task',
          title: 'A very long focus target that must remain inside the field',
        ),
      ];

  @override
  Future<StudyFocusSettings?> fetchStudyFocusSettings() async => null;
}

class _PendingStartFocusSource extends FocusSessionSupabaseDataSource {
  _PendingStartFocusSource()
      : super(
          SupabaseClient(
            'http://localhost:54321',
            'test-anon-key',
            authOptions: const AuthClientOptions(autoRefreshToken: false),
          ),
        );

  final _start = Completer<FocusSession>();

  @override
  Future<FocusSession?> fetchActiveSession() async => null;

  @override
  Future<List<FocusSession>> fetchRecentSessions({int limit = 10}) async =>
      const [];

  @override
  Future<List<FocusTargetOption>> fetchAvailableTargets() async => const [];

  @override
  Future<StudyFocusSettings?> fetchStudyFocusSettings() async => null;

  @override
  Future<FocusSession> startSession({
    required String sessionId,
    required FocusStartDraft draft,
  }) =>
      _start.future;

  void completeStart() {
    final now = DateTime.utc(2026, 7, 13, 8, 30);
    _start.complete(
      FocusSession(
        id: 'focus-started',
        status: FocusSessionStatus.active,
        startedAt: now,
        plannedMinutes: 25,
        updatedAt: now,
      ),
    );
  }
}

class _StudyFocusSource extends FocusSessionSupabaseDataSource {
  _StudyFocusSource()
      : super(
          SupabaseClient(
            'http://localhost:54321',
            'test-anon-key',
            authOptions: const AuthClientOptions(autoRefreshToken: false),
          ),
        );

  FocusSession? active;
  int startCalls = 0;
  FocusStartDraft? lastDraft;

  @override
  Future<FocusSession?> fetchActiveSession() async => active;

  @override
  Future<List<FocusSession>> fetchRecentSessions({int limit = 10}) async {
    final start = DateTime.utc(2026, 7, 12, 9);
    return [
      FocusSession(
        id: 'recent-completed',
        status: FocusSessionStatus.completed,
        startedAt: start,
        endedAt: start.add(const Duration(minutes: 30)),
        plannedMinutes: 30,
        actualMinutes: 30,
        updatedAt: start.add(const Duration(minutes: 30)),
      ),
    ];
  }

  @override
  Future<List<FocusTargetOption>> fetchAvailableTargets() async => const [];

  @override
  Future<StudyFocusSettings?> fetchStudyFocusSettings() async {
    return StudyFocusSettings(
      focusMinutes: 45,
      recoveryMinutes: 10,
      setupRevision: 3,
      preparationItems: const [
        FocusPreparationItem(
          key: '4abc0000-0000-4000-8000-000000000001',
          label: 'Water',
          active: true,
        ),
        FocusPreparationItem(
          key: '5abc0000-0000-4000-8000-000000000002',
          label: 'Study materials',
          active: true,
        ),
      ],
    );
  }

  @override
  Future<FocusSession> startSession({
    required String sessionId,
    required FocusStartDraft draft,
  }) async {
    startCalls += 1;
    lastDraft = draft;
    final now = DateTime.now();
    active = FocusSession(
      id: sessionId,
      status: FocusSessionStatus.active,
      startedAt: now,
      plannedMinutes: draft.plannedMinutes,
      recoveryMinutes: draft.recoveryMinutes,
      label: draft.label,
      updatedAt: now,
    );
    return active!;
  }
}

class _FailOnceStudySettingsSource extends _StudyFocusSource {
  int studyLoads = 0;

  @override
  Future<StudyFocusSettings?> fetchStudyFocusSettings() {
    studyLoads += 1;
    if (studyLoads == 1) {
      throw StateError('Study Setup read failed');
    }
    return super.fetchStudyFocusSettings();
  }
}

class _UnavailableStudySettingsSource extends _StudyFocusSource {
  @override
  Future<StudyFocusSettings?> fetchStudyFocusSettings() {
    throw StateError('Study Setup read failed');
  }
}

class _RecoveryFocusSource extends FocusSessionSupabaseDataSource {
  _RecoveryFocusSource()
      : super(
          SupabaseClient(
            'http://localhost:54321',
            'test-anon-key',
            authOptions: const AuthClientOptions(autoRefreshToken: false),
          ),
        );

  @override
  Future<FocusSession?> fetchActiveSession() async => null;

  @override
  Future<List<FocusSession>> fetchRecentSessions({int limit = 10}) async {
    final endedAt = DateTime.now().subtract(const Duration(minutes: 1));
    final startedAt = endedAt.subtract(const Duration(minutes: 29));
    return [
      FocusSession(
        id: 'completed-with-recovery',
        status: FocusSessionStatus.completed,
        startedAt: startedAt,
        endedAt: endedAt,
        plannedMinutes: 30,
        recoveryMinutes: 10,
        actualMinutes: 29,
        updatedAt: endedAt,
      ),
    ];
  }

  @override
  Future<List<FocusTargetOption>> fetchAvailableTargets() async => const [];

  @override
  Future<StudyFocusSettings?> fetchStudyFocusSettings() async => null;
}

class _ScheduledFocusSource extends FocusSessionSupabaseDataSource {
  _ScheduledFocusSource({FocusStartContext? context})
      : context = context ?? _scheduledContext(),
        super(
          SupabaseClient(
            'http://localhost:54321',
            'test-anon-key',
            authOptions: const AuthClientOptions(autoRefreshToken: false),
          ),
        );

  FocusStartContext context;
  FocusSession? active;
  int scheduledStarts = 0;
  int manualStarts = 0;
  String? lastBlockId;
  int? lastPlannedMinutes;

  @override
  Future<FocusSession?> fetchActiveSession() async => active;

  @override
  Future<List<FocusSession>> fetchRecentSessions({int limit = 10}) async =>
      const [];

  @override
  Future<List<FocusTargetOption>> fetchAvailableTargets() async => const [];

  @override
  Future<StudyFocusSettings?> fetchStudyFocusSettings() async => null;

  @override
  Future<bool> fetchFocusReflectionPromptEnabled() async => false;

  @override
  Future<FocusStartContext> fetchScheduledStartContext({
    required FocusScheduleSourceKind sourceKind,
    required String blockId,
  }) async =>
      context;

  @override
  Future<FocusSession> startSession({
    required String sessionId,
    required FocusStartDraft draft,
  }) async {
    manualStarts += 1;
    throw StateError('manual start must not be used');
  }

  @override
  Future<FocusSession> startScheduledSession({
    required String sessionId,
    required FocusScheduleSourceKind sourceKind,
    required String blockId,
    required int plannedMinutes,
  }) async {
    scheduledStarts += 1;
    lastBlockId = blockId;
    lastPlannedMinutes = plannedMinutes;
    final now = DateTime.now();
    active = FocusSession(
      id: sessionId,
      status: FocusSessionStatus.active,
      startedAt: now,
      plannedMinutes: plannedMinutes,
      recoveryMinutes: 10,
      label: 'Read the assigned chapter',
      targetKind: FocusTargetKind.task,
      targetId: 'f5000000-0000-4000-8000-000000000002',
      updatedAt: now,
    );
    return active!;
  }
}

FocusStartContext _scheduledContext({
  DateTime? originalStartsAt,
  DateTime? originalEndsAt,
  int remainingMinutes = 20,
  String sourceState = 'partial',
  bool canStart = true,
  String? blockingReason,
  String targetId = 'f5000000-0000-4000-8000-000000000002',
}) {
  return FocusStartContext(
    sourceKind: FocusScheduleSourceKind.plannerTaskBlock,
    blockId: 'f5000000-0000-4000-8000-000000000001',
    target: FocusTargetOption(
      kind: FocusTargetKind.task,
      id: targetId,
      title: 'Read the assigned chapter',
    ),
    originalStartsAt: originalStartsAt ?? DateTime.utc(2026, 8, 1, 8),
    originalEndsAt: originalEndsAt ?? DateTime.utc(2026, 8, 1, 8, 30),
    recoveryMinutes: 10,
    remainingMinutes: remainingMinutes,
    sourceState: sourceState,
    canStart: canStart,
    blockingReason: blockingReason,
  );
}

class _ExactTerminalFocusSource extends FocusSessionSupabaseDataSource {
  _ExactTerminalFocusSource()
      : super(
          SupabaseClient(
            'http://localhost:54321',
            'test-anon-key',
            authOptions: const AuthClientOptions(autoRefreshToken: false),
          ),
        );

  String? requestedSessionId;
  int promptEnabledLoads = 0;

  @override
  Future<FocusSession?> fetchActiveSession() async => null;

  @override
  Future<List<FocusSession>> fetchRecentSessions({int limit = 10}) async =>
      const [];

  @override
  Future<List<FocusTargetOption>> fetchAvailableTargets() async => const [];

  @override
  Future<StudyFocusSettings?> fetchStudyFocusSettings() async => null;

  @override
  Future<FocusSession> fetchSessionById(String sessionId) async {
    requestedSessionId = sessionId;
    final start = DateTime.utc(2026, 7, 1, 9);
    return FocusSession(
      id: sessionId,
      status: FocusSessionStatus.completed,
      startedAt: start,
      endedAt: start.add(const Duration(minutes: 25)),
      plannedMinutes: 25,
      actualMinutes: 25,
      label: 'Older exact session',
      updatedAt: start.add(const Duration(minutes: 25)),
    );
  }

  @override
  Future<Map<String, FocusReflection>> fetchReflectionsForSessions(
    Iterable<FocusSession> sessions,
  ) async =>
      const {};

  @override
  Future<bool> fetchFocusReflectionPromptEnabled() async {
    promptEnabledLoads += 1;
    return false;
  }
}

class _CountingSnapshotRefresh implements SnapshotRefreshService {
  int focusCalls = 0;

  @override
  Future<void> refreshDailyAfterUserSignal({String? targetDate}) async {
    focusCalls += 1;
  }
}

class _BlockingSnapshotRefresh extends _CountingSnapshotRefresh {
  final Completer<void> _completer = Completer<void>();

  @override
  Future<void> refreshDailyAfterUserSignal({String? targetDate}) {
    focusCalls += 1;
    return _completer.future;
  }
}

class _TerminalPromptFocusSource extends FocusSessionSupabaseDataSource {
  _TerminalPromptFocusSource({required this.recoveryMinutes})
      : super(
          SupabaseClient(
            'http://localhost:54321',
            'test-anon-key',
            authOptions: const AuthClientOptions(autoRefreshToken: false),
          ),
        ) {
    final now = DateTime.now().subtract(const Duration(minutes: 25));
    _active = FocusSession(
      id: 'prompt-session',
      status: FocusSessionStatus.active,
      startedAt: now,
      plannedMinutes: 25,
      recoveryMinutes: recoveryMinutes,
      updatedAt: now,
    );
  }

  final int recoveryMinutes;
  FocusSession? _active;
  FocusSession? _terminal;
  FocusReflection? _reflection;
  int finishCalls = 0;
  int abandonCalls = 0;
  FocusReflectionDraft? savedDraft;

  @override
  Future<FocusSession?> fetchActiveSession() async => _active;

  @override
  Future<List<FocusSession>> fetchRecentSessions({int limit = 10}) async =>
      [if (_terminal != null) _terminal!];

  @override
  Future<List<FocusTargetOption>> fetchAvailableTargets() async => const [];

  @override
  Future<Map<String, FocusReflection>> fetchReflectionsForSessions(
    Iterable<FocusSession> sessions,
  ) async =>
      _reflection == null
          ? const {}
          : {_reflection!.focusSessionId: _reflection!};

  @override
  Future<bool> fetchFocusReflectionPromptEnabled() async => true;

  @override
  Future<FocusSession> finishSession(String sessionId) async {
    finishCalls += 1;
    return _end(FocusSessionStatus.completed);
  }

  @override
  Future<FocusSession> abandonSession(String sessionId) async {
    abandonCalls += 1;
    return _end(FocusSessionStatus.abandoned);
  }

  FocusSession _end(FocusSessionStatus status) {
    final active = _active!;
    final endedAt = active.startedAt.add(const Duration(minutes: 25));
    _terminal = FocusSession(
      id: active.id,
      status: status,
      startedAt: active.startedAt,
      endedAt: endedAt,
      plannedMinutes: active.plannedMinutes,
      recoveryMinutes: active.recoveryMinutes,
      actualMinutes: 25,
      label: active.label,
      updatedAt: endedAt,
    );
    _active = null;
    return _terminal!;
  }

  @override
  Future<FocusReflection> saveReflection({
    required FocusSession session,
    required FocusReflectionDraft draft,
    FocusReflection? existing,
  }) async {
    savedDraft = draft;
    final now = DateTime.now();
    _reflection = FocusReflection(
      focusSessionId: session.id,
      focusQuality: draft.focusQuality,
      usefulProgress: draft.usefulProgress,
      obstacles: draft.obstacles,
      createdAt: now,
      updatedAt: now,
    );
    return _reflection!;
  }

  @override
  Future<void> deleteReflection(FocusReflection reflection) async {
    _reflection = null;
  }
}

class _PhoneFocusSource extends _StudyFocusSource {
  @override
  Future<StudyFocusSettings?> fetchStudyFocusSettings() async => null;
}

class _FocusPhoneDevice extends PhoneLockGateway {
  int starts = 0;
  bool failOnce = false;
  String? requestId;
  DateTime? endsAt;
  @override
  Future<PhoneLockStatus> status() async => const PhoneLockStatus(
    active: false,
    id: '',
    mode: 'timer',
    ready: true,
    nfcAvailable: true,
    nfcEnrolled: true,
  );
  @override
  Future<PhoneLockStatus> start(
    PhoneLockOptions options,
    String requestId, {
    DateTime? focusEndsAt,
  }) async {
    starts++;
    this.requestId = requestId;
    endsAt = focusEndsAt;
    if (failOnce && starts == 1) throw StateError('Native save failed');
    return PhoneLockStatus(
      active: true,
      id: requestId,
      mode: options.mode,
      ready: true,
      nfcAvailable: true,
      nfcEnrolled: true,
    );
  }
}

class _OpenEndFocusSource extends _PhoneFocusSource {
  bool finished = false;
  @override
  Future<FocusSession> startSession({required String sessionId, required FocusStartDraft draft}) async {
    await super.startSession(sessionId: sessionId, draft: draft);
    final start = DateTime.now().subtract(const Duration(minutes: 23, seconds: 41));
    return active = FocusSession(id: sessionId, status: FocusSessionStatus.active, startedAt: start, plannedMinutes: null, updatedAt: start);
  }
  @override
  Future<bool> fetchFocusReflectionPromptEnabled() async => false;
  @override
  Future<FocusSession> finishSession(String sessionId) async {
    final current = active!;
    final end = DateTime.now();
    finished = true; active = null;
    return FocusSession(id: current.id, status: FocusSessionStatus.completed, startedAt: current.startedAt, endedAt: end, plannedMinutes: null, actualMinutes: end.difference(current.startedAt).inMinutes, updatedAt: end);
  }
}
