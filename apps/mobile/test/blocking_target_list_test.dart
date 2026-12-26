import 'dart:collection';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_life_graph/features/focus_protection/presentation/widgets/blocking_target_list.dart';

class _ObservedSelection extends UnmodifiableSetView<String> {
  _ObservedSelection(super.source);
  int reads = 0;

  @override
  bool contains(Object? element) {
    reads++;
    return super.contains(element);
  }
}

class _ObservedTargets extends UnmodifiableListView<String> {
  _ObservedTargets(super.source);
  int reads = 0;

  @override
  String operator [](int index) {
    reads++;
    return super[index];
  }
}

void main() {
  testWidgets('a fresh search result does not rescan the previous 500 IDs', (
    tester,
  ) async {
    final controller = ScrollController();
    addTearDown(controller.dispose);
    final ids = List.generate(500, (i) => 'target-$i');
    final previous = _ObservedTargets(ids);
    Widget results(List<String> values) => MaterialApp(
      home: Scaffold(
        body: BlockingTargetList(
          ids: values,
          selected: const {},
          controller: controller,
          listKey: const ValueKey('targets'),
          itemBuilder: (id, _) => SizedBox(height: 60, child: Text(id)),
          onChanged: (_, _) {},
        ),
      ),
    );
    await tester.pumpWidget(results(previous));
    await tester.pumpAndSettle();
    previous.reads = 0;
    await tester.pumpWidget(results(ids.toList()));
    await tester.pumpAndSettle();
    expect(find.text('target-0'), findsOneWidget);
    expect(previous.reads, 0);
  });

  test('ordering checks membership once and follows in-place edits', () {
    final controller = ScrollController();
    addTearDown(controller.dispose);
    final ids = List.generate(250, (i) => 'target-$i');
    final current = {'not-installed', ids.last, ids.first};
    final selected = _ObservedSelection(current);
    final list = BlockingTargetList(
      controller: controller,
      ids: ids,
      selected: selected,
      listKey: const ValueKey('targets'),
      itemBuilder: (_, _) => const SizedBox.shrink(),
      onChanged: (_, _) {},
    );
    expect(list.orderedIds, [ids.first, ids.last, ...ids.sublist(1, 249)]);
    expect(selected.reads, ids.length);
    current.remove(ids.last);
    expect(list.orderedIds, ids);
    current.clear();
    final result = list.orderedIds..clear();
    expect(result, isEmpty);
    expect(ids, hasLength(250));
  });

  for (final count in [25, 250]) {
    testWidgets('$count targets: immediate partition and stable viewport', (
      tester,
    ) async {
      final controller = ScrollController();
      addTearDown(controller.dispose);
      final ids = List.generate(count, (i) => 'target-$i');
      var visibleIds = ids;
      var builds = 0;
      final selected = <String>{};
      final list = GlobalKey<BlockingTargetListState>();
      late StateSetter updateList;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 320,
                height: 300,
                child: StatefulBuilder(
                  builder: (context, update) {
                    updateList = update;
                    return BlockingTargetList(
                      key: list,
                      ids: visibleIds,
                      selected: selected,
                      controller: controller,
                      listKey: const ValueKey('targets'),
                      itemBuilder: (id, change) {
                        builds++;
                        return CheckboxListTile(
                          key: ValueKey(id),
                          title: Text(id),
                          value: selected.contains(id),
                          onChanged: (value) => change(value!),
                        );
                      },
                      onChanged: (id, value) => update(() {
                        value ? selected.add(id) : selected.remove(id);
                      }),
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      // Real picker rows include icon decoding and expensive Material controls.
      // Neither opening the list nor changing one selection builds the catalog.
      if (count == 250) {
        expect(find.byType(CheckboxListTile).evaluate().length, lessThan(25));
      }
      controller.jumpTo(560);
      await tester.pumpAndSettle();
      final anchor = find.byKey(const ValueKey('target-11'));
      final before = tester.getTopLeft(anchor).dy;
      await tester.tap(find.byKey(const ValueKey('target-12')));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<BlockingTargetList>(find.byType(BlockingTargetList))
            .orderedIds
            .first,
        'target-12',
      );
      expect(tester.getTopLeft(anchor).dy, closeTo(before, .5));
      expect(controller.offset, greaterThan(0));
      if (count == 250) {
        expect(find.byType(CheckboxListTile).evaluate().length, lessThan(25));
      }
      controller.jumpTo(0);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('target-12')));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<BlockingTargetList>(find.byType(BlockingTargetList))
            .orderedIds,
        ids,
      );
      expect(controller.offset, 0);

      // Leave the first label at the viewport edge, then select the row
      // immediately below it. The clipped row must stay at the same offset.
      final rowHeight = tester
          .getSize(find.byKey(const ValueKey('target-0')))
          .height;
      controller.jumpTo(rowHeight * 11 + 12);
      await tester.pumpAndSettle();
      final clippedBefore = tester.getTopLeft(anchor).dy;
      expect(
        clippedBefore,
        lessThan(tester.getTopLeft(find.byKey(const ValueKey('targets'))).dy),
      );
      await tester.tap(find.byKey(const ValueKey('target-12')));
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(anchor).dy, closeTo(clippedBefore, .5));
      controller.jumpTo(0);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('target-12')));
      await tester.pumpAndSettle();
      expect(selected, isEmpty);
      controller.jumpTo(560);
      await tester.pumpAndSettle();
      final bulkBefore = tester.getTopLeft(anchor).dy;
      final moved = ids.skip(14).toSet();
      builds = 0;
      list.currentState!.preserveViewport(
        () => updateList(() => selected.addAll(moved)),
        moved: moved,
      );
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(anchor).dy, closeTo(bulkBefore, .5));
      if (count == 250) {
        expect(builds, lessThan(300));
        expect(find.byType(CheckboxListTile).evaluate().length, lessThan(25));
      }
      list.currentState!.preserveViewport(
        () => updateList(selected.clear),
        moved: moved,
      );
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(anchor).dy, closeTo(bulkBefore, .5));
      expect(tester.takeException(), isNull);
      // A new search is a new result set, not another selection movement.
      // Temporary anchoring space must not leave short results scrollable.
      updateList(() => visibleIds = ids.take(5).toList());
      await tester.pumpAndSettle();
      expect(controller.position.maxScrollExtent, 0);
      expect(controller.offset, 0);
      updateList(() => visibleIds = ids);
      await tester.pumpAndSettle();
      controller.jumpTo(560);
      await tester.pumpAndSettle();
      final rapidBefore = tester.getTopLeft(anchor).dy;
      builds = 0;
      // Two selections before layout must preserve the last valid anchor.
      for (final id in ['target-12', 'target-13']) {
        await tester.tap(find.byKey(ValueKey(id)));
      }
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(anchor).dy, closeTo(rapidBefore, .5));
      expect(selected, {'target-12', 'target-13'});
      if (count == 250) expect(builds, lessThan(50));
      // Adding a custom website changes the result set and must still anchor.
      final addBefore = tester.getTopLeft(anchor).dy;
      list.currentState!.preserveViewport(
        () => updateList(() {
          visibleIds = [...ids, 'new.example'];
          selected.add('new.example');
        }),
        moved: {'new.example'},
      );
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(anchor).dy, closeTo(addBefore, .5));
      expect(
        tester
            .widget<BlockingTargetList>(find.byType(BlockingTargetList))
            .orderedIds
            .take(3),
        ['target-12', 'target-13', 'new.example'],
      );
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    });
  }
}
