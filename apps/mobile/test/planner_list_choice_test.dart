import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:my_life_graph/composition/planner_view_preferences.dart';

void main() {
  test('List survives a restart and does not leak to another owner', () async {
    SharedPreferences.setMockInitialValues({});
    final first = PlannerListChoice('a', SharedPreferences.getInstance);
    first.select(true);
    first.select(false);
    first.select(true);
    await first.settled;
    first.dispose();
    for (final scope in ['a', 'b', 'guest', null]) {
      final restored = PlannerListChoice(scope, SharedPreferences.getInstance);
      await restored.settled;
      expect(restored.state, scope == 'a');
      restored.dispose();
    }
  });
  test('slow restore cannot override a newer choice', () async {
    SharedPreferences.setMockInitialValues({'planner_list_v1:a': true});
    final gate = Completer<SharedPreferences>();
    final c = PlannerListChoice('a', () => gate.future);
    c.select(false);
    gate.complete(await SharedPreferences.getInstance());
    await c.settled;
    expect(c.state, isFalse);
    expect((await gate.future).getBool('planner_list_v1:a'), isFalse);
    c.dispose();
  });
}
