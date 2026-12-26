import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_life_graph/composition/widgets/app_header_actions.dart';
import 'package:my_life_graph/core/widgets/app_page.dart';

void main() {
  for (final scale in [1.0, 1.3, 2.0]) {
    testWidgets('Today heading keeps whole actions at 320px and $scale', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 800);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: Scaffold(
              body: MediaQuery(
                data: MediaQueryData(textScaler: TextScaler.linear(scale)),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: AppPageHeading(
                    title: const Text('Today', style: TextStyle(fontSize: 28)),
                    subtitle: const Text('Monday, September 14'),
                    actions: AppHeaderActions(
                      pageActions: [
                        for (var i = 0; i < 3; i++)
                          IconButton(
                            tooltip: 'Action $i',
                            onPressed: () {},
                            icon: const Icon(Icons.refresh),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final title = tester.getRect(find.text('Today'));
      final island = tester.getRect(
        find.byKey(const ValueKey('header-action-island')),
      );
      expect(island.right, 304);
      expect(island.width, isIn([48, 92, 136, 180]));
      if (scale < 1.5) {
        expect(title.center.dy, closeTo(island.center.dy, .01));
        expect(title.right, lessThanOrEqualTo(island.left - 8));
      } else {
        expect(title.top, greaterThan(island.bottom));
      }
      expect(
        tester.getTopLeft(find.text('Monday, September 14')).dy,
        greaterThan(title.bottom),
      );
      await tester.ensureVisible(find.byTooltip('Settings'));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Settings').hitTestable(), findsOneWidget);
      expect(tester.getRect(find.text('Today')), title);
      expect(tester.takeException(), isNull);
    });
  }
}
