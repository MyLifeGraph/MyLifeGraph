import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_life_graph/core/theme/app_theme.dart';
import 'package:my_life_graph/core/widgets/app_backdrop.dart';
import 'package:my_life_graph/features/focus_protection/application/blocking_gateway.dart';
import 'package:my_life_graph/features/focus_protection/domain/focus_protection.dart';
import 'package:my_life_graph/features/focus_protection/application/phone_lock_gateway.dart';
import 'package:my_life_graph/features/focus_protection/application/focus_protection_gateway.dart';
import 'package:my_life_graph/features/focus_protection/presentation/pages/focus_protection_settings_page.dart';
import 'package:my_life_graph/features/focus_protection/domain/phone_lock.dart';
import 'package:my_life_graph/features/focus_protection/presentation/pages/phone_lock_page.dart';
import 'support/ui_catalog_capture.dart';

class Device extends PhoneLockGateway {
  int writes = 0, controls = 0;
  bool ready = true, nfc = true, fail = false;
  bool? protection, accessibility, phoneAvailable;
  Completer<void>? controlGate;
  PhoneLockOptions? saved;
  PhoneLockStatus value = const PhoneLockStatus(
    active: false,
    id: '',
    mode: 'timer',
    ready: true,
    nfcAvailable: true,
    nfcEnrolled: true,
  );
  @override
  Future<PhoneLockStatus> status() async => value.active
      ? value
      : PhoneLockStatus(
          active: false,
          id: '',
          mode: 'timer',
          ready: ready,
          nfcAvailable: nfc,
          nfcEnrolled: nfc,
          protectionEnabled: protection,
          accessibilityEnabled: accessibility,
          phoneAvailable: phoneAvailable,
        );
  @override
  Future<PhoneLockStatus> start(
    PhoneLockOptions options,
    String requestId, {
    DateTime? focusEndsAt,
  }) async {
    writes++;
    saved = options;
    if (fail) throw StateError('persist failed');
    return value = PhoneLockStatus(
      active: true,
      id: requestId,
      mode: options.mode,
      ready: true,
      nfcAvailable: true,
      nfcEnrolled: true,
      remainingMs: 2700000,
    );
  }

  @override
  Future<void> control({bool scan = false}) async {
    controls++;
    await controlGate?.future;
  }

  @override
  Future<void> phone() async {}
}

class _PhoneAccess extends UnsupportedFocusProtectionGateway {
  FocusProtectionConfiguration configuration =
      FocusProtectionConfiguration.disabled().copyWith(
        enabled: true,
        blockSelectedApps: true,
        selectedPackages: {'original.selection'},
        consentVersions: {
          focusProtectionAccessibilityConsent: focusProtectionConsentVersion,
        },
      );
  int saves = 0;
  bool reject = false;
  bool unknown = false;
  bool locked = false;
  bool failSave = false;

  @override
  Future<FocusProtectionStatus> readStatus() async => FocusProtectionStatus(
    platformSupported: true,
    accessibilityEnabled: true,
    notificationPolicyGranted: false,
    configurationKnown: !unknown,
    configuration: configuration,
    lease: locked
        ? FocusProtectionLease(
            state: FocusProtectionLeaseState.active,
            sessionId: 'live',
            startedAt: DateTime.now(),
            endsAt: null,
          )
        : null,
  );

  @override
  Future<FocusProtectionStatus> saveConfiguration(
    FocusProtectionConfiguration value,
  ) async {
    saves++;
    if (failSave) throw StateError('unavailable');
    if (!reject) configuration = value;
    return readStatus();
  }
}

class _PhoneCatalog extends BlockingGateway {
  int loads = 0;
  @override
  Future<List<Map>> catalog() async {
    loads++;
    return [
      {'packageName': 'org.calc', 'label': 'Calculator'},
      {'packageName': 'org.clock', 'label': 'Clock'},
      {'packageName': 'org.maps', 'label': 'Maps'},
      for (var index = 1; index < 30; index++)
        {'packageName': 'org.app$index', 'label': 'Study app $index'},
    ];
  }
}

Future<void> open(
  WidgetTester t,
  Device device, {
  PhoneLockLaunch? launch,
  double width = 390,
  double scale = 1,
  ThemeData? theme,
  FocusProtectionGateway? protection,
  BlockingGateway? catalog,
}) async {
  t.view.devicePixelRatio = 1;
  t.view.physicalSize = Size(width, 844);
  addTearDown(t.view.resetPhysicalSize);
  addTearDown(t.view.resetDevicePixelRatio);
  await t.pumpWidget(
    ProviderScope(
      overrides: [
        phoneLockGatewayProvider.overrideWithValue(device),
        if (catalog != null) blockingGatewayProvider.overrideWithValue(catalog),
        focusProtectionGatewayProvider.overrideWithValue(
          protection ?? UnsupportedFocusProtectionGateway(),
        ),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: theme ?? AppTheme.liquidGlass,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(scale),
            disableAnimations: true,
          ),
          child: AppBackdrop(child: child!),
        ),
        home: Scaffold(body: PhoneLockPage(launch: launch)),
      ),
    ),
  );
  await t.pumpAndSettle();
}

Future<void> tap(WidgetTester t, String value) async {
  final f = find.text(value).last;
  await t.ensureVisible(f);
  await t.tap(f);
  await t.pumpAndSettle();
}

void main() {
  testWidgets('Allowed apps offers local disclosure before any list read', (
    t,
  ) async {
    final device = Device();
    final protection = _PhoneAccess();
    final catalog = _PhoneCatalog();
    await open(t, device, protection: protection, catalog: catalog);
    await tap(t, 'Allowed apps');
    expect(find.text('Allow installed-app lookup?'), findsOneWidget);
    expect(protection.saves, 0);
    expect(catalog.loads, 0);
    await tap(t, 'Not now');
    expect(protection.saves, 0);
    expect(catalog.loads, 0);
    expect(device.writes, 0);
    expect(find.text('Review lock'), findsOneWidget);
  });

  for (final scenario in ['changed', 'unknown', 'declined', 'failed']) {
    testWidgets('no app lookup when permission is $scenario', (t) async {
      final device = Device();
      final protection = _PhoneAccess();
      final catalog = _PhoneCatalog();
      await open(t, device, protection: protection, catalog: catalog);
      await tap(t, 'Allowed apps');
      protection.locked = scenario == 'changed';
      protection.unknown = scenario == 'unknown';
      protection.reject = scenario == 'declined';
      protection.failSave = scenario == 'failed';
      await tap(t, 'Agree and show apps');
      expect(catalog.loads, 0);
      expect(protection.saves, protection.locked || protection.unknown ? 0 : 1);
      expect(find.byKey(const ValueKey('phone-lock-app-list')), findsNothing);
      expect(device.writes, 0);
      expect(t.takeException(), isNull);
    });
  }

  testWidgets(
    'allow-list reuses selection order, preserves consent and only saves a draft',
    (t) async {
      final device = Device();
      final protection = _PhoneAccess();
      final catalog = _PhoneCatalog();
      await open(t, device, protection: protection, catalog: catalog);
      await tap(t, 'Allowed apps');
      protection.configuration = protection.configuration.copyWith(
        selectedPackages: {'latest.selection'},
      );
      await tap(t, 'Agree and show apps');
      expect(protection.saves, 1);
      expect(protection.configuration.selectedPackages, {'latest.selection'});
      expect(
        protection.configuration.hasConsent(
          focusProtectionAccessibilityConsent,
        ),
        isTrue,
      );
      expect(
        protection.configuration.hasConsent(focusProtectionAppCatalogConsent),
        isTrue,
      );
      expect(catalog.loads, 1);
      expect(find.textContaining('emergency calls'), findsOneWidget);
      final maps = find.text('Maps');
      final calc = find.text('Calculator');
      expect(t.getTopLeft(maps).dy, greaterThan(t.getTopLeft(calc).dy));
      // ensureVisible would scroll an already visible row to the top,
      // intentionally activating the list's reading-position anchor.
      await t.tap(maps.hitTestable());
      await t.pumpAndSettle();
      expect(t.getTopLeft(maps).dy, lessThan(t.getTopLeft(calc).dy));
      await t.tap(maps.hitTestable());
      await t.pumpAndSettle();
      expect(t.getTopLeft(maps).dy, greaterThan(t.getTopLeft(calc).dy));

      final list = find.byKey(const ValueKey('phone-lock-app-list'));
      final anchor = find.text('Study app 10');
      await t.dragUntilVisible(anchor, list, const Offset(0, -180));
      await t.ensureVisible(anchor);
      await t.pumpAndSettle();
      final before = t.getTopLeft(anchor).dy;
      await t.tap(find.text('Study app 11').hitTestable());
      await t.pumpAndSettle();
      expect(t.getTopLeft(anchor).dy, closeTo(before, 1));
      expect(find.text('Study app 11').hitTestable(), findsNothing);
      await t.enterText(find.byType(TextField), 'CLO');
      await t.pumpAndSettle();
      expect(calc, findsNothing);
      await tap(t, 'Clock');
      await tap(t, 'Cancel');
      expect(find.text('Phone and alarms'), findsOneWidget);
      await tap(t, 'Allowed apps');
      expect(protection.saves, 1);
      expect(catalog.loads, 2);
      await tap(t, 'Maps');
      await tap(t, 'Save');
      expect(find.text('Phone, alarms and 1 other app'), findsOneWidget);
      expect(device.writes, 0);
      await tap(t, 'Review lock');
      await tap(t, 'Start phone lock');
      expect(device.writes, 1);
      expect(device.saved!.allowedApps, {'org.maps'});
      expect(find.text('Phone / Emergency'), findsOneWidget);
      await t.pumpWidget(const SizedBox());
    },
  );

  testWidgets(
    'small phone with large text keeps both review actions accessible',
    (t) async {
      final device = Device();
      final protection = _PhoneAccess();
      final catalog = _PhoneCatalog();
      await open(
        t,
        device,
        protection: protection,
        catalog: catalog,
        width: 320,
        scale: 2,
      );
      await t.scrollUntilVisible(
        find.text('Allowed apps'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tap(t, 'Allowed apps');
      await tap(t, 'Agree and show apps');
      await tap(t, 'Maps');
      await tap(t, 'Save');
      await tap(t, 'Review lock');
      await t.ensureVisible(find.text('Start phone lock'));
      await t.pumpAndSettle();
      expect(find.text('Start phone lock').hitTestable(), findsOneWidget);
      await tap(t, 'Cancel');
      expect(device.writes, 0);
      expect(t.takeException(), isNull);
    },
  );

  testWidgets(
    'open-end Focus retains an independently configurable Phone Lock timer',
    (t) async {
      final device = Device();
      await open(
        t,
        device,
        launch: PhoneLockLaunch(
          focusMinutes: null,
          options: PhoneLockOptions(minutes: 50),
        ),
      );
      expect(
        t
            .widget<ChoiceChip>(find.widgetWithText(ChoiceChip, '50 min'))
            .selected,
        isTrue,
      );
      await tap(t, '60 min');
      await tap(t, 'Use with Focus');
      expect(find.text('Ready to lock?'), findsOneWidget);
      expect(device.writes, 0);
      expect(find.textContaining('Focus session timer'), findsNothing);
    },
  );

  for (final linked in [false, true]) {
    testWidgets(
      'unready ${linked ? 'Focus' : 'manual'} lock opens setup and rechecks on return',
      (t) async {
        final d = Device()..ready = false;
        await open(
          t,
          d,
          launch: linked ? const PhoneLockLaunch(focusMinutes: 50) : null,
        );
        await tap(t, 'Permissions & limits');
        expect(find.byType(FocusProtectionSettingsPage), findsOneWidget);
        expect(d.writes, 0);
        d.ready = true;
        Navigator.of(t.element(find.byType(FocusProtectionSettingsPage))).pop();
        await t.pumpAndSettle();
        final label = linked ? 'Use with Focus' : 'Review lock';
        expect(
          t
              .widget<FilledButton>(find.widgetWithText(FilledButton, label))
              .onPressed,
          isNotNull,
        );
        await tap(t, label);
        expect(find.text('Ready to lock?'), findsOneWidget);
        expect(d.writes, 0);
      },
    );
  }
  testWidgets(
    'pull refresh rechecks inactive readiness without losing the draft',
    (t) async {
      final d = Device()..ready = false;
      await open(t, d);
      await tap(t, '60 min');
      d.ready = true;
      await t
          .widget<RefreshIndicator>(find.byType(RefreshIndicator))
          .onRefresh();
      await t.pumpAndSettle();
      expect(
        t
            .widget<ChoiceChip>(find.widgetWithText(ChoiceChip, '60 min'))
            .selected,
        isTrue,
      );
      expect(
        t
            .widget<FilledButton>(
              find.widgetWithText(FilledButton, 'Review lock'),
            )
            .onPressed,
        isNotNull,
      );
      expect(d.writes, 0);
    },
  );
  testWidgets(
    'Focus sheet returns reviewed options without starting a device lock',
    (t) async {
      final d = Device();
      Object? result;
      await t.pumpWidget(
        ProviderScope(
          overrides: [phoneLockGatewayProvider.overrideWithValue(d)],
          child: MaterialApp(
            theme: AppTheme.liquidGlass,
            home: Scaffold(
              body: Builder(
                builder: (context) => TextButton(
                  onPressed: () async {
                    result = await Navigator.of(context).push<Object?>(
                      const PhoneLockRoutePage(
                        launch: PhoneLockLaunch(focusMinutes: 50),
                      ).createRoute(context),
                    );
                  },
                  child: const Text('Open'),
                ),
              ),
            ),
          ),
        ),
      );
      await tap(t, 'Open');
      await tap(t, 'Use with Focus');
      await tap(t, 'Use with Focus');
      expect(result, isA<PhoneLockOptions>());
      expect((result as PhoneLockOptions).minutes, 50);
      expect(d.writes, 0);
    },
  );
  test('status requires real native truth and seconds round up', () {
    expect(
      () => PhoneLockStatus.fromMap({'active': false}),
      throwsFormatException,
    );
    expect(phoneLockTime(1), '00:01');
    expect(phoneLockTime(60000), '01:00');
    expect(phoneLockTime(59999), '01:00');
    expect(phoneLockTime(-1), '00:00');
    final args = PhoneLockOptions(
      mode: 'nfc',
    ).arguments('test', focusEndsAt: DateTime.utc(2026));
    expect(args.containsKey('endsAtEpochMs'), isFalse);
    final legacy = <String, Object>{
      'active': false,
      'ready': false,
      'id': '',
      'mode': 'timer',
      'remainingMs': 0,
    };
    expect(PhoneLockStatus.fromMap(legacy).protectionEnabled, isNull);
    final diagnostics = PhoneLockStatus.fromMap({
      ...legacy,
      'protectionEnabled': true,
      'accessibilityEnabled': false,
      'phoneAvailable': true,
    });
    expect(diagnostics.ready, isFalse);
    expect(diagnostics.protectionEnabled, isTrue);
    expect(diagnostics.accessibilityEnabled, isFalse);
    expect(diagnostics.phoneAvailable, isTrue);
  });
  testWidgets('cancel review writes nothing and retains selections', (t) async {
    final d = Device();
    await open(t, d);
    await tap(t, '60 min');
    await tap(t, 'Review lock');
    await tap(t, 'Cancel');
    expect(d.writes, 0);
    expect(
      t.widget<ChoiceChip>(find.widgetWithText(ChoiceChip, '60 min')).selected,
      isTrue,
    );
  });
  testWidgets('NFC requires readiness and explicit review before commit', (
    t,
  ) async {
    final d = Device();
    await open(t, d);
    await tap(t, 'NFC chip');
    await tap(t, 'Review lock');
    expect(find.textContaining('15-minute recovery'), findsOneWidget);
    expect(d.writes, 0);
    await tap(t, 'Start phone lock');
    expect(d.writes, 1);
    expect(d.saved!.mode, 'nfc');
    expect(find.text('Scan NFC chip'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
  });
  testWidgets('failure retains draft and does not claim active', (t) async {
    final d = Device()..fail = true;
    await open(t, d);
    await tap(t, 'Review lock');
    await tap(t, 'Start phone lock');
    expect(find.text('Time to focus'), findsNothing);
    expect(find.text('Review lock'), findsOneWidget);
    expect(d.writes, 1);
  });
  testWidgets('missing permission offers setup without starting', (t) async {
    final d = Device()..ready = false;
    await open(t, d);
    expect(
      t
          .widget<FilledButton>(
            find.widgetWithText(FilledButton, 'Permissions & limits'),
          )
          .onPressed,
      isNotNull,
    );
    expect(d.writes, 0);
  });
  testWidgets('NFC without a saved chip cannot review or start a lock', (
    t,
  ) async {
    final d = Device()..nfc = false;
    await open(t, d);
    await tap(t, 'NFC chip');
    expect(
      t
          .widget<FilledButton>(
            find.widgetWithText(FilledButton, 'Review lock'),
          )
          .onPressed,
      isNull,
    );
    expect(find.textContaining('Enable NFC and save a chip'), findsOneWidget);
    expect(d.writes, 0);
  });
  testWidgets(
    'native prerequisite diagnostics identify the actual missing step',
    (t) async {
      final d = Device()..ready = false;
      d.protection = false;
      await open(t, d);
      expect(
        find.text('Turn on Enable protection and Block selected apps.'),
        findsOneWidget,
      );
      d.protection = true;
      d.accessibility = false;
      await t
          .widget<RefreshIndicator>(find.byType(RefreshIndicator))
          .onRefresh();
      await t.pumpAndSettle();
      expect(
        find.text('Enable MyLifeGraph in Android Accessibility.'),
        findsOneWidget,
      );
      d.accessibility = true;
      d.phoneAvailable = false;
      await t
          .widget<RefreshIndicator>(find.byType(RefreshIndicator))
          .onRefresh();
      await t.pumpAndSettle();
      expect(find.textContaining('Set up a Phone app'), findsOneWidget);
      await tap(t, 'Check again');
      expect(d.writes, 0);
      expect(find.text('Ready to lock?'), findsNothing);
    },
  );
  testWidgets('Focus setup selects duration without starting native lock', (
    t,
  ) async {
    final d = Device();
    await open(t, d, launch: const PhoneLockLaunch(focusMinutes: 50));
    expect(find.text('50 min · Focus session timer'), findsOneWidget);
    expect(find.text('25 min'), findsNothing);
    expect(d.writes, 0);
  });
  for (final scale in [1.0, 1.7]) {
    testWidgets('setup stays reachable on 320px with scale $scale', (t) async {
      await open(t, Device(), width: 320, scale: scale);
      await t.scrollUntilVisible(
        find.text('Review lock'),
        160,
        scrollable: find.byType(Scrollable).first,
      );
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
    });
  }
  for (final entry in {
    'dark': AppTheme.dark,
    'light': AppTheme.light,
    'space': AppTheme.space,
    'glass': AppTheme.liquidGlass,
  }.entries) {
    testWidgets(
      'missing setup remains actionable in ${entry.key} at 320px and large text',
      (t) async {
        await open(
          t,
          Device()
            ..ready = false
            ..protection = false,
          width: 320,
          scale: 1.7,
          theme: entry.value,
        );
        await t.scrollUntilVisible(
          find.text('Permissions & limits'),
          160,
          scrollable: find.byType(Scrollable).first,
        );
        expect(
          t
              .widget<FilledButton>(
                find.widgetWithText(FilledButton, 'Permissions & limits'),
              )
              .onPressed,
          isNotNull,
        );
        expect(t.takeException(), isNull);
      },
    );
  }
  testWidgets('active scan is single flight and keeps phone action', (t) async {
    final d = Device()
      ..value = const PhoneLockStatus(
        active: true,
        id: 'nfc1',
        mode: 'nfc',
        ready: true,
        nfcAvailable: true,
        nfcEnrolled: true,
      )
      ..controlGate = Completer<void>();
    await open(t, d);
    final scan = find.text('Scan NFC chip');
    await t.ensureVisible(scan);
    await t.tap(scan);
    await t.tap(scan);
    await t.pump();
    expect(d.controls, 1);
    expect(find.text('Phone / Emergency'), findsOneWidget);
    d.controlGate!.complete();
    await t.pumpAndSettle();
    await t.pumpWidget(const SizedBox());
  });
  if (captureUiCatalog) {
    testWidgets('phone lock real Flutter render catalog', (t) async {
      await loadCatalogFonts();
      final d = Device();
      await open(t, d);
      await captureCatalog(t, 'phone-lock-setup');
      await tap(t, 'NFC chip');
      await tap(t, 'Review lock');
      await captureCatalog(t, 'phone-lock-review');
      await tap(t, 'Cancel');
      d.value = const PhoneLockStatus(
        active: true,
        id: 'timer1',
        mode: 'timer',
        ready: true,
        nfcAvailable: true,
        nfcEnrolled: true,
        remainingMs: 2479000,
        durationMs: 2700000,
      );
      await t.pumpWidget(const SizedBox());
      await open(t, d);
      await captureCatalog(t, 'phone-lock-active');
      await t.pumpWidget(const SizedBox());
    });
    testWidgets('phone lock missing setup render catalog', (t) async {
      await loadCatalogFonts();
      await open(
        t,
        Device()
          ..ready = false
          ..protection = false,
      );
      await t.ensureVisible(find.text('Permissions & limits'));
      await captureCatalog(t, 'phone-lock-needs-setup');
    });
  }
}
