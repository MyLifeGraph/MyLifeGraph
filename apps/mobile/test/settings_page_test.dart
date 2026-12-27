import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_life_graph/core/config/app_config.dart';
import 'package:my_life_graph/core/feedback/app_haptics.dart';
import 'package:my_life_graph/core/theme/app_theme.dart';
import 'package:my_life_graph/core/theme/app_icons.dart';
import 'package:my_life_graph/core/theme/app_theme_selection_provider.dart';
import 'package:my_life_graph/core/theme/app_visual_tokens.dart';
import 'package:my_life_graph/features/settings/presentation/pages/settings_page.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'support/ui_catalog_capture.dart';

void main() {
  if (captureUiCatalog) {
    testWidgets('catalog compact settings', (tester) async {
      await loadCatalogFonts();
      SharedPreferences.setMockInitialValues({
        'auth_guest_active': true,
        'auth_guest_onboarding_done': true,
        'auth_guest_name': 'Review Guest',
        'app_theme_mode': 'liquidGlass',
      });
      tester.view.physicalSize = const Size(390, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [appConfigProvider.overrideWithValue(_testConfig)],
          child: const _ThemeAwareSettingsApp(),
        ),
      );
      await captureCatalog(tester, 'settings-top');
      final scrollable = find.byType(Scrollable).first;
      await _revealText(tester, 'Appearance', scrollable);
      await captureCatalog(tester, 'settings-account');
      expect(tester.takeException(), isNull);
    });
  }
  for (final outcome in ['success', 'unavailable', 'error']) {
    testWidgets('website opens externally: $outcome', (tester) async {
      SharedPreferences.setMockInitialValues({
        'auth_guest_active': true,
        'auth_guest_onboarding_done': true,
      });
      const channel = MethodChannel('plugins.flutter.io/url_launcher');
      final calls = <MethodCall>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (
        call,
      ) async {
        calls.add(call);
        if (outcome == 'error') throw PlatformException(code: 'unavailable');
        return outcome == 'success';
      });
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          channel,
          null,
        ),
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [appConfigProvider.overrideWithValue(_testConfig)],
          child: const _ThemeAwareSettingsApp(),
        ),
      );
      await tester.pumpAndSettle();
      final scrollable = find
          .descendant(
            of: find.byType(CustomScrollView),
            matching: find.byType(Scrollable),
          )
          .first;
      await _revealText(tester, 'About MyLifeGraph', scrollable);
      await tester.tap(find.text('About MyLifeGraph'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Website'));
      expect(calls, isEmpty);
      await tester.tap(
        find.byKey(const ValueKey('product-website-setting-entry')),
      );
      await tester.pumpAndSettle();
      expect(calls, hasLength(1));
      expect(calls.single.method, 'launch');
      expect(
        calls.single.arguments['url'],
        'https://mylifegraph-website.vercel.app/',
      );
      expect(calls.single.arguments['useWebView'], isFalse);
      expect(calls.single.arguments['useSafariVC'], isFalse);
      expect(find.byType(SettingsPage), findsOneWidget);
      expect(
        find.text('Could not open website. Try again.'),
        outcome == 'success' ? findsNothing : findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('settings exposes only truthful session controls', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'auth_guest_active': true,
      'auth_guest_onboarding_done': true,
      'auth_guest_name': 'Review Guest',
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [appConfigProvider.overrideWithValue(_testConfig)],
        child: const _ThemeAwareSettingsApp(),
      ),
    );
    await tester.pumpAndSettle();
    final pageScrollable = find
        .descendant(
          of: find.byType(CustomScrollView),
          matching: find.byType(Scrollable),
        )
        .first;

    expect(find.text('Review Guest'), findsOneWidget);
    expect(find.text('guest@personal-coach.local'), findsNothing);
    await tester.tap(find.byKey(const ValueKey('settings-profile-expansion')));
    await tester.pumpAndSettle();
    expect(find.text('Review Guest'), findsOneWidget);
    expect(find.text('guest@personal-coach.local'), findsOneWidget);
    expect(find.textContaining('Device local ('), findsOneWidget);
    expect(find.text('Local dates follow this device'), findsOneWidget);
    expect(
      find.textContaining('no account timezone is stored'),
      findsOneWidget,
    );
    expect(find.text('Local guest'), findsOneWidget);
    expect(find.text('Profile'), findsOneWidget);
    expect(find.byKey(const ValueKey('global-header-settings')), findsNothing);
    expect(find.text('Planning & focus'), findsNothing);
    await tester.dragFrom(const Offset(2, 250), const Offset(620, 0));
    await tester.pumpAndSettle();
    expect(find.text('Planning & focus'), findsOneWidget);
    final locks = tester.widgetList<Icon>(find.byIcon(AppIcons.lockOutline));
    expect(locks.length, greaterThanOrEqualTo(3));
    expect(locks.map((icon) => icon.size), everyElement(20.0));
    expect(
      tester.getTopLeft(find.text('Personal learning')).dx,
      tester.getTopLeft(find.text('Daily preparation budget')).dx,
    );
    final field = find.byKey(const ValueKey('settings-search'));
    await tester.enterText(field, 'streak');
    await tester.pumpAndSettle();
    expect(find.text('Streak reminders'), findsNothing);
    expect(find.textContaining('No results'), findsOneWidget);
    await tester.enterText(field, 'NFC');
    await tester.pumpAndSettle();
    expect(find.text('App blocking'), findsNothing);
    await tester.tap(find.byTooltip('Clear search'));
    await tester.pumpAndSettle();
    await _revealText(tester, 'Daily preparation budget', pageScrollable);
    expect(
      find.byKey(const ValueKey('daily-preparation-budget-setting')),
      findsOneWidget,
    );
    await _revealText(tester, 'In-app reminders', pageScrollable);
    expect(find.text('Connections'), findsOneWidget);
    expect(find.byKey(const ValueKey('settings-inbox-entry')), findsNothing);
    expect(find.text('In-app reminders'), findsOneWidget);
    await _revealText(tester, 'Personal learning', pageScrollable);
    expect(find.text('Personal learning'), findsOneWidget);
    await _revealText(tester, 'Calendar import', pageScrollable);
    expect(find.text('Calendar import'), findsOneWidget);
    expect(find.textContaining('Coach'), findsNothing);
    expect(find.text('.ics'), findsOneWidget);
    expect(
      find.text('Locked options need a synced account.', skipOffstage: false),
      findsOneWidget,
    );

    await _revealText(tester, 'Privacy & data', pageScrollable);
    await tester.tap(find.text('Privacy & data'));
    await tester.pumpAndSettle();
    expect(find.text('Privacy & data'), findsOneWidget);
    expect(find.text('Export data'), findsOneWidget);
    await tester.ensureVisible(find.text('Delete account'));
    expect(find.text('Delete account'), findsOneWidget);
    expect(
      find.descendant(
        of: find.widgetWithText(ListTile, 'Delete account'),
        matching: find.byIcon(AppIcons.lockOutline),
      ),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const ValueKey('app-page-back')));
    await tester.pumpAndSettle();
    expect(find.text('Alert rules'), findsNothing);
    expect(find.text('Coach behavior'), findsNothing);
    expect(find.text('Personal memory'), findsNothing);
    expect(find.text('Biometric app lock'), findsNothing);

    await _revealText(tester, 'Appearance', pageScrollable);
    expect(find.text('Liquid Glass'), findsOneWidget);
    await _revealText(tester, 'Haptic feedback', pageScrollable);
    final hapticSwitch = find.byKey(const ValueKey('haptic-feedback-setting'));
    expect(tester.widget<SwitchListTile>(hapticSwitch).value, isTrue);
    await tester.tap(find.text('Haptic feedback'));
    await tester.pumpAndSettle();
    expect(tester.widget<SwitchListTile>(hapticSwitch).value, isFalse);
    expect(
      (await SharedPreferences.getInstance()).getBool(
        AppHapticsController.preferenceKey,
      ),
      isFalse,
    );
    await _revealText(tester, 'About MyLifeGraph', pageScrollable);
    await tester.tap(find.text('About MyLifeGraph'));
    await tester.pumpAndSettle();
    expect(find.text('test · v0.1.0-pilot.0 · 0123456789ab'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('app-page-back')));
    await tester.pumpAndSettle();
    await _revealText(tester, 'Appearance', pageScrollable);
    final appearance = find.byKey(const ValueKey('appearance-setting-entry'));
    final rowHeight = tester.getSize(appearance).height;
    expect(tester.widget<ListTile>(appearance).subtitle, isNotNull);
    final position = tester.state<ScrollableState>(pageScrollable).position;
    final offset = position.pixels;
    expect(offset, greaterThan(0));
    await tester.tap(find.text('Appearance'));
    await tester.pumpAndSettle();
    expect(find.text('Appearance'), findsOneWidget);
    expect(find.text('Calm dark tones'), findsOneWidget);
    expect(find.text('Dark glass · Default'), findsOneWidget);
    expect(find.text('Liquid Glass Legacy'), findsOneWidget);
    expect(find.text('Bright neutral'), findsOneWidget);
    expect(find.text('Animated violet and cyan'), findsOneWidget);
    await tester.ensureVisible(
      find.byKey(const ValueKey('appearance-option-space')),
    );
    await tester.tap(find.byKey(const ValueKey('appearance-option-space')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('app-page-back')));
    await tester.pumpAndSettle();
    expect(
      tester.state<ScrollableState>(pageScrollable).position.pixels,
      offset,
    );
    expect(find.text('Space'), findsOneWidget);
    expect(tester.getSize(appearance).height, rowHeight);
    expect(
      Theme.of(
        tester.element(find.byKey(const ValueKey('appearance-setting-entry'))),
      ).extension<AppVisualTokens>()?.background,
      AppVisualTokens.space.background,
    );
    final preferencesAfterTheme = await SharedPreferences.getInstance();
    expect(preferencesAfterTheme.getString('app_theme_mode'), 'space');

    await tester.tap(find.text('Appearance'));
    await tester.pumpAndSettle();
    final glass = find.byKey(const ValueKey('appearance-option-liquidGlass'));
    await tester.ensureVisible(glass);
    await tester.tap(glass);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('app-page-back')));
    await tester.pumpAndSettle();
    expect(
      tester.state<ScrollableState>(pageScrollable).position.pixels,
      offset,
    );
    expect(find.text('Liquid Glass'), findsOneWidget);
    expect(preferencesAfterTheme.getString('app_theme_mode'), 'liquidGlass');
    await tester.tap(find.text('Appearance'));
    await tester.pumpAndSettle();
    final legacy = find.byKey(
      const ValueKey('appearance-option-liquidGlassLegacy'),
    );
    await tester.ensureVisible(legacy);
    await tester.tap(legacy);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('app-page-back')));
    await tester.pumpAndSettle();
    expect(find.text('Liquid Glass Legacy'), findsOneWidget);
    expect(tester.getSize(appearance).height, rowHeight);
    expect(
      preferencesAfterTheme.getString('app_theme_mode'),
      'liquidGlassLegacy',
    );

    await _revealText(tester, 'Sign out', pageScrollable);
    expect(find.text('Sign out'), findsOneWidget);
    await tester.tap(find.text('Sign out'));
    await tester.pumpAndSettle();
    final preferences = await SharedPreferences.getInstance();
    expect(preferences.getBool('auth_guest_active'), isFalse);
  });

  testWidgets('appearance detail fits 320 px at 200 percent text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 4000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({
      'app_theme_mode': 'dark',
      'auth_guest_active': true,
      'auth_guest_onboarding_done': true,
      'auth_guest_name': 'Review Guest',
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [appConfigProvider.overrideWithValue(_testConfig)],
        child: MaterialApp(
          theme: AppTheme.dark,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: const TextScaler.linear(2)),
            child: child!,
          ),
          home: const Scaffold(body: SettingsPage()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final pageScrollable = find
        .descendant(
          of: find.byType(CustomScrollView),
          matching: find.byType(Scrollable),
        )
        .first;
    await _revealText(tester, 'Appearance', pageScrollable);
    await tester.tap(find.text('Appearance'));
    tester.view.physicalSize = const Size(320, 720);
    await tester.pumpAndSettle();

    expect(find.text('Appearance'), findsOneWidget);
    for (final key in const [
      'dark',
      'light',
      'space',
      'liquidGlass',
      'liquidGlassLegacy',
    ]) {
      expect(find.byKey(ValueKey('appearance-option-$key')), findsOneWidget);
    }
    final glassOption = find.byKey(
      const ValueKey('appearance-option-liquidGlass'),
    );
    await tester.ensureVisible(glassOption);
    await tester.tap(glassOption);
    await tester.pumpAndSettle();
    expect(
      (await SharedPreferences.getInstance()).getString('app_theme_mode'),
      'liquidGlass',
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'failed appearance persistence rolls back and reports the error',
    (tester) async {
      SharedPreferences.setMockInitialValues({
        'auth_guest_active': true,
        'auth_guest_onboarding_done': true,
        'auth_guest_name': 'Review Guest',
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appConfigProvider.overrideWithValue(_testConfig),
            appThemeSelectionStoreProvider.overrideWithValue(
              const _FailingThemeSelectionStore(),
            ),
          ],
          child: const _ThemeAwareSettingsApp(),
        ),
      );
      await tester.pumpAndSettle();
      final pageScrollable = find
          .descendant(
            of: find.byType(CustomScrollView),
            matching: find.byType(Scrollable),
          )
          .first;
      await _revealText(tester, 'Appearance', pageScrollable);
      await tester.tap(find.text('Appearance'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byKey(const ValueKey('appearance-option-space')),
      );
      await tester.tap(find.byKey(const ValueKey('appearance-option-space')));
      await tester.pumpAndSettle();

      expect(find.text('Dark'), findsOneWidget);
      expect(
        find.text('Could not save the appearance setting. Try again.'),
        findsOneWidget,
      );
    },
  );
}

const _testConfig = AppConfig(
  environment: 'test',
  supabaseUrl: '',
  supabaseAnonKey: '',
  aiServiceBaseUrl: 'http://localhost:8000',
  appBuildSha: '0123456789abcdef0123456789abcdef01234567',
  appReleaseTag: 'v0.1.0-pilot.0',
  useMockData: true,
);

class _FailingThemeSelectionStore implements AppThemeSelectionStore {
  const _FailingThemeSelectionStore();

  @override
  Future<AppThemeId?> read() async => AppThemeId.dark;

  @override
  Future<void> write(AppThemeId id) =>
      Future<void>.error(StateError('write failed'));
}

class _ThemeAwareSettingsApp extends ConsumerWidget {
  const _ThemeAwareSettingsApp();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selection = ref.watch(appThemeSelectionProvider);
    return MaterialApp(
      theme: AppTheme.resolve(selection),
      home: const Scaffold(body: SettingsPage()),
    );
  }
}

Future<void> _revealText(
  WidgetTester tester,
  String text,
  Finder pageScrollable,
) async {
  final target = find.text(text, skipOffstage: false);
  for (var attempt = 0; attempt < 30 && target.evaluate().isEmpty; attempt++) {
    await tester.drag(pageScrollable, const Offset(0, -180));
    await tester.pump();
  }
  expect(target, findsWidgets);
  await Scrollable.ensureVisible(tester.element(target.first), alignment: 0.5);
  await tester.pumpAndSettle();
}
