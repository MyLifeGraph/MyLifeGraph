import 'dart:async';
import 'dart:collection';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_life_graph/core/theme/app_theme.dart';
import 'package:my_life_graph/core/widgets/app_backdrop.dart';
import 'package:my_life_graph/features/focus_protection/domain/blocking_plan.dart';
import 'package:my_life_graph/features/focus_protection/presentation/pages/blocking_page.dart';

import 'support/ui_catalog_capture.dart';

final _catalog = <Map>[
  {'packageName': 'com.instagram.android', 'label': 'Instagram'},
  {'packageName': 'com.google.android.youtube', 'label': 'YouTube'},
  {'packageName': 'example.game', 'label': 'Example game', 'category': 'Games'},
  for (var i = 0; i < 100; i++)
    {'packageName': 'example.app$i', 'label': 'App $i'},
];

Future<void> _pumpEditor(
  WidgetTester tester, {
  double width = 390,
  double scale = 1,
  double keyboard = 0,
  bool modal = false,
  Future<void> Function(BlockingPlan)? save,
  Future<List<Map>> Function()? loadCatalog,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = Size(width, 844);
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final editor = BlockingPlanEditor(
    plan: const BlockingPlan(
      id: 'test',
      name: 'Study',
      focus: true,
      apps: {'example.app99'},
      sites: {'example.com'},
    ),
    catalog: _catalog,
    usageGranted: true,
    websiteAllowed: true,
    onSave: save,
    loadCatalog: loadCatalog,
  );
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.liquidGlass,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: TextScaler.linear(scale),
          viewInsets: EdgeInsets.only(bottom: keyboard),
          padding: const EdgeInsets.only(bottom: 24),
        ),
        child: modal ? AppBackdrop(child: child!) : child!,
      ),
      home: Scaffold(
        body: modal
            ? Builder(
                builder: (context) => TextButton(
                  onPressed: () => showModalBottomSheet<BlockingPlan>(
                    context: context,
                    isScrollControlled: true,
                    useSafeArea: true,
                    enableDrag: false,
                    builder: (_) => editor,
                  ),
                  child: const Text('Open picker'),
                ),
              )
            : editor,
      ),
    ),
  );
  await tester.pumpAndSettle();
  if (modal) {
    await tester.tap(find.text('Open picker'));
    await tester.pumpAndSettle();
  }
}

Finder get _save => find.widgetWithText(FilledButton, 'Save');
Finder get _toggle => find.byKey(const ValueKey('blocking-footer-apps-toggle'));
Finder get _outer => find
    .descendant(
      of: find.byKey(const ValueKey('blocking-editor-scroll')),
      matching: find.byType(Scrollable),
    )
    .first;

class _ObservedApp extends MapView<dynamic, dynamic> {
  _ObservedApp(super.map);

  int categoryReads = 0;

  @override
  dynamic operator [](Object? key) {
    if (key == 'category') categoryReads++;
    return super[key];
  }
}

void main() {
  testWidgets(
    'catalog presets are indexed once and use the first package row',
    (tester) async {
      final catalog = [
        for (final app in _catalog) _ObservedApp(app),
        _ObservedApp({
          'packageName': 'com.instagram.android',
          'label': 'Duplicate',
          'category': 'Games',
        }),
      ];
      int reads() => catalog.fold(0, (sum, app) => sum + app.categoryReads);
      await _pumpEditor(tester, loadCatalog: () async => catalog);
      await tester.tap(_toggle);
      await tester.pumpAndSettle();
      final initial = reads();
      final games = find.widgetWithText(FilterChip, 'Games');
      await tester.ensureVisible(games);
      await tester.tap(games);
      await tester.pumpAndSettle();
      expect(tester.widget<FilterChip>(games).selected, isTrue);
      expect(
        tester
            .widget<CheckboxListTile>(
              find.widgetWithText(CheckboxListTile, 'Instagram'),
            )
            .value,
        isFalse,
      );
      expect(find.text('Duplicate'), findsNothing);
      final game = find.widgetWithText(CheckboxListTile, 'Example game');
      await tester.tap(game);
      await tester.pumpAndSettle();
      expect(tester.widget<FilterChip>(games).selected, isFalse);
      expect(
        reads(),
        initial,
        reason: 'Selection must reuse the catalog index',
      );
      expect(initial, _catalog.length);
    },
  );

  testWidgets('a new downward pull at the top dismisses without saving', (
    tester,
  ) async {
    var saves = 0;
    await _pumpEditor(tester, modal: true, save: (_) async => saves++);
    await tester.drag(
      find.byKey(const ValueKey('blocking-editor-scroll')),
      const Offset(0, 220),
    );
    await tester.pumpAndSettle();
    expect(find.byType(BlockingPlanEditor), findsNothing);
    expect(saves, 0);
  });
  testWidgets(
    'catalog failure can retry without losing current selections or draft',
    (tester) async {
      var reads = 0;
      await _pumpEditor(
        tester,
        loadCatalog: () async {
          if (++reads == 1) throw StateError('Unavailable');
          return _catalog;
        },
      );
      await tester.enterText(find.widgetWithText(TextField, 'Study'), 'Kept');
      await tester.tap(find.byKey(const ValueKey('blocking-editor-tab-1')));
      await tester.pumpAndSettle();
      expect(find.text('Could not load apps. Try again.'), findsOneWidget);
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();
      expect(find.text('Could not load apps. Try again.'), findsNothing);
      expect(find.widgetWithText(TextField, 'Kept'), findsOneWidget);
      expect(
        tester
            .widget<CheckboxListTile>(
              find.byKey(const ValueKey('blocking-app-example.app99')),
            )
            .value,
        isTrue,
      );
    },
  );
  testWidgets(
    'scrolled app list blocks dismissal until a fresh pull from its top',
    (tester) async {
      await _pumpEditor(tester, modal: true);
      await tester.tap(find.byKey(const ValueKey('blocking-editor-tab-1')));
      await tester.pumpAndSettle();
      final apps = find.byKey(const ValueKey('blocking-app-list'));
      final position = tester
          .state<ScrollableState>(
            find.descendant(of: apps, matching: find.byType(Scrollable)).first,
          )
          .position;
      position.jumpTo(120);
      await tester.pumpAndSettle();
      await tester.drag(
        find.byKey(const ValueKey('blocking-editor-scroll')),
        const Offset(0, 250),
      );
      await tester.pumpAndSettle();
      expect(find.byType(BlockingPlanEditor), findsOneWidget);
      position.jumpTo(120);
      await tester.pumpAndSettle();
      await tester.drag(apps, const Offset(0, 800));
      await tester.pumpAndSettle();
      expect(find.byType(BlockingPlanEditor), findsOneWidget);
      expect(position.pixels, closeTo(position.minScrollExtent, 1));
      await tester.drag(apps, const Offset(0, 220));
      await tester.pumpAndSettle();
      expect(find.byType(BlockingPlanEditor), findsNothing);
    },
  );
  testWidgets('returning from a scrolled section cannot dismiss the editor', (
    tester,
  ) async {
    await _pumpEditor(tester, width: 320, scale: 2, modal: true);
    final position = tester.state<ScrollableState>(_outer).position;
    expect(position.maxScrollExtent, greaterThan(0));
    position.jumpTo(position.maxScrollExtent.clamp(0, 120));
    await tester.pumpAndSettle();
    final height = tester
        .getSize(find.byKey(const ValueKey('blocking-editor-scroll')))
        .height;
    await tester.drag(
      find.byKey(const ValueKey('blocking-editor-scroll')),
      const Offset(0, 1000),
    );
    await tester.pumpAndSettle();
    expect(find.byType(BlockingPlanEditor), findsOneWidget);
    expect(
      tester
          .getSize(find.byKey(const ValueKey('blocking-editor-scroll')))
          .height,
      closeTo(height, 1),
    );
    expect(_save.hitTestable(), findsOneWidget);
  });
  for (final setting in [
    (390.0, 1.0, 0.0),
    (320.0, 2.0, 0.0),
    (320.0, 2.0, 300.0),
  ]) {
    testWidgets('Save and section switch reachable with 103 apps at $setting', (
      tester,
    ) async {
      await _pumpEditor(
        tester,
        width: setting.$1,
        scale: setting.$2,
        keyboard: setting.$3,
      );
      expect(_save.hitTestable(), findsOneWidget);
      expect(_toggle.hitTestable(), findsOneWidget);
      expect(
        tester.getBottomRight(_save).dy,
        lessThanOrEqualTo(844 - setting.$3 - 24),
      );
      await tester.drag(
        find.byKey(const ValueKey('blocking-editor-scroll')),
        const Offset(0, -600),
      );
      await tester.pumpAndSettle();
      // Dragging can expand the sheet itself; Save remains pinned to it.
      expect(_save.hitTestable(), findsOneWidget);
      expect(_toggle.hitTestable(), findsOneWidget);
      await tester.tap(_toggle);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('blocking-app-list')), findsOneWidget);
      await tester.tap(_toggle);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('blocking-app-list')), findsNothing);
      expect(_save.hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('presets reflect full selection, sections/search preserve it', (
    tester,
  ) async {
    BlockingPlan? submitted;
    await _pumpEditor(tester, save: (plan) async => submitted = plan);
    await tester.tap(_toggle);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.widgetWithText(FilterChip, 'Social media').first,
      250,
      scrollable: _outer,
    );
    final social = find.widgetWithText(FilterChip, 'Social media').first;
    final games = find.widgetWithText(FilterChip, 'Games');
    await tester.ensureVisible(social);
    await tester.pumpAndSettle();
    await tester.tap(social);
    await tester.pumpAndSettle();
    expect(tester.widget<FilterChip>(social).selected, isTrue);
    expect(tester.widget<FilterChip>(games).selected, isFalse);
    await tester.tap(games);
    await tester.pumpAndSettle();
    expect(tester.widget<FilterChip>(games).selected, isTrue);
    final instagram = find.widgetWithText(CheckboxListTile, 'Instagram');
    final checkbox = tester.widget<CheckboxListTile>(instagram);
    expect(checkbox.value, isTrue);
    expect(checkbox.checkboxScaleFactor, greaterThan(1));
    expect(checkbox.activeColor, AppTheme.liquidGlass.colorScheme.primary);
    expect(checkbox.checkColor, AppTheme.liquidGlass.colorScheme.onPrimary);
    await tester.tap(instagram);
    await tester.pumpAndSettle();
    expect(tester.widget<FilterChip>(social).selected, isFalse);
    await tester.tap(social);
    await tester.pumpAndSettle();
    final appsTop = tester.getTopLeft(
      find.byKey(const ValueKey('blocking-editor-tab-1')),
    );
    final footer = tester.getRect(
      find.byKey(const ValueKey('blocking-save-footer')),
    );
    await tester.drag(
      find.byKey(const ValueKey('blocking-app-list')),
      const Offset(0, -500),
    );
    await tester.pumpAndSettle();
    expect(
      tester.getTopLeft(find.byKey(const ValueKey('blocking-editor-tab-1'))),
      appsTop,
    );
    expect(
      tester.getRect(find.byKey(const ValueKey('blocking-save-footer'))),
      footer,
    );
    await tester.tap(_toggle);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('blocking-app-list')), findsNothing);
    await tester.tap(_toggle);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'Search apps'),
      'no matching app',
    );
    await tester.pumpAndSettle();
    await tester.tap(_save);
    await tester.pumpAndSettle();
    expect(submitted!.apps, {
      'example.app99',
      'com.instagram.android',
      'com.google.android.youtube',
      'example.game',
    });
    expect(submitted!.sites, {'example.com'});
  });

  testWidgets(
    'failure retains selection; pending save excludes keyboard edits',
    (tester) async {
      final pending = Completer<void>();
      var calls = 0;
      await _pumpEditor(
        tester,
        save: (_) async {
          calls++;
          if (calls == 1) throw StateError('Try again');
          await pending.future;
        },
      );
      await tester.tap(_save);
      await tester.pumpAndSettle();
      expect(find.text('Try again'), findsOneWidget);
      expect(find.text('1 app · 1 site'), findsOneWidget);
      await tester.tap(_save);
      await tester.pump();
      expect(
        tester.widget<ExcludeFocus>(find.byType(ExcludeFocus).first).excluding,
        isTrue,
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pump();
      expect(calls, 2);
      pending.complete();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );

  if (captureUiCatalog) {
    testWidgets('picker layout visual catalog', (tester) async {
      await loadCatalogFonts();
      await _pumpEditor(tester, modal: true);
      await tester.tap(_toggle);
      await tester.pumpAndSettle();
      expect(
        find.widgetWithText(FilterChip, 'Social media').first.hitTestable(),
        findsOneWidget,
      );
      await tester.tap(find.widgetWithText(FilterChip, 'Social media').first);
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byKey(const ValueKey('blocking-editor-tab-1')),
      );
      await tester.pumpAndSettle();
      await captureCatalog(tester, 'blocking-picker-expanded');
      await tester.tap(_toggle);
      await tester.pumpAndSettle();
      await captureCatalog(tester, 'blocking-picker-collapsed');
    });
  }
}
