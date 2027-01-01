import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_life_graph/core/theme/app_theme.dart';
import 'package:my_life_graph/core/widgets/app_backdrop.dart';
import 'package:my_life_graph/features/focus_protection/application/blocking_gateway.dart';
import 'package:my_life_graph/features/focus_protection/application/focus_protection_gateway.dart';
import 'package:my_life_graph/features/focus_protection/domain/blocking_plan.dart';
import 'package:my_life_graph/features/focus_protection/domain/blocking_site.dart';
import 'package:my_life_graph/features/focus_protection/domain/focus_protection.dart';
import 'package:my_life_graph/features/focus_protection/presentation/pages/blocking_page.dart';

import 'blocking_editor_route_catalog_test.dart' show VisualDevice;
import 'blocking_plans_test.dart' show snapshot;
import 'support/ui_catalog_capture.dart';

class _Device extends VisualDevice {
  bool ready = true;

  @override
  Future<FocusProtectionStatus> readStatus() async {
    final s = await super.readStatus();
    return FocusProtectionStatus(
      platformSupported: true,
      accessibilityEnabled: ready,
      notificationPolicyGranted: true,
      lease: null,
      configuration: s.configuration,
    );
  }
}

class _Gateway extends BlockingGateway {
  final state = {
    ...snapshot(),
    'websiteConsent': false,
    'usageConsent': false,
    'usageGranted': false,
  };
  final requests = <String>[];
  bool failConsent = false;
  BlockingPlan? saved;

  @override
  Future<BlockingSnapshot> command(
    String name, [
    Map<String, Object>? args,
  ]) async {
    if (name == 'consent') {
      final kind = args!['kind'];
      requests.add('consent:$kind');
      if (failConsent) throw Exception('Access unavailable.');
      state['${kind}Consent'] = true;
      state['revision'] = (state['revision'] as int) + 1;
    } else if (name == 'save') {
      requests.add('save:${args!['revision']}');
      if (args['revision'] != state['revision']) {
        throw Exception('Plan changed.');
      }
      state['plans'] = args['plans']!;
      state['custom'] = args['custom']!;
      saved = BlockingPlan.fromMap((state['plans'] as List).single as Map);
    }
    return BlockingSnapshot(state);
  }

  @override
  Future<void> open(String name) async => requests.add(name);

  @override
  Future<List<Map>> catalog() async => [
    {'packageName': 'example.app', 'label': 'Example', 'category': 'Other'},
  ];
}

Finder _key(String key) => find.byKey(ValueKey(key));
Future<void> _tap(WidgetTester t, Finder f) async {
  await t.ensureVisible(f);
  await t.pumpAndSettle();
  await t.tap(f);
  await t.pumpAndSettle();
}

Future<void> _open(
  WidgetTester t,
  _Gateway gateway, {
  _Device? device,
  bool narrow = false,
  bool editor = true,
}) async {
  await loadCatalogFonts();
  t.view.devicePixelRatio = 1;
  t.view.physicalSize = narrow ? const Size(320, 680) : const Size(360, 780);
  addTearDown(t.view.resetPhysicalSize);
  addTearDown(t.view.resetDevicePixelRatio);
  await t.pumpWidget(
    ProviderScope(
      overrides: [
        blockingGatewayProvider.overrideWithValue(gateway),
        focusProtectionGatewayProvider.overrideWithValue(device ?? _Device()),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.liquidGlass,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            disableAnimations: true,
            textScaler: TextScaler.linear(narrow ? 1.3 : 1),
          ),
          child: AppBackdrop(child: Scaffold(body: child!)),
        ),
        home: const Scaffold(body: BlockingPage()),
      ),
    ),
  );
  await t.pumpAndSettle();
  if (editor) await _tap(t, find.text('Study').first);
}

Future<void> _resume(WidgetTester t) async {
  t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
  await t.pump();
  t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
  await t.pumpAndSettle();
}

void main() {
  testWidgets(
    'Customize keeps emergency conditions separate from Return and Discipline',
    (t) async {
      final g = _Gateway();
      g.state.addAll({
        'wifiReady': true,
        'nfcAvailable': true,
        'nfcEnrolled': true,
        'nfcTags': [
          {'id': 'one', 'name': 'Main chip'},
        ],
      });
      final strict = Map.of(g.state['strict'] as Map);
      await _open(t, g, editor: false);
      await _tap(t, find.text('Customize').last);
      await _tap(t, find.widgetWithText(FilledButton, 'Customize'));
      await _tap(t, _key('blocking-editor-tab-2'));
      await _tap(t, find.widgetWithText(ChoiceChip, '3s'));
      if (captureUiCatalog) await captureCatalog(t, 'emergency');
      expect(find.text('Hold 5s'), findsOneWidget);
      await _tap(t, _key('blocking-emergency-method'));
      await _tap(t, find.byType(DropdownButtonFormField<int>).last);
      await _tap(t, find.text('10s').last);
      for (final name in ['Charger connected', 'Current Wi-Fi', 'NFC tag']) {
        await _tap(t, find.widgetWithText(SwitchListTile, name));
      }
      if (captureUiCatalog) await captureCatalog(t, 'emergency-method');
      await _tap(t, find.text('Apply'));
      expect(g.saved, isNull);
      await _tap(t, find.widgetWithText(FilledButton, 'Save'));
      final custom = g.state['custom'] as Map;
      expect(custom['waitSeconds'], 3);
      expect(custom['emergency'], {
        'waitSeconds': 10,
        'power': true,
        'wifi': true,
        'bindWifi': true,
        'nfc': true,
      });
      expect(g.state['strict'], strict);
      expect(g.requests, ['save:3']);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.windows),
  );
  test(
    'website scope strips private URL parts and respects path boundaries',
    () {
      expect(BlockingSite.parse('YouTube')!.target, 'youtube.com');
      expect(
        BlockingSite.parse('www.youtube.com/shorts/')!.target,
        'youtube.com/shorts',
      );
      final link = BlockingSite.parse(
        'https://m.youtube.com/shorts/ABC?key=value#here',
      )!;
      expect(link.target, 'youtube.com/shorts/ABC');
      expect(link.section, 'youtube.com/shorts');
      expect(BlockingSite.covers(link.section, link.target), isTrue);
      for (final other in [
        'youtube.com/shortsfeed',
        'youtube.com/watch',
        'fakeyoutube.com/shorts',
        'youtube.com/Shorts',
      ]) {
        expect(BlockingSite.covers(link.section, other), isFalse);
      }
      for (final invalid in [
        'javascript:foo.com',
        'https://me:password@example.com',
        'example.com/%00',
        'test example.com',
        'https://',
      ]) {
        expect(BlockingSite.parse(invalid), isNull, reason: invalid);
      }
    },
  );
  testWidgets(
    'choose a section instead of an existing site and keep draft on cancel',
    (t) async {
      final g = _Gateway()..state['websiteConsent'] = true;
      await _open(t, g);
      await _tap(t, _key('blocking-editor-tab-2'));
      final field = find.widgetWithText(TextField, 'Search or add domain');
      await t.enterText(field, 'YouTube');
      await _tap(t, find.byTooltip('Add website'));
      const url = 'https://www.youtube.com/shorts/abc?secret=123';
      await t.enterText(field, url);
      await _tap(t, find.byTooltip('Add website'));
      if (captureUiCatalog) await captureCatalog(t, 'website-path');
      await _tap(t, find.text('Cancel'));
      expect(find.text(url), findsOneWidget);
      await _tap(t, find.byTooltip('Add website'));
      await _tap(t, find.text('Only this section'));
      await _tap(t, find.text('Save'));
      expect(g.saved!.sites, {'youtube.com/shorts'});
    },
  );
  testWidgets('enable sites and budgets without leaving or saving the draft', (
    t,
  ) async {
    final g = _Gateway();
    await _open(t, g);
    await t.enterText(find.widgetWithText(TextField, 'Name'), 'My draft');
    await _tap(t, _key('blocking-editor-tab-2'));
    if (captureUiCatalog) await captureCatalog(t, 'websites');
    expect(find.text('Enable websites on Plans first.'), findsNothing);
    final websites = _key('blocking-setup-websites');
    await _tap(t, websites);
    expect(find.text('Website protection'), findsOneWidget);
    await _tap(t, find.text('Not now'));
    expect(g.requests, isEmpty);
    expect(find.text('My draft'), findsOneWidget);
    await _tap(t, websites);
    await _tap(t, find.text('Agree'));
    expect(websites, findsNothing);
    await _tap(t, _key('blocking-site-instagram.com'));
    await _tap(t, _key('blocking-editor-tab-0'));
    final budgets = _key('blocking-setup-budgets');
    if (captureUiCatalog) await captureCatalog(t, 'budgets');
    await _tap(t, budgets);
    await _tap(t, find.text('Agree'));
    await _resume(t);
    expect(budgets, findsOneWidget);
    expect(_key('blocking-budget-toggle'), findsNothing);
    await _tap(t, budgets);
    expect(g.requests, [
      'consent:website',
      'consent:usage',
      'usageSettings',
      'usageSettings',
    ]);
    g.state['usageGranted'] = true;
    await _resume(t);
    expect(budgets, findsNothing);
    await _tap(t, _key('blocking-budget-toggle'));
    expect(find.text('My draft'), findsOneWidget);
    expect(g.saved, isNull);
    await _tap(t, find.text('Save'));
    expect(g.requests.last, 'save:5');
    expect(g.saved!.name, 'My draft');
    expect(g.saved!.apps, {'example.app'});
    expect(g.saved!.sites, {'instagram.com'});
    expect(g.saved!.budget, 45);
  });

  testWidgets(
    'revoked access leaves a draft site removable and a budget recoverable',
    (t) async {
      final g = _Gateway();
      g.state.addAll({
        'websiteConsent': true,
        'usageConsent': true,
        'usageGranted': true,
      });
      await _open(t, g);
      await _tap(t, _key('blocking-budget-toggle'));
      await _tap(t, _key('blocking-editor-tab-2'));
      final site = _key('blocking-site-instagram.com');
      await _tap(t, site);
      g.state.addAll({'websiteConsent': false, 'usageGranted': false});
      await _resume(t);
      await _tap(t, find.text('Save'));
      expect(g.requests, isEmpty);
      expect(find.textContaining('remove the new sites'), findsOneWidget);
      await _tap(t, site);
      await _tap(t, find.text('Save'));
      expect(g.requests, isEmpty);
      await _tap(t, find.widgetWithText(TextButton, 'Allow usage access'));
      expect(g.requests, ['usageSettings']);
      await _tap(t, _key('blocking-editor-tab-0'));
      await _tap(t, _key('blocking-budget-toggle'));
      await _tap(t, find.text('Save'));
      expect(g.saved!.sites, isEmpty);
      expect(g.saved!.budget, 0);
    },
  );

  testWidgets('Block now can set up websites and close without saving a plan', (
    t,
  ) async {
    final g = _Gateway();
    await _open(t, g);
    await _tap(t, find.byTooltip('Close'));
    await _tap(t, find.text('Start'));
    await _tap(t, _key('blocking-editor-tab-2'));
    await _tap(t, _key('blocking-setup-websites'));
    await _tap(t, find.text('Agree'));
    await _tap(t, find.byTooltip('Close'));
    expect(g.requests, ['consent:website']);
    expect(find.text('Websites allowed'), findsOneWidget);
    expect(find.text('Enable budgets'), findsOneWidget);
  });

  testWidgets('failed consent never opens system settings and retry works', (
    t,
  ) async {
    final g = _Gateway()..failConsent = true;
    await _open(t, g);
    final budgets = _key('blocking-setup-budgets');
    await _tap(t, budgets);
    await _tap(t, find.text('Agree'));
    expect(find.text('Access unavailable.'), findsOneWidget);
    expect(g.requests, ['consent:usage']);
    g.failConsent = false;
    await _tap(t, budgets);
    await _tap(t, find.text('Agree'));
    expect(g.requests.last, 'usageSettings');
  });

  testWidgets('a lock applied during disclosure prevents both grants', (
    t,
  ) async {
    final g = _Gateway();
    await _open(t, g);
    await _tap(t, _key('blocking-setup-budgets'));
    g.state['locked'] = true;
    await _resume(t);
    await _tap(t, find.text('Agree'));
    expect(find.text('Unlock editing before changing access.'), findsOneWidget);
    expect(g.requests, isEmpty);
    await _tap(t, _key('blocking-editor-tab-2'));
    await _tap(t, _key('blocking-setup-websites'));
    expect(find.text('Website protection'), findsNothing);
    expect(g.requests, isEmpty);
  });

  testWidgets('consent cannot make an intervening settings change writable', (
    t,
  ) async {
    final g = _Gateway();
    await _open(t, g);
    await _tap(t, _key('blocking-editor-tab-2'));
    await _tap(t, _key('blocking-setup-websites'));
    g.state['revision'] = 4;
    await _tap(t, find.text('Agree'));
    expect(find.text('Settings changed. Reopen this plan.'), findsOneWidget);
    await _tap(t, find.text('Save'));
    expect(g.requests.last, 'save:3');
    expect(g.saved, isNull);
    expect(find.text('Plan changed.'), findsOneWidget);
  });

  testWidgets(
    'missing base protection opens Permissions & limits and returns to Websites',
    (t) async {
      final device = _Device()..ready = false;
      final g = _Gateway();
      await _open(t, g, device: device, narrow: true);
      await _tap(t, _key('blocking-editor-tab-2'));
      await _tap(t, _key('blocking-setup-websites'));
      await _tap(t, find.text('Agree'));
      expect(find.textContaining('Accessibility access'), findsOneWidget);
      if (captureUiCatalog) await captureCatalog(t, 'protection');
      await _tap(t, _key('blocking-setup-protection'));
      expect(find.text('Permissions & limits'), findsOneWidget);
      device.ready = true;
      await t.binding.handlePopRoute();
      await t.pumpAndSettle();
      expect(_key('blocking-setup-protection'), findsNothing);
      expect(find.text('Search or add domain'), findsOneWidget);
      expect(g.requests, ['consent:website']);
    },
  );
}
