import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../theme/app_motion_tokens.dart';

/// Read acknowledgement belongs only to the settled root destination, not to
/// a lazily mounted neighbouring preview. Non-pager routes are visible by default.
class RootTabVisibility extends InheritedWidget {
  const RootTabVisibility({
    required this.visible,
    required super.child,
    super.key,
  });

  final bool visible;

  static bool of(BuildContext context) =>
      context
          .dependOnInheritedWidgetOfExactType<RootTabVisibility>()
          ?.visible ??
      true;

  @override
  bool updateShouldNotify(RootTabVisibility oldWidget) =>
      visible != oldWidget.visible;
}

/// One route surface for the root tabs. Previews are real, lazily built pages;
/// navigation is committed only when the pager settles, not on pointer down.
class RootTabPager extends StatefulWidget {
  const RootTabPager({
    required this.index,
    required this.count,
    required this.pageBuilder,
    required this.onSettled,
    this.enabled = true,
    this.onMovementChanged,
    super.key,
  });

  final int index;
  final int count;
  final IndexedWidgetBuilder pageBuilder;
  final ValueChanged<int> onSettled;
  final bool enabled;
  final ValueChanged<bool>? onMovementChanged;

  @override
  State<RootTabPager> createState() => _RootTabPagerState();
}

class _RootTabPagerState extends State<RootTabPager> {
  late final _controller = PageController(
    initialPage: widget.index,
    keepPage: false,
  );
  // A drag only changes visibility. Rebuilding the PageView delegate here
  // also rebuilds every mounted tab, even for a cancelled drag.
  final _moving = ValueNotifier(false);
  bool _focusedEditor = false;
  // Like TabBarView, put the outgoing page next to a distant destination
  // for one slide. Never load the skipped pages or report the staging jump.
  ({int source, int adjacent})? _swap;
  bool _staging = false;

  int _slot(int index) {
    final swap = _swap;
    if (swap == null) return index;
    if (index == swap.source) return swap.adjacent;
    if (index == swap.adjacent) return swap.source;
    return index;
  }

  int _origin = 0;
  Offset? _touchStart;
  Offset _touchDelta = Offset.zero;
  bool _cancelled = false;

  @override
  void initState() {
    super.initState();
    _origin = widget.index;
    FocusManager.instance.addListener(_focusChanged);
  }

  void _focusChanged() {
    if (!mounted) return;
    final editing = _hasFocusedEditor();
    if (editing != _focusedEditor) setState(() => _focusedEditor = editing);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (ModalRoute.of(context)?.isCurrent == false) {
      _cancelled = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted ||
            !_controller.hasClients ||
            ModalRoute.of(context)?.isCurrent != false) {
          return;
        }
        _jumpToDestination(widget.index);
      });
    }
  }

  void _jumpToDestination(int index) {
    _jumpSilently(index);
    _finishMovement();
  }

  void _jumpSilently(int index) {
    // jumpToPage first ends the previous scroll at its *old* offset.
    // Neither that synthetic end nor the jump should navigate a second time.
    _staging = true;
    try {
      _controller.jumpToPage(index);
    } finally {
      _staging = false;
    }
  }

  void _finishMovement() {
    if (!_moving.value && _swap == null) return;
    if (_swap != null) setState(() => _swap = null);
    _moving.value = false;
    widget.onMovementChanged?.call(false);
  }

  @override
  void didUpdateWidget(covariant RootTabPager oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.index == widget.index && oldWidget.count == widget.count) {
      return;
    }
    if (oldWidget.count != widget.count) _swap = null;
    final requested = widget.index;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_controller.hasClients || requested != widget.index) {
        return;
      }
      _origin = requested;
      // The router also confirms a completed finger swipe. Its destination
      // is already at rest and needs no second scroll or visibility change.
      if (!_moving.value && _swap == null && _controller.page == requested) {
        return;
      }
      if (MediaQuery.disableAnimationsOf(context) ||
          ModalRoute.of(context)?.isCurrent == false ||
          _swap != null) {
        _jumpToDestination(requested);
        return;
      }
      _stageDistantPage(requested);
      _controller.animateToPage(
        requested,
        duration: context.motionTokens.stateFor(context),
        curve: context.motionTokens.curve,
      );
    });
  }

  void _stageDistantPage(int requested) {
    final page = _controller.page;
    if (_moving.value ||
        page == null ||
        page != page.round() ||
        (requested - page).abs() <= 1 ||
        page >= widget.count) {
      return;
    }
    final source = page.round();
    final adjacent = requested - (requested - source).sign;
    // jumpToPage may continue straight into ballistic movement. Mark
    // the slide explicitly since its ScrollStart can occur in staging.
    setState(() {
      _swap = (source: source, adjacent: adjacent);
      _moving.value = true;
    });
    widget.onMovementChanged?.call(true);
    _jumpSilently(adjacent);
  }

  @override
  void dispose() {
    FocusManager.instance.removeListener(_focusChanged);
    _controller.dispose();
    _moving.dispose();
    super.dispose();
  }

  bool _hasFocusedEditor() {
    final candidate = FocusManager.instance.primaryFocus?.context;
    final focusContext = candidate?.mounted == true ? candidate : null;
    var focusedEditor = focusContext?.widget is EditableText;
    try {
      focusedEditor =
          focusedEditor ||
          focusContext?.findAncestorWidgetOfExactType<EditableText>() != null;
    } on FlutterError catch (error) {
      // Focus repair happens after layout. A popped editor can still be mounted
      // but deactivated for this frame: hold navigation until focus is repaired.
      if (!error.message.contains('deactivated widget')) {
        rethrow;
      }
      focusedEditor = true;
    }
    return focusedEditor;
  }

  bool _handleScroll(ScrollNotification notification) {
    if (_staging ||
        notification.depth != 0 ||
        notification.metrics.axis != Axis.horizontal) {
      return false;
    }
    if (notification is ScrollStartNotification) {
      _origin = widget.index;
      if (!_moving.value) {
        _moving.value = true;
        widget.onMovementChanged?.call(true);
      }
    } else if (notification is ScrollEndNotification) {
      final wasDirect = _swap != null;
      _finishMovement();
      // A pushed page owns navigation while this route is covered. A late
      // swipe must not change its history or leave a different page on Back.
      if (wasDirect || ModalRoute.of(context)?.isCurrent == false) {
        return false;
      }
      final settled = _controller.page!.round().clamp(0, widget.count - 1);
      if (settled != widget.index) widget.onSettled(settled);
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    _focusedEditor = _hasFocusedEditor();
    final editing =
        MediaQuery.viewInsetsOf(context).bottom > 0 || _focusedEditor;
    final reducedMotion = MediaQuery.disableAnimationsOf(context);
    return NotificationListener<ScrollNotification>(
      onNotification: _handleScroll,
      child: Listener(
        onPointerDown: (event) {
          _touchStart = event.position;
          _touchDelta = Offset.zero;
          _cancelled = false;
        },
        onPointerMove: (event) {
          if (_touchStart != null) _touchDelta = event.position - _touchStart!;
        },
        onPointerCancel: (_) => _cancelled = true,
        child: ScrollConfiguration(
          behavior: ScrollConfiguration.of(context).copyWith(
            dragDevices: const {
              PointerDeviceKind.touch,
              PointerDeviceKind.stylus,
            },
            scrollbars: false,
            overscroll: false,
          ),
          child: IgnorePointer(
            ignoring: _swap != null,
            child: PageView.builder(
              key: const ValueKey('root-tab-pager'),
              controller: _controller,
              pageSnapping: false,
              physics: !widget.enabled || editing || reducedMotion
                  ? const NeverScrollableScrollPhysics()
                  : _RootSnapPhysics(
                      origin: () => _origin,
                      canAdvance: () =>
                          !_cancelled &&
                          _touchDelta.dx.abs() > _touchDelta.dy.abs() * 2.5,
                      parent: const ClampingScrollPhysics(),
                    ),
              itemCount: widget.count,
              findChildIndexCallback: (key) {
                if (key is! ValueKey<int> || key.value >= widget.count) {
                  return null;
                }
                return _slot(key.value);
              },
              itemBuilder: (context, slot) {
                final index = _slot(slot);
                return ColoredBox(
                  key: ValueKey<int>(index),
                  // PageView separates/clips the page content. Keep the shared
                  // theme backdrop visible throughout dragging and settlement.
                  color: Colors.transparent,
                  child: ValueListenableBuilder<bool>(
                    valueListenable: _moving,
                    builder: (_, moving, child) => RootTabVisibility(
                      visible: !moving && index == widget.index,
                      child: child!,
                    ),
                    child: widget.pageBuilder(context, index),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _RootSnapPhysics extends ScrollPhysics {
  const _RootSnapPhysics({
    required this.origin,
    required this.canAdvance,
    super.parent,
  });
  final int Function() origin;
  final bool Function() canAdvance;

  @override
  _RootSnapPhysics applyTo(ScrollPhysics? ancestor) => _RootSnapPhysics(
    origin: origin,
    canAdvance: canAdvance,
    parent: buildParent(ancestor),
  );

  @override
  Simulation? createBallisticSimulation(
    ScrollMetrics position,
    double velocity,
  ) {
    final width = position.viewportDimension;
    if (width <= 0) return null;
    final start = origin();
    final distance = position.pixels - start * width;
    final threshold = (width * .22).clamp(48.0, 120.0);
    final flick =
        distance.abs() >= 32 &&
        velocity.abs() >= 650 &&
        velocity.sign == distance.sign;
    final advance = canAdvance() && (distance.abs() >= threshold || flick);
    final target = ((start + (advance ? distance.sign : 0)) * width).clamp(
      position.minScrollExtent,
      position.maxScrollExtent,
    );
    final tolerance = toleranceFor(position);
    if ((target - position.pixels).abs() <= tolerance.distance) return null;
    return ScrollSpringSimulation(
      spring,
      position.pixels,
      target,
      velocity,
      tolerance: tolerance,
    );
  }
}
