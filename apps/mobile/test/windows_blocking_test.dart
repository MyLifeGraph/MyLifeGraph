import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_life_graph/core/theme/app_theme.dart';
import 'package:my_life_graph/features/focus_protection/application/windows_blocking.dart';
import 'package:my_life_graph/features/focus_protection/domain/blocking_plan.dart';
import 'package:my_life_graph/features/focus_protection/presentation/pages/windows_blocking_page.dart';

import 'support/ui_catalog_capture.dart';

const _study = BlockingPlan(
  id: 'existing',
  name: 'Study',
  apps: {'Example'},
  sites: {'youtube.com/shorts'},
  always: true,
);

class _Host {
  int revision = 6;
  bool enabled = false;
  List<BlockingPlan> plans = [];
  final calls = <String>[];
  bool reject = false;
  bool cancel = false;
  Completer<void>? wait;

  Future<Map> command(String name, [Map? args]) async {
    calls.add(name);
    if (reject) throw Exception('Internal details');
    switch (name) {
      case 'catalog':
        return {
          'apps': [
            {'packageName': 'example', 'label': 'Example', 'category': 'Other'},
          ],
        };
      case 'save':
        await wait?.future;
        if (cancel) return {'cancelled': true};
        if (args!['revision'] != revision) throw StateError('Stale save');
        plans = (args['plans'] as List)
            .map((p) => BlockingPlan.fromMap(p as Map))
            .toList();
        enabled = plans.isNotEmpty && args['enabled'] == true;
        revision++;
      case 'status':
        break;
      default:
        throw UnsupportedError(name);
    }
    return {
      'enabled': enabled,
      'revision': revision,
      'plans': plans.map((p) => p.toMap()).toList(),
    };
  }
}

Future<void> _open(WidgetTester t, _Host host, {bool compact = false}) async {
  await loadCatalogFonts();
  t.view.devicePixelRatio = 1;
  t.view.physicalSize = compact ? const Size(320, 680) : const Size(1180, 800);
  addTearDown(t.view.resetPhysicalSize);
  addTearDown(t.view.resetDevicePixelRatio);
  await t.pumpWidget(
    MaterialApp(
      theme: AppTheme.liquidGlass,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: TextScaler.linear(compact ? 2 : 1),
          disableAnimations: true,
        ),
        child: child!,
      ),
      home: Scaffold(body: WindowsBlockingPage(command: host.command)),
    ),
  );
  await t.pumpAndSettle();
}

Future<void> _tap(WidgetTester t, Finder finder) async {
  await t.ensureVisible(finder);
  await t.pumpAndSettle();
  await t.tap(finder);
  await t.pumpAndSettle();
}

Finder _tab(int index) => find.byKey(ValueKey('blocking-editor-tab-$index'));

void main() {
  testWidgets('standalone blocking opens without signing in or a back route', (
    t,
  ) async {
    final host = _Host()..plans = [_study];
    await t.pumpWidget(
      MaterialApp(
        theme: AppTheme.liquidGlass,
        home: Scaffold(
          body: WindowsBlockingPage(command: host.command, standalone: true),
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(host.calls, ['status']);
    expect(find.text('Study'), findsOneWidget);
    expect(find.byTooltip('Back'), findsNothing);
    expect(find.text('Block on this PC'), findsOneWidget);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    host.plans.clear();
    host.revision++;
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await t.pumpAndSettle();
    expect(host.calls, ['status', 'status']);
    expect(find.text('Study'), findsNothing);
    expect(t.takeException(), isNull);
  });

  test('ordinary Flutter hosts cannot issue desktop commands', () {
    expect(windowsBlockingAvailable, isFalse);
    expect(() => windowsBlockingCommand('status'), throwsStateError);
  });

  testWidgets(
    'a desktop plan saves a process and a section before explicit opt-in',
    (t) async {
      final host = _Host();
      await _open(t, host);
      expect(host.calls, ['status']);
      expect(
        t.widget<SwitchListTile>(find.byType(SwitchListTile)).onChanged,
        isNull,
      );
      await _tap(t, find.text('Add'));
      expect(host.calls, ['status']);
      expect(find.text('Focus session'), findsNothing);
      expect(find.text('Shared daily budget'), findsNothing);
      await t.enterText(find.widgetWithText(TextField, 'Name'), 'Study');
      await _tap(t, _tab(1));
      await _tap(t, find.text('Example'));
      await _tap(t, _tab(2));
      await t.enterText(
        find.widgetWithText(TextField, 'Search or add domain'),
        'https://www.youtube.com/shorts/abc?private=123',
      );
      await _tap(t, find.byTooltip('Add website'));
      await _tap(t, find.text('Only this section'));
      await _tap(t, find.text('Save'));
      expect(host.calls, ['status', 'catalog', 'save']);
      final plan = host.plans.single;
      expect(plan.apps, {'example'});
      expect(plan.sites, {'youtube.com/shorts'});
      expect(plan.always, isTrue);
      expect(plan.focus, isFalse);
      expect(plan.budget, 0);
      expect(host.enabled, isFalse);
      expect(find.text('Always · 1 app · 1 site'), findsOneWidget);
      host.cancel = true;
      await _tap(t, find.text('Block on this PC'));
      expect(host.enabled, isFalse);
      expect(find.textContaining('Could not'), findsNothing);
      host.cancel = false;
      await _tap(t, find.text('Block on this PC'));
      expect(host.enabled, isTrue);
      expect(host.revision, 8);
    },
  );

  testWidgets(
    'editing merges Windows process casing and retains closed apps and failed drafts',
    (t) async {
      final host = _Host()
        ..plans = [
          const BlockingPlan(
            id: 'a',
            name: 'Study',
            apps: {'Example', 'Closed'},
            always: true,
          ),
        ];
      await _open(t, host);
      await _tap(t, find.text('Study'));
      await _tap(t, _tab(1));
      expect(find.text('Example'), findsOneWidget);
      expect(find.text('Closed'), findsOneWidget);
      await _tap(t, find.text('Example'));
      await _tap(t, find.byTooltip('Refresh open apps'));
      expect(host.calls, ['status', 'catalog', 'catalog']);
      host.reject = true;
      await _tap(t, find.text('Save'));
      expect(find.textContaining('Internal details'), findsNothing);
      expect(find.text('Edit plan'), findsOneWidget);
      expect(host.revision, 6);
      host.reject = false;
      await _tap(t, find.text('Save'));
      expect(host.plans.single.apps, {'Closed'});
      expect(host.plans.single.id, 'a');
    },
  );

  testWidgets(
    'master and per-plan writes serialize, deletion requires confirmation',
    (t) async {
      final host = _Host()..plans = [_study];
      await _open(t, host);
      host.wait = Completer<void>();
      await t.tap(find.text('Block on this PC'));
      await t.pump();
      expect(t.widget<Switch>(find.byType(Switch).last).onChanged, isNull);
      expect(host.calls, ['status', 'save']);
      host.wait!.complete();
      await t.pumpAndSettle();
      await _tap(t, find.byType(Switch).last);
      expect(host.plans.single.enabled, isFalse);
      expect(host.enabled, isTrue);
      await _tap(t, find.byTooltip('Delete plan'));
      await _tap(t, find.text('Cancel'));
      expect(host.plans, hasLength(1));
      await _tap(t, find.byTooltip('Delete plan'));
      await _tap(t, find.text('Delete'));
      expect(host.plans, isEmpty);
      expect(host.enabled, isFalse);
      expect(host.revision, 9);
      expect(
        t.widget<SwitchListTile>(find.byType(SwitchListTile)).value,
        isFalse,
      );
    },
  );

  testWidgets('editing timer rules does not enumerate processes', (t) async {
    final host = _Host()..plans = [_study];
    await _open(t, host);
    await _tap(t, find.text('Study'));
    await _tap(t, find.text('15m'));
    await _tap(t, find.text('Save'));
    expect(host.calls, ['status', 'save']);
    expect(host.plans.single.always, isFalse);
    expect(
      host.plans.single.until,
      greaterThan(DateTime.now().millisecondsSinceEpoch),
    );
    expect(find.text('Timer · 1 app · 1 site'), findsOneWidget);
    await t.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
    'failed reads retry without replacing plans with a demo at large text',
    (t) async {
      final host = _Host()
        ..plans = [_study]
        ..reject = true;
      await _open(t, host, compact: true);
      expect(find.text('Add'), findsNothing);
      host.reject = false;
      await _tap(t, find.text('Reload plans'));
      await t.scrollUntilVisible(find.text('Study'), 260);
      await t.pumpAndSettle();
      expect(find.text('Study'), findsOneWidget);
      expect(host.calls, ['status', 'status']);
      expect(t.takeException(), isNull);
    },
  );
}
