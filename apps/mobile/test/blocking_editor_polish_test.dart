import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_life_graph/core/theme/app_theme.dart';
import 'package:my_life_graph/core/widgets/app_backdrop.dart';
import 'package:my_life_graph/core/widgets/app_surface.dart';
import 'package:my_life_graph/features/focus_protection/domain/blocking_plan.dart';
import 'package:my_life_graph/features/focus_protection/presentation/pages/blocking_page.dart';
import 'package:my_life_graph/features/focus_protection/presentation/widgets/blocking_target_list.dart';

import 'support/ui_catalog_capture.dart';

const _catalog = <Map>[
  {'packageName': 'example.calculator', 'label': 'Calculator'},
  {'packageName': 'com.instagram.android', 'label': 'Instagram'},
  {'packageName': 'com.google.android.youtube', 'label': 'YouTube'},
  {'packageName': 'example.game', 'label': 'Puzzle', 'category': 'Games'},
  {'packageName': 'example.notes', 'label': 'Notes'},
];
const _plan = BlockingPlan(
  id: 'editor-polish',
  name: 'Study',
  focus: true,
  apps: {'example.notes', 'com.instagram.android'},
  sites: {'instagram.com', 'university.example'},
);

Finder get _outer => find
    .descendant(
      of: find.byKey(const ValueKey('blocking-editor-scroll')),
      matching: find.byType(Scrollable),
    )
    .first;
Finder get _save => find.widgetWithText(FilledButton, 'Save');
Finder get _windows => find.byKey(const ValueKey('blocking-windows-toggle'));
Finder get _budget => find.byKey(const ValueKey('blocking-budget-toggle'));
Finder _app(String label) => find.widgetWithText(CheckboxListTile, label);
Finder _site(String domain) => find.byKey(ValueKey('blocking-site-$domain'));

Future<void> _open(
  WidgetTester tester, {
  BlockingPlan plan = _plan,
  ThemeData? theme,
  bool large = false,
  bool usageGranted = true,
  bool websiteAllowed = true,
  bool modal = false,
  Future<void> Function(BlockingPlan)? save,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = Size(large ? 320 : 390, 844);
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: theme ?? AppTheme.liquidGlass,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: TextScaler.linear(large ? 2 : 1),
          disableAnimations: true,
        ),
        child: AppBackdrop(child: child!),
      ),
      home: Scaffold(
        body: Builder(
          builder: (context) {
            final editor = BlockingPlanEditor(
              plan: plan,
              catalog: _catalog,
              usageGranted: usageGranted,
              websiteAllowed: websiteAllowed,
              onSave: save,
            );
            return modal
                ? TextButton(
                    onPressed: () => showModalBottomSheet<BlockingPlan>(
                      context: context,
                      isScrollControlled: true,
                      useSafeArea: true,
                      builder: (_) => editor,
                    ),
                    child: const Text('Open editor'),
                  )
                : editor;
          },
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  if (modal) {
    await tester.tap(find.text('Open editor'));
    await tester.pumpAndSettle();
  }
}

Future<void> _reveal(WidgetTester tester, Finder target) async {
  if (target.evaluate().isEmpty) {
    for (final index in [1, 2, 0]) {
      await tester.ensureVisible(
        find.byKey(ValueKey('blocking-editor-tab-$index')),
      );
      await tester.tap(find.byKey(ValueKey('blocking-editor-tab-$index')));
      await tester.pumpAndSettle();
      if (target.evaluate().isNotEmpty) break;
    }
  }
  await tester.scrollUntilVisible(target, 170, scrollable: _outer);
  await tester.pumpAndSettle();
}

List<String> _visibleAppOrder(WidgetTester tester) => tester
    .widget<BlockingTargetList>(find.byType(BlockingTargetList))
    .orderedIds
    .map(
      (id) =>
          _catalog.firstWhere((app) => app['packageName'] == id)['label']
              as String,
    )
    .toList();

void main() {
  testWidgets(
    'domain limit applies to the host only and keeps corrections editable',
    (tester) async {
      BlockingPlan? saved;
      await _open(tester, modal: true, save: (p) async => saved = p);
      final field = find.widgetWithText(TextField, 'Search or add domain');
      await _reveal(tester, field);
      final valid = ['a' * 63, 'b' * 63, 'c' * 63, 'd' * 61].join('.');
      expect(valid.length, 253);
      final invalid = '${valid}e';
      await tester.enterText(field, invalid);
      await tester.tap(find.byTooltip('Add website'));
      await tester.pumpAndSettle();
      expect(find.text('Enter a domain, e.g. instagram.com'), findsOneWidget);
      expect(tester.widget<TextField>(field).controller!.text, invalid);
      expect(saved, isNull);
      await tester.enterText(field, 'https://$valid./a/long/path?q=x');
      await tester.tap(find.byTooltip('Add website'));
      await tester.pumpAndSettle();
      expect(find.text('Enter a domain, e.g. instagram.com'), findsNothing);
      await tester.tap(find.text('Entire website'));
      await tester.pumpAndSettle();
      await tester.tap(_save);
      await tester.pumpAndSettle();
      expect(saved!.sites, {..._plan.sites, valid});
      expect(tester.takeException(), isNull);
    },
  );

  for (final apps in [true, false]) {
    testWidgets(
      'cannot submit 501 ${apps ? "apps" : "sites"} or drop an existing selection',
      (tester) async {
        final existing = {for (var i = 0; i < 500; i++) 'item$i.example'};
        final plan = BlockingPlan(
          id: 'maximum',
          name: 'Study',
          focus: true,
          apps: apps ? existing : const {},
          sites: apps ? const {} : existing,
        );
        BlockingPlan? saved;
        await _open(
          tester,
          plan: plan,
          modal: true,
          save: (p) async => saved = p,
        );
        if (apps) {
          await _reveal(tester, _app('Calculator'));
          await tester.tap(_app('Calculator'));
        } else {
          final field = find.widgetWithText(TextField, 'Search or add domain');
          await _reveal(tester, field);
          await tester.enterText(field, 'extra.example');
          await tester.tap(find.byTooltip('Add website'));
        }
        await tester.pumpAndSettle();
        await tester.tap(_save);
        await tester.pumpAndSettle();
        expect(saved, isNull);
        expect(find.byType(BlockingPlanEditor), findsOneWidget);
        expect(
          find.text('Select up to 500 ${apps ? "apps" : "websites"} per plan.'),
          findsOneWidget,
        );
        final remove = apps ? _app('Calculator') : _site('item0.example');
        await tester.ensureVisible(remove);
        await tester.tap(remove);
        await tester.pumpAndSettle();
        await tester.tap(_save);
        await tester.pumpAndSettle();
        expect(
          apps ? saved!.apps : saved!.sites,
          apps
              ? existing
              : ({...existing, 'extra.example'}..remove('item0.example')),
        );
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('revoked usage cannot submit a retained budget for new targets', (
    tester,
  ) async {
    BlockingPlan? saved;
    const plan = BlockingPlan(
      id: 'retained',
      name: 'Study',
      apps: {'example.notes'},
      focus: true,
      budget: 45,
    );
    await _open(
      tester,
      usageGranted: false,
      plan: plan,
      modal: true,
      save: (p) async => saved = p,
    );
    await _reveal(tester, _app('Calculator'));
    await tester.tap(_app('Calculator'));
    await tester.pumpAndSettle();
    await tester.tap(_save);
    await tester.pumpAndSettle();
    expect(saved, isNull);
    expect(find.textContaining('Enable usage access'), findsOneWidget);
    await _reveal(tester, _budget);
    await tester.tap(_budget);
    await tester.pumpAndSettle();
    await tester.tap(_save);
    await tester.pumpAndSettle();
    expect(saved!.budget, 0);
    expect(saved!.apps, {...plan.apps, 'example.calculator'});
    expect(tester.takeException(), isNull);
  });

  for (final budget in [false, true]) {
    testWidgets(
      'minutes stay editable above a short keyboard, budget=$budget',
      (tester) async {
        await loadCatalogFonts();
        BlockingPlan? saved;
        await _open(
          tester,
          large: true,
          modal: true,
          save: (p) async => saved = p,
        );
        if (budget) {
          await _reveal(tester, _budget);
          await tester.tap(_budget);
          await tester.pumpAndSettle();
        }
        final action = find.text(budget ? 'Custom budget' : 'Custom');
        await _reveal(tester, action);
        await tester.tap(action);
        await tester.pumpAndSettle();
        final field = find.widgetWithText(TextField, 'Minutes');
        final confirm = find.descendant(
          of: find.byType(Dialog),
          matching: _save,
        );
        await tester.tap(field);
        tester.view.viewInsets = const FakeViewPadding(bottom: 335);
        addTearDown(tester.view.resetViewInsets);
        await tester.pumpAndSettle();
        for (final invalid in ['0', '1441', '-1', '']) {
          await tester.enterText(field, invalid);
          await tester.pumpAndSettle();
          expect(tester.widget<FilledButton>(confirm).onPressed, isNull);
        }
        await tester.enterText(field, '37');
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(tester.getRect(field).bottom, lessThan(844 - 335));
        await tester.tap(confirm);
        tester.view.resetViewInsets();
        await tester.pumpAndSettle();
        expect(saved, isNull);
        await tester.tap(_save);
        await tester.pumpAndSettle();
        expect(saved!.budget, budget ? 37 : 0);
        expect(saved!.until > 0, !budget);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets(
    'closing a changed draft never saves; reopening restores original',
    (tester) async {
      var saves = 0;
      await _open(tester, modal: true, save: (_) async => saves++);
      await _reveal(tester, _windows);
      await tester.tap(_windows);
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.byTooltip('Close'),
        -170,
        scrollable: _outer,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();
      expect(saves, 0);
      expect(find.text('Open editor'), findsOneWidget);
      await tester.tap(find.text('Open editor'));
      await tester.pumpAndSettle();
      await _reveal(tester, _windows);
      expect(tester.widget<SwitchListTile>(_windows).value, isFalse);
      expect(_plan.windows, isEmpty);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('website category suggestions never implicitly select targets', (
    tester,
  ) async {
    BlockingPlan? submitted;
    await _open(tester, save: (p) async => submitted = p);
    final video = find.widgetWithText(FilterChip, 'Video');
    await _reveal(tester, video);
    await tester.tap(video);
    await tester.pumpAndSettle();
    expect(tester.widget<FilterChip>(video).selected, isTrue);
    expect(
      tester.widget<CheckboxListTile>(_site('youtube.com')).value,
      isFalse,
    );
    expect(tester.widget<CheckboxListTile>(_site('twitch.tv')).value, isFalse);
    expect(
      tester.widget<CheckboxListTile>(_site('instagram.com')).value,
      isTrue,
    );
    await tester.tap(_save);
    await tester.pumpAndSettle();
    expect(submitted!.sites, _plan.sites);
  });

  testWidgets('selected apps first; deselection restores original position', (
    tester,
  ) async {
    await _open(tester);
    await _reveal(tester, find.byKey(const ValueKey('blocking-app-list')));
    final opening = _visibleAppOrder(tester);
    expect(opening.take(2).toSet(), {'Instagram', 'Notes'});
    expect(opening.skip(2).toList(), ['Calculator', 'YouTube', 'Puzzle']);
    final selected = _app(opening.first);
    await tester.ensureVisible(selected);
    await tester.tap(selected);
    await tester.pumpAndSettle();
    expect(_visibleAppOrder(tester), [
      'Notes',
      'Calculator',
      'Instagram',
      'YouTube',
      'Puzzle',
    ]);
    final tile = tester.widget<CheckboxListTile>(selected);
    expect(tile.value, isFalse);
    expect(tile.contentPadding, EdgeInsets.zero);
    expect(tile.checkboxScaleFactor, 1.25);
    expect(_save.hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('disabled rule toggles hide settings and exclude them on Save', (
    tester,
  ) async {
    BlockingPlan? submitted;
    await _open(
      tester,
      plan: const BlockingPlan(
        id: 'existing',
        name: 'Study',
        apps: {'example.notes'},
        focus: true,
        windows: [BlockingWindow()],
        budget: 45,
      ),
      save: (p) async => submitted = p,
    );
    expect(tester.widget<SwitchListTile>(_windows).value, isTrue);
    expect(tester.widget<SwitchListTile>(_budget).value, isTrue);
    expect(find.text('Block when any rule applies.'), findsNothing);
    await _reveal(tester, _windows);
    await tester.tap(_windows);
    await tester.pumpAndSettle();
    expect(find.text('Add time'), findsNothing);
    await _reveal(tester, _budget);
    await tester.tap(_budget);
    await tester.pumpAndSettle();
    expect(find.byType(DropdownButtonFormField<int>), findsNothing);
    await tester.tap(_save);
    await tester.pumpAndSettle();
    expect(submitted!.windows, isEmpty);
    expect(submitted!.budget, 0);
    expect(submitted!.focus, isTrue);
    expect(submitted!.apps, {'example.notes'});
  });

  testWidgets('rules begin compact; time and budget switches reveal controls', (
    tester,
  ) async {
    await _open(tester);
    expect(tester.widget<SwitchListTile>(_windows).value, isFalse);
    expect(tester.widget<SwitchListTile>(_budget).value, isFalse);
    expect(find.text('Add time'), findsNothing);
    expect(find.byType(DropdownButtonFormField<int>), findsNothing);
    await _reveal(tester, _windows);
    await tester.tap(_windows);
    await tester.pumpAndSettle();
    expect(find.text('Add time'), findsOneWidget);
    await _reveal(tester, _budget);
    await tester.tap(_budget);
    await tester.pumpAndSettle();
    expect(find.byType(DropdownButtonFormField<int>), findsOneWidget);
    final rules = find.ancestor(
      of: find.text('Rules'),
      matching: find.byType(AppSurface),
    );
    expect(
      find.descendant(of: rules, matching: find.text('Block now')),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'revoked usage permits removing retained budget but no new budget',
    (tester) async {
      BlockingPlan? submitted;
      await _open(
        tester,
        usageGranted: false,
        plan: const BlockingPlan(
          id: 'retained',
          name: 'Study',
          apps: {'example.notes'},
          focus: true,
          budget: 45,
        ),
        save: (p) async => submitted = p,
      );
      final values = tester
          .widget<DropdownButton<int>>(
            find.descendant(
              of: find.byType(DropdownButtonFormField<int>),
              matching: find.byType(DropdownButton<int>),
            ),
          )
          .items!
          .map((item) => item.value!);
      expect(values.every((value) => value <= 45), isTrue);
      await _reveal(tester, _budget);
      await tester.tap(_budget);
      await tester.pumpAndSettle();
      await tester.tap(_save);
      await tester.pumpAndSettle();
      expect(submitted!.budget, 0);
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
      await _open(tester, usageGranted: false);
      expect(tester.widget<SwitchListTile>(_budget).onChanged, isNull);
    },
  );

  testWidgets(
    'websites normalize/deduplicate and remain selectable list rows',
    (tester) async {
      BlockingPlan? submitted;
      await _open(tester, save: (p) async => submitted = p);
      await _reveal(tester, _site('instagram.com'));
      expect(
        tester.widget<CheckboxListTile>(_site('instagram.com')).value,
        isTrue,
      );
      expect(
        tester.widget<CheckboxListTile>(_site('instagram.com')).secondary,
        isA<SvgPicture>(),
      );
      expect(
        tester.widget<CheckboxListTile>(_site('university.example')).secondary,
        isA<Icon>(),
      );
      await tester.tap(_site('instagram.com'));
      await tester.pumpAndSettle();
      expect(
        tester.widget<CheckboxListTile>(_site('instagram.com')).value,
        isFalse,
      );
      final domain = find.widgetWithText(TextField, 'Search or add domain');
      await _reveal(tester, domain);
      await tester.enterText(domain, 'https://NEW.example./path');
      await tester.tap(find.byTooltip('Add website'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Entire website'));
      await tester.pumpAndSettle();
      await tester.enterText(domain, 'new.example');
      await tester.tap(find.byTooltip('Add website'));
      await tester.pumpAndSettle();
      expect(_site('new.example'), findsOneWidget);
      expect(
        tester.widget<CheckboxListTile>(_site('new.example')).value,
        isTrue,
      );
      await tester.tap(_save);
      await tester.pumpAndSettle();
      expect(submitted!.sites, {'university.example', 'new.example'});
    },
  );

  testWidgets(
    'revoked website access permits only retained target reductions',
    (tester) async {
      BlockingPlan? submitted;
      await _open(
        tester,
        websiteAllowed: false,
        save: (p) async => submitted = p,
      );
      await _reveal(tester, _site('instagram.com'));
      expect(
        tester.widget<CheckboxListTile>(_site('instagram.com')).value,
        isTrue,
      );
      await tester.tap(_site('instagram.com'));
      await tester.pumpAndSettle();
      // Revoking website access must never prevent removing a saved target.
      expect(
        tester.widget<CheckboxListTile>(_site('instagram.com')).value,
        isFalse,
      );
      expect(find.byTooltip('Add website'), findsNothing);
      await tester.tap(_save);
      await tester.pumpAndSettle();
      expect(submitted!.sites, {'university.example'});
      expect(submitted!.apps, _plan.apps);
    },
  );

  final themes = {
    'glass': AppTheme.liquidGlass,
    'dark': AppTheme.dark,
    'light': AppTheme.light,
    'space': AppTheme.space,
  };
  for (final theme in themes.entries) {
    testWidgets('${theme.key}: compact editor retains actions at 320px/200%', (
      tester,
    ) async {
      await _open(tester, theme: theme.value, large: true);
      expect(_save.hitTestable(), findsOneWidget);
      await _reveal(tester, _windows);
      await tester.tap(_windows);
      await tester.pumpAndSettle();
      await _reveal(tester, _budget);
      await tester.tap(_budget);
      await tester.pumpAndSettle();
      await _reveal(
        tester,
        find.widgetWithText(TextField, 'Search or add domain'),
      );
      expect(_save.hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  if (captureUiCatalog) {
    testWidgets('approved blocking editor real renderer catalog', (
      tester,
    ) async {
      await loadCatalogFonts();
      await _open(tester);
      // The tab and the panel share the same title. Scroll the panel only.
      final rules = find.descendant(
        of: find.byKey(const ValueKey('blocking-rules')),
        matching: find.text('Rules'),
      );
      await tester.ensureVisible(rules);
      await tester.pumpAndSettle();
      await captureCatalog(tester, 'blocking-editor-rules-off');
      await _reveal(tester, _windows);
      await tester.tap(_windows);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Add time'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Save').last);
      await tester.pumpAndSettle();
      await _reveal(tester, _budget);
      await tester.tap(_budget);
      await tester.pumpAndSettle();
      await tester.ensureVisible(rules);
      await captureCatalog(tester, 'blocking-editor-rules-on');
      await _reveal(tester, find.byKey(const ValueKey('blocking-app-list')));
      await captureCatalog(tester, 'blocking-editor-apps-selected-first');
      await _reveal(tester, _site('instagram.com'));
      await captureCatalog(tester, 'blocking-editor-websites');
      expect(tester.takeException(), isNull);
    });
  }
}
