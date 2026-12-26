import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart'
    show RenderAbstractViewport, ScrollCacheExtent;

/// Stable partition of the original order, with viewport anchoring on selection.
/// A selection moves the row, never scrolls the reader to the selected group.
class BlockingTargetList extends StatefulWidget {
  const BlockingTargetList({
    required this.ids,
    required this.selected,
    required this.controller,
    required this.listKey,
    required this.itemBuilder,
    required this.onChanged,
    super.key,
  });
  final List<String> ids;
  final Set<String> selected;
  final ScrollController controller;
  final Key listKey;
  final Widget Function(String id, ValueChanged<bool> change) itemBuilder;
  final void Function(String id, bool selected) onChanged;

  List<String> get orderedIds => _partition().ids;

  // The editor mutates selection in place. Derive a fresh order and its
  // divider together, even when some selected IDs are missing from the list.
  ({List<String> ids, int split}) _partition() {
    if (selected.isEmpty) return (ids: ids.toList(), split: 0);
    final chosen = <String>[];
    final others = <String>[];
    for (final id in ids) {
      (selected.contains(id) ? chosen : others).add(id);
    }
    final split = chosen.length;
    chosen.addAll(others);
    return (ids: chosen, split: split);
  }

  @override
  State<BlockingTargetList> createState() => BlockingTargetListState();
}

class _TargetKey extends ValueKey<String> {
  const _TargetKey(super.value);
}

class BlockingTargetListState extends State<BlockingTargetList> {
  final _viewport = GlobalKey();
  final _rows = <String, GlobalKey>{};
  final _pendingMoved = <String>{};
  int _change = 0;
  double _bottomSlack = 0;
  ScrollCacheExtent? _reorderCache;
  SliverChildBuilderDelegate? _children;

  ScrollCacheExtent? _cacheForMove() {
    // Moving visible rows can shift the anchor by at most their combined
    // heights plus the selection divider. Don't build every installed app
    // for a pair of taps. Presets can also include unmeasured, distant rows.
    var distance = 1.0;
    for (final id in _pendingMoved) {
      final row = _rows[id]?.currentContext?.findRenderObject();
      if (row is! RenderBox || !row.attached || !row.hasSize) {
        return _pendingMoved.length > 1
            ? const ScrollCacheExtent.pixels(1e9)
            : null;
      }
      distance += row.size.height;
    }
    // SliverList estimates offsets outside its cache. With mixed row heights,
    // repeated group moves can accumulate a gap at the start of the list.
    if (_pendingMoved.length > 1) {
      double? height;
      for (final key in _rows.values) {
        final row = key.currentContext?.findRenderObject();
        if (row is! RenderBox || !row.attached || !row.hasSize) continue;
        height ??= row.size.height;
        if (row.size.height != height) {
          return const ScrollCacheExtent.pixels(1e9);
        }
      }
    }
    return distance > RenderAbstractViewport.defaultCacheExtent
        ? ScrollCacheExtent.pixels(distance)
        : null;
  }

  @override
  void didUpdateWidget(covariant BlockingTargetList oldWidget) {
    super.didUpdateWidget(oldWidget);
    _children = null;
    if (_bottomSlack > 0 && !listEquals(oldWidget.ids, widget.ids)) {
      // Anchoring space belongs to this result set. Search/category changes
      // must not retain empty scrollable space from an earlier partition.
      _bottomSlack = 0;
    }
  }

  /// Also used by additive presets/Clear: the same anchor policy as row taps.
  void preserveViewport(VoidCallback change, {Set<String> moved = const {}}) {
    _pendingMoved.addAll(moved);
    String? anchor;
    double? before;
    final viewport = _viewport.currentContext?.findRenderObject();
    if (widget.controller.hasClients &&
        widget.controller.offset > 0 &&
        viewport is RenderBox) {
      final top = viewport.localToGlobal(Offset.zero).dy;
      final bottom = top + viewport.size.height;
      for (final id in widget.orderedIds) {
        if (_pendingMoved.contains(id)) continue;
        final row = _rows[id]?.currentContext?.findRenderObject();
        if (row is! RenderBox || !row.attached || !row.hasSize) continue;
        final y = row.localToGlobal(Offset.zero).dy;
        // A partially visible row can still be the one being read. If we
        // skipped it and the next row moved into the selected group, we
        // would instead anchor below the tap and scroll by a whole row.
        if (y + row.size.height > top + .5 && y < bottom - .5) {
          anchor = id;
          before = y;
          break;
        }
      }
    }
    final generation = ++_change;
    _reorderCache = anchor == null ? null : _cacheForMove();
    change();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || generation != _change) return;
      _pendingMoved.clear();
      if (_reorderCache != null) {
        // Keep the measured extent until any trailing-space correction lands.
        // Dropping rows sooner lets the sliver estimate clamp the jump short.
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && generation == _change) {
            setState(() => _reorderCache = null);
          }
        });
        WidgetsBinding.instance.scheduleFrame();
      }
      if (!widget.controller.hasClients) return;
      if (anchor == null || before == null) return;
      final row = _rows[anchor]?.currentContext?.findRenderObject();
      if (row is! RenderBox || !row.attached) return;
      final delta = row.localToGlobal(Offset.zero).dy - before;
      final position = widget.controller.position;
      final desired = position.pixels + delta;
      if (desired > position.maxScrollExtent + .1) {
        // A preset may move the anchor close to the new end of the list.
        // Reserve the missing viewport space rather than pulling it upwards.
        setState(() => _bottomSlack += desired - position.maxScrollExtent);
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted &&
              generation == _change &&
              widget.controller.hasClients) {
            widget.controller.jumpTo(
              desired.clamp(0, widget.controller.position.maxScrollExtent),
            );
          }
        });
        return;
      }
      final offset = desired.clamp(
        position.minScrollExtent,
        position.maxScrollExtent,
      );
      if ((offset - position.pixels).abs() > .1) {
        widget.controller.jumpTo(offset);
      }
    });
  }

  SliverChildBuilderDelegate _buildRows() {
    final (:ids, :split) = widget._partition();
    final indices = {for (var i = 0; i < ids.length; i++) ids[i]: i};
    return SliverChildBuilderDelegate(
      (context, index) {
        final id = ids[index];
        final row = KeyedSubtree(
          key: _rows.putIfAbsent(id, GlobalKey.new),
          child: widget.itemBuilder(
            id,
            (value) => preserveViewport(
              () => widget.onChanged(id, value),
              moved: {id},
            ),
          ),
        );
        return KeyedSubtree(
          key: _TargetKey(id),
          child: index == split && split > 0
              ? Column(children: [const Divider(height: 1), row])
              : row,
        );
      },
      childCount: ids.length,
      findChildIndexCallback: (key) => indices[(key as _TargetKey).value],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scrollbar(
      key: _viewport,
      controller: widget.controller,
      thumbVisibility: true,
      child: ListView.custom(
        key: widget.listKey,
        controller: widget.controller,
        primary: false,
        shrinkWrap: true,
        padding: EdgeInsets.only(bottom: _bottomSlack),
        scrollCacheExtent: _reorderCache,
        // Changing only the cache or padding must not rebuild every tile a
        // second time. A new parent configuration always gets fresh rows.
        childrenDelegate: _children ??= _buildRows(),
      ),
    );
  }
}
