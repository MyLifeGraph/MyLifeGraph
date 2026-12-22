import 'package:flutter/material.dart';

import '../theme/app_icons.dart';
import '../theme/app_visual_tokens.dart';

/// Fixed slots keep values and titles aligned across different row types.
class AppMenuIcon extends StatelessWidget {
  const AppMenuIcon(this.icon, {this.color, super.key}) : trailing = false;
  const AppMenuIcon.end({this.icon = AppIcons.chevronRight, super.key})
    : trailing = true,
      color = null;

  final IconData icon;
  final bool trailing;
  final Color? color;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: 22,
    child: Center(
      child: Icon(
        icon,
        size: trailing && icon != AppIcons.lockOutline ? 18 : 20,
        color:
            color ??
            (trailing && icon != AppIcons.lockOutline
                ? context.visualTokens.textSecondary
                : null),
      ),
    ),
  );
}
