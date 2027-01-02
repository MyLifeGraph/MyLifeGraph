import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_life_graph/core/theme/app_theme.dart';
import 'package:my_life_graph/features/focus_protection/application/focus_protection_gateway.dart';
import 'package:my_life_graph/features/focus_protection/domain/focus_protection.dart';
import 'package:my_life_graph/features/focus_protection/presentation/pages/focus_protection_settings_page.dart';

void main() {
  test(
    'blocking timer visibility defaults on and survives unrelated edits',
    () {
      final old = FocusProtectionConfiguration.disabled().toMap()
        ..remove('showBlockingTimersInDnd');
      final initial = FocusProtectionConfiguration.fromMap(old);
      expect(initial.showBlockingTimersInDnd, isTrue);
      final saved = initial
          .copyWith(showBlockingTimersInDnd: false)
          .copyWith(enabled: true);
      expect(
        FocusProtectionConfiguration.fromMap(
          saved.toMap(),
        ).showBlockingTimersInDnd,
        isFalse,
      );
      expect(
        () => FocusProtectionConfiguration.fromMap({
          ...old,
          'showBlockingTimersInDnd': 1,
        }),
        throwsFormatException,
      );
      expect(
        BlockingTimerChannel.fromCode('allowed'),
        BlockingTimerChannel.allowed,
      );
      expect(
        BlockingTimerChannel.fromCode('focus_restricted'),
        BlockingTimerChannel.focusRestricted,
      );
      expect(
        BlockingTimerChannel.fromCode('invalid'),
        BlockingTimerChannel.unknown,
      );
    },
  );

  testWidgets(
    'timer exception is local, independent, and has a channel-only shortcut',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      final gateway = _FakeGateway(
        _status(channel: BlockingTimerChannel.needsException),
      );
      await _pumpSettings(tester, gateway, permissionsOnly: true);
      final toggle = find.byKey(const ValueKey('blocking-timers-in-dnd'));
      expect(tester.widget<SwitchListTile>(toggle).value, isTrue);
      expect(gateway.savedConfigurations, isEmpty);
      await tester.tap(find.text('Blocking timers'));
      await tester.pumpAndSettle();
      expect(gateway.timerSettingsCalls, 1);
      expect(gateway.settingsCalls, 0);
      expect(gateway.savedConfigurations, isEmpty);
      final initial = gateway.status.configuration.toMap();
      await tester.tap(toggle);
      await tester.pumpAndSettle();
      expect(gateway.savedConfigurations.single.toMap(), {
        ...initial,
        'showBlockingTimersInDnd': false,
      });
      expect(tester.widget<SwitchListTile>(toggle).value, isFalse);
      expect(find.text('Blocking timers'), findsNothing);
      await tester.tap(find.byTooltip('Refresh protection status'));
      await tester.pumpAndSettle();
      expect(tester.widget<SwitchListTile>(toggle).value, isFalse);
      await tester.tap(toggle);
      await tester.pumpAndSettle();
      expect(gateway.savedConfigurations.last.toMap(), initial);
      expect(gateway.settingsCalls, 0);
      expect(tester.takeException(), isNull);
    },
  );

  test('per-app combined rules preserve legacy modes and roundtrip', () {
    final original = FocusProtectionConfiguration.disabled().copyWith(
      blockingMode: AppBlockingMode.weekly,
      weekdays: {1, 7},
      appRules: {
        'video.app': AppBlockingRule(
          focus: true,
          weekly: true,
          weekdays: {1, 2},
          untilEpochMs: 2000000000000,
        ),
      },
    );
    final restored = FocusProtectionConfiguration.fromMap(original.toMap());
    expect(restored.ruleFor('video.app').focus, isTrue);
    expect(restored.ruleFor('video.app').weekly, isTrue);
    expect(restored.ruleFor('video.app').weekdays, {1, 2});
    expect(restored.ruleFor('video.app').untilEpochMs, 2000000000000);
    expect(restored.ruleFor('another.app').focus, isFalse);
    expect(restored.ruleFor('another.app').weekdays, {1, 7});
  });
  test(
    'blocking configuration roundtrips and old installs default to Focus',
    () {
      final original = FocusProtectionConfiguration.disabled();
      final schedule = original.copyWith(
        blockingMode: AppBlockingMode.weekly,
        weekdays: {1, 7},
        startMinute: 1320,
        endMinute: 360,
      );
      final restored = FocusProtectionConfiguration.fromMap(schedule.toMap());
      expect(restored.blockingMode, AppBlockingMode.weekly);
      expect(restored.weekdays, {1, 7});
      expect(restored.startMinute, 1320);
      expect(restored.endMinute, 360);
      expect(restored.silenceNotifications, original.silenceNotifications);
      final legacy = original.toMap()
        ..remove('blockingMode')
        ..remove('weekdays')
        ..remove('startMinute')
        ..remove('endMinute');
      expect(
        FocusProtectionConfiguration.fromMap(legacy).blockingMode,
        AppBlockingMode.focus,
      );
      expect(() => original.copyWith(weekdays: {}), throwsFormatException);
      expect(
        () => original.copyWith(startMinute: 540, endMinute: 540),
        throwsFormatException,
      );
    },
  );

  testWidgets(
    'small permissions page lets users decline both Android disclosures',
    (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final gateway = _FakeGateway(_status());
      await _pumpSettings(tester, gateway, scale: 2, permissionsOnly: true);

      for (final (label, disclosure) in [
        ('Accessibility access', 'Allow app blocking?'),
        ('Do Not Disturb access', 'Allow notification silencing?'),
      ]) {
        final permission = find.text(label);
        await tester.scrollUntilVisible(
          permission,
          260,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        await tester.tap(permission);
        await tester.pumpAndSettle();
        expect(find.text(disclosure), findsOneWidget);
        if (label == 'Accessibility access') {
          expect(find.textContaining('pause playback'), findsOneWidget);
        }
        expect(find.text('Agree and open settings'), findsOneWidget);
        final decline = find.text('Not now');
        await tester.ensureVisible(decline);
        await tester.pumpAndSettle();
        await tester.tap(decline);
        await tester.pumpAndSettle();
        expect(find.text(disclosure), findsNothing);
        expect(tester.takeException(), isNull);
      }
      expect(gateway.savedConfigurations, isEmpty);
      expect(gateway.settingsCalls, 0);
      expect(gateway.listCalls, 0);
      final limitation = find.text(
        'App blocking is on, but no apps are selected.',
      );
      await tester.scrollUntilVisible(
        limitation,
        260,
        scrollable: find.byType(Scrollable).first,
      );
      expect(limitation, findsOneWidget);
    },
  );

  for (final scale in [1.0, 2.0]) {
    testWidgets(
      'weekly schedule is explicit and editable on mobile at $scale',
      (tester) async {
        tester.view.physicalSize = const Size(320, 900);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final gateway = _FakeGateway(_status(selectedPackages: {'video.app'}));
        await _pumpSettings(tester, gateway, scale: scale);
        final mode = find.text('Rules for selected apps');
        await tester.scrollUntilVisible(
          mode,
          180,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.ensureVisible(mode);
        await tester.pumpAndSettle();
        await tester.tap(mode);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Weekly schedule').last);
        await tester.pumpAndSettle();
        expect(gateway.savedConfigurations, isEmpty);
        await tester.tap(find.byKey(const ValueKey('blocking-weekday-1')));
        await tester.ensureVisible(find.text('Save rules'));
        await tester.tap(find.text('Save rules'));
        await tester.pumpAndSettle();
        expect(
          gateway.status.configuration.ruleFor('video.app').weekly,
          isTrue,
        );
        expect(gateway.status.configuration.ruleFor('video.app').weekdays, {
          2,
          3,
          4,
          5,
        });
        expect(gateway.status.configuration.ruleFor('video.app').focus, isTrue);
        expect(gateway.status.configuration.silenceNotifications, isTrue);
        await tester.ensureVisible(mode);
        await tester.pumpAndSettle();
        await tester.tap(mode);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Always').last);
        await tester.ensureVisible(find.text('Save rules'));
        await tester.tap(find.text('Save rules'));
        await tester.pumpAndSettle();
        expect(
          gateway.status.configuration.ruleFor('video.app').always,
          isTrue,
        );
        expect(tester.takeException(), isNull);
      },
    );
  }
  testWidgets(
    'app list collapses from both ends and bulk selection preserves manual choices',
    (tester) async {
      final gateway = _FakeGateway(_status())
        ..apps = const [
          InstalledLaunchableApp(packageName: 'video.app', label: 'Video'),
          InstalledLaunchableApp(
            packageName: 'com.instagram.android',
            label: 'Instagram',
          ),
          InstalledLaunchableApp(
            packageName: 'com.twitter.android',
            label: 'X',
          ),
          InstalledLaunchableApp(
            packageName: 'unrelated.app',
            label: 'Instagram lookalike',
          ),
        ];
      await _pumpSettings(tester, gateway);
      Future<void> tapVisible(Finder finder) async {
        if (finder.evaluate().isEmpty) {
          await tester.scrollUntilVisible(
            finder,
            300,
            scrollable: find.byType(Scrollable).first,
          );
        }
        await tester.ensureVisible(finder);
        await tester.pumpAndSettle();
        await tester.tap(finder);
        await tester.pumpAndSettle();
      }

      await tapVisible(find.text('Choose apps'));
      await tapVisible(find.text('Agree and show apps'));
      await tapVisible(find.byKey(const ValueKey('focus-app-video.app')));
      await tapVisible(find.text('Block social media'));
      expect(gateway.status.configuration.selectedPackages, {
        'video.app',
        'com.instagram.android',
        'com.twitter.android',
      });
      await tapVisible(
        find.byKey(const ValueKey('collapse-focus-apps-bottom')),
      );
      expect(find.byType(CheckboxListTile), findsNothing);
      await tapVisible(find.text('Choose apps'));
      expect(gateway.listCalls, 1);
      await tapVisible(find.text('Deselect all'));
      expect(gateway.status.configuration.selectedPackages, isEmpty);
      await tapVisible(find.byKey(const ValueKey('collapse-focus-apps-top')));
      expect(find.byType(CheckboxListTile), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  test('typed status parses all supported warnings and lease state', () {
    final status = FocusProtectionStatus.fromMap({
      'platformSupported': true,
      'accessibilityEnabled': false,
      'notificationPolicyGranted': false,
      'configuration': {
        'enabled': true,
        'blockSelectedApps': true,
        'silenceNotifications': true,
        'selectedPackages': ['video.app'],
        'consentVersions': {'app_catalog': 1},
      },
      'lease': {
        'sessionId': 'session-1',
        'startedAtEpochMs': 1,
        'endsAtEpochMs': 2,
        'state': 'emergency_released',
      },
      'activeMechanisms': ['app_blocking'],
      'warnings': [
        'accessibility_disabled',
        'notification_policy_missing',
        'dnd_unsupported',
        'no_apps_selected',
        'zen_rule_missing_or_overridden',
        'native_failure',
      ],
    });

    expect(status.configuration.showBlockingTimersInDnd, isTrue);
    expect(status.configuration.selectedPackages, {'video.app'});
    expect(status.activeMechanisms, {'app_blocking'});
    expect(status.lease?.state, FocusProtectionLeaseState.emergencyReleased);
    expect(status.warnings, FocusProtectionWarning.values.toSet());
  });

  test('native read failure does not invent a disabled configuration', () {
    final unknown = FocusProtectionStatus.nativeFailure();
    final known = FocusProtectionStatus.nativeFailure(
      configuration: FocusProtectionConfiguration.disabled(),
    );

    expect(unknown.configurationKnown, isFalse);
    expect(known.configurationKnown, isTrue);
  });

  testWidgets('app catalog disclosure can be declined without side effects', (
    tester,
  ) async {
    final gateway = _FakeGateway(_status());
    await _pumpSettings(tester, gateway);

    await tester.scrollUntilVisible(
      find.text('Choose apps').hitTestable(),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Choose apps'));
    await tester.pumpAndSettle();
    expect(find.text('Allow installed-app lookup?'), findsOneWidget);
    await tester.tap(find.text('Not now'));
    await tester.pumpAndSettle();

    expect(gateway.listCalls, 0);
    expect(gateway.savedConfigurations, isEmpty);
    expect(find.text('Choose apps'), findsOneWidget);
  });

  testWidgets('accepted disclosure loads and saves selected apps', (
    tester,
  ) async {
    final gateway = _FakeGateway(_status());
    await _pumpSettings(tester, gateway);

    await tester.scrollUntilVisible(
      find.text('Choose apps').hitTestable(),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Choose apps'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Agree and show apps'));
    await tester.pumpAndSettle();

    expect(gateway.listCalls, 1);
    expect(find.text('Video'), findsOneWidget);
    expect(
      gateway.savedConfigurations.last.hasConsent(
        focusProtectionAppCatalogConsent,
      ),
      isTrue,
    );

    await tester.tap(find.byKey(const ValueKey('focus-app-video.app')));
    await tester.pumpAndSettle();
    expect(gateway.savedConfigurations.last.selectedPackages, {'video.app'});
  });

  testWidgets('active lease locks every configuration control', (tester) async {
    final now = DateTime.now();
    final gateway = _FakeGateway(
      _status(
        lease: FocusProtectionLease(
          sessionId: 'session-1',
          startedAt: now.subtract(const Duration(minutes: 1)),
          endsAt: now.add(const Duration(minutes: 10)),
          state: FocusProtectionLeaseState.active,
        ),
      ),
    );
    await _pumpSettings(tester, gateway);

    expect(find.textContaining('Focus is active.'), findsOneWidget);
    final master = tester.widget<SwitchListTile>(
      find.byKey(const ValueKey('focus-protection-master-switch')),
    );
    expect(master.onChanged, isNull);
    expect(
      tester
          .widget<SwitchListTile>(
            find.byKey(const ValueKey('blocking-timers-in-dnd')),
          )
          .onChanged,
      isNull,
    );
    await tester.scrollUntilVisible(
      find.text('Choose apps'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(
      tester
          .widget<OutlinedButton>(
            find.widgetWithText(OutlinedButton, 'Choose apps'),
          )
          .onPressed,
      isNull,
    );
  });

  test('Android manifest and accessibility source keep the narrow boundary', () {
    final manifest = File(
      'android/app/src/main/AndroidManifest.xml',
    ).readAsStringSync();
    final service = File(
      'android/app/src/main/res/xml/focus_block_accessibility_service.xml',
    ).readAsStringSync();
    final nativeSources =
        Directory('android/app/src/main/kotlin/com/mylifegraph/app')
            .listSync()
            .whereType<File>()
            .map((file) => file.readAsStringSync())
            .join('\n');

    expect(service, contains('typeWindowStateChanged'));
    expect(service, contains('android:canRetrieveWindowContent="true"'));
    expect(service, contains('android:canPerformGestures="false"'));
    expect(service, contains('android:isAccessibilityTool="false"'));
    expect(manifest, isNot(contains('QUERY_ALL_PACKAGES')));
    expect(manifest, isNot(contains('NotificationListenerService')));
    expect(manifest, isNot(contains('MEDIA_CONTENT_CONTROL')));
    expect(manifest, isNot(contains('BIND_VPN_SERVICE')));
    expect(manifest, contains('BIND_ACCESSIBILITY_SERVICE'));
    expect(
      'android.intent.action.MY_PACKAGE_REPLACED'.allMatches(manifest),
      hasLength(1),
    );
    final receiver = File(
      'android/app/src/main/kotlin/com/mylifegraph/app/FocusProtectionReceivers.kt',
    ).readAsStringSync();
    expect(receiver, contains('Intent.ACTION_MY_PACKAGE_REPLACED'));
    for (final sync in [
      'PhoneLockExpiryReceiver.reconcile',
      'FocusTimerNotifications.sync',
      'rescheduleAfterBoot',
      'DisciplineUnlockScheduler.reconcile',
      'BlockingTimerNotifications.sync',
    ]) {
      expect(receiver, contains(sync));
    }
    expect(receiver, isNot(contains('.clear()')));
    expect(manifest, contains('BIND_CONDITION_PROVIDER_SERVICE'));
    expect(manifest, contains('android:exported="false"'));
    final urlService = File(
      'android/app/src/main/kotlin/com/mylifegraph/app/FocusBlockAccessibilityService.kt',
    ).readAsStringSync();
    expect(urlService, contains('!plans.websiteObservationEnabled()'));
    expect(urlService, contains('pkg !in BrowserAddressBars.adapters'));
    expect(urlService, contains('BrowserAddressBars.target(root, pkg)'));
    expect(urlService, contains('plans::selectedWebsite'));
    expect(
      urlService,
      contains('Intent(Intent.ACTION_MEDIA_BUTTON).setPackage(pkg)'),
    );
    expect(urlService, contains('FLAG_RECEIVER_REGISTERED_ONLY'));
    expect(urlService, contains('KeyEvent.KEYCODE_MEDIA_PAUSE'));
    expect(urlService, isNot(contains('KEYCODE_MEDIA_PLAY_PAUSE')));
    expect(urlService, isNot(contains('dispatchMediaKeyEvent')));
    expect(urlService, isNot(contains('requestAudioFocus')));
    expect(urlService, isNot(contains('setStreamVolume')));
    final browser = File(
      'android/app/src/main/kotlin/com/mylifegraph/app/BrowserAddressBars.kt',
    ).readAsStringSync();
    expect(browser, contains('findAccessibilityNodeInfosByViewId'));
    expect(browser, isNot(contains('findAccessibilityNodeInfosByText')));
    expect(nativeSources, isNot(contains('event.text')));
    expect(nativeSources, contains('event.packageName'));
    expect(nativeSources, contains('notifyCondition'));
    expect(nativeSources, contains('Build.VERSION.SDK_INT >= 35'));
    expect(nativeSources, contains('publishDesiredState'));
    expect(nativeSources, contains('EmergencyReleaseGate'));
    expect(nativeSources, isNot(contains('setOnLongClickListener')));
  });
}

Future<void> _pumpSettings(
  WidgetTester tester,
  FocusProtectionGateway gateway, {
  double scale = 1,
  bool permissionsOnly = false,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [focusProtectionGatewayProvider.overrideWithValue(gateway)],
      child: MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
        theme: permissionsOnly ? AppTheme.liquidGlass : null,
        home: FocusProtectionSettingsPage(permissionsOnly: permissionsOnly),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

FocusProtectionStatus _status({
  FocusProtectionLease? lease,
  Set<String> selectedPackages = const {},
  BlockingTimerChannel channel = BlockingTimerChannel.unknown,
}) {
  return FocusProtectionStatus(
    platformSupported: true,
    accessibilityEnabled: false,
    notificationPolicyGranted: false,
    blockingTimerChannel: channel,
    configuration: FocusProtectionConfiguration(
      enabled: true,
      blockSelectedApps: true,
      silenceNotifications: true,
      selectedPackages: selectedPackages,
    ),
    lease: lease,
    warnings: const [
      FocusProtectionWarning.accessibilityDisabled,
      FocusProtectionWarning.notificationPolicyMissing,
      FocusProtectionWarning.noAppsSelected,
    ],
  );
}

class _FakeGateway
    implements FocusProtectionGateway, BlockingTimerSettingsGateway {
  _FakeGateway(this.status);

  FocusProtectionStatus status;
  int listCalls = 0;
  int settingsCalls = 0;
  int timerSettingsCalls = 0;

  @override
  Future<void> openBlockingTimerSettings() async {
    timerSettingsCalls++;
  }

  final savedConfigurations = <FocusProtectionConfiguration>[];
  List<InstalledLaunchableApp> apps = const [
    InstalledLaunchableApp(packageName: 'video.app', label: 'Video'),
  ];

  @override
  Future<FocusProtectionStatus> readStatus() async => status;

  @override
  Future<List<InstalledLaunchableApp>> listLaunchableApps() async {
    listCalls++;
    return apps;
  }

  @override
  Future<FocusProtectionStatus> saveConfiguration(
    FocusProtectionConfiguration configuration,
  ) async {
    savedConfigurations.add(configuration);
    status = FocusProtectionStatus(
      platformSupported: status.platformSupported,
      accessibilityEnabled: status.accessibilityEnabled,
      notificationPolicyGranted: status.notificationPolicyGranted,
      blockingTimerChannel: status.blockingTimerChannel,
      configuration: configuration,
      lease: status.lease,
      activeMechanisms: status.activeMechanisms,
      warnings: status.warnings,
    );
    return status;
  }

  @override
  Future<void> openAccessibilitySettings() async {
    settingsCalls++;
  }

  @override
  Future<void> openNotificationPolicySettings() async {
    settingsCalls++;
  }

  @override
  Future<FocusProtectionStatus> activateLease({
    required String sessionId,
    required DateTime startedAt,
    required DateTime endsAt,
  }) async => status;

  @override
  Future<FocusProtectionStatus> deactivateLease(String sessionId) async =>
      status;

  @override
  Future<FocusProtectionStatus> emergencyRelease(String sessionId) async =>
      status;
}
