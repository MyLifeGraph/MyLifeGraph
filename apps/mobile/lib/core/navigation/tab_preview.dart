import 'dart:async';

import 'package:flutter/material.dart';

import '../theme/app_motion_tokens.dart';
import '../time/profile_timezone.dart';

/// One short-lived, read-only projection per visited tab. Owned by the
/// authenticated pager, never by a route controller or persistent storage.
class TabPreview<T extends Object> {
  TabPreview(this._today);

  final DateTime Function() _today;
  T? _value;
  DateTime? _date;
  final _age = Stopwatch();

  void remember(T value, DateTime? date) {
    if (identical(value, _value)) return;
    _value = value;
    _date = date;
    _age
      ..reset()
      ..start();
  }

  void clear() {
    _value = null;
    _date = null;
    _age.stop();
  }

  T? get current {
    if (_value == null) return null;
    try {
      if (_date != null &&
          _age.elapsed < const Duration(seconds: 45) &&
          DateUtils.isSameDay(_date, _today())) {
        return _value;
      }
    } on ProfileTimezoneException {
      // An unknown profile day cannot authorize a preview.
    }
    clear();
    return null;
  }
}

/// Do not flash a progress animation during a short read or page transition.
class TabProgress extends StatefulWidget {
  const TabProgress({super.key}) : dimension = null;

  const TabProgress.circular({required double dimension, super.key})
    : dimension = dimension;

  final double? dimension;

  @override
  State<TabProgress> createState() => _TabProgressState();
}

class _TabProgressState extends State<TabProgress> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(const AppMotionTokens().emphasis, () {
      setState(() => _timer = null);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.dimension case final size?) {
      return SizedBox.square(
        dimension: size,
        child: _timer == null
            ? const CircularProgressIndicator(strokeWidth: 2)
            : null,
      );
    }
    return _timer == null
        ? const LinearProgressIndicator()
        : const SizedBox(height: 4);
  }
}

class TabReadGuard extends StatelessWidget {
  const TabReadGuard({
    required this.previewing,
    required this.child,
    super.key,
  });

  final bool previewing;
  final Widget child;

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      ExcludeFocus(
        excluding: previewing,
        child: AbsorbPointer(absorbing: previewing, child: child),
      ),
      if (previewing)
        const Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: SafeArea(child: TabProgress()),
        ),
    ],
  );
}
