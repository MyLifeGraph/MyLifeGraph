import 'package:flutter/material.dart';
import '../constants/app_radii.dart';
import '../theme/app_visual_tokens.dart';

/// Place a search match in view once, including after an asynchronous load.
/// Never activate the setting or steal focus on later edits.
class SettingsTarget extends StatefulWidget {
  const SettingsTarget({required this.active, required this.child, super.key});
  final bool active;
  final Widget child;

  @override
  State<SettingsTarget> createState() => _SettingsTargetState();
}

class _SettingsTargetState extends State<SettingsTarget> {
  @override
  void initState() {
    super.initState();
    _reveal();
  }

  @override
  void didUpdateWidget(SettingsTarget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!oldWidget.active) _reveal();
  }

  void _reveal() {
    if (!widget.active) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && widget.active) {
        Scrollable.ensureVisible(context, alignment: 0.35);
      }
    });
  }

  @override
  Widget build(BuildContext context) => Material(
    borderRadius: BorderRadius.circular(AppRadii.md),
    color: widget.active
        ? context.visualTokens.brand.withValues(alpha: .17)
        : Colors.transparent,
    child: widget.child,
  );
}
