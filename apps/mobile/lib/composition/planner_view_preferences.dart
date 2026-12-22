import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

final plannerOwnerProvider = Provider<String?>((_) => null);
final plannerListProvider = StateNotifierProvider<PlannerListChoice, bool>((
  ref,
) {
  return PlannerListChoice(
    ref.watch(plannerOwnerProvider),
    SharedPreferences.getInstance,
  );
});

class PlannerListChoice extends StateNotifier<bool> {
  PlannerListChoice(this.scope, this.load) : super(false) {
    settled = _restore();
  }
  final String? scope;
  final Future<SharedPreferences> Function() load;
  bool _selected = false;
  late Future<void> settled;
  String get _key => 'planner_list_v1:$scope';

  Future<void> _restore() async {
    if (scope == null) return;
    try {
      final saved = (await load()).getBool(_key);
      if (mounted && !_selected && saved != null) state = saved;
    } catch (_) {
      // Storage is optional. Leave the session choice available.
    }
  }

  void select(bool list) {
    _selected = true;
    state = list;
    if (scope == null) return;
    settled = settled.then((_) async {
      try {
        await (await load()).setBool(_key, list);
      } catch (_) {
        // Keep the new view even when disk storage is unavailable.
      }
    });
  }
}
