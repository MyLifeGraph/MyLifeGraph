import 'package:flutter/material.dart';

import '../theme/app_visual_tokens.dart';
import 'app_card.dart';

/// Settings rows use a single inset for the heading, icons and dividers.
class AppSettingsGroup extends StatelessWidget {
  const AppSettingsGroup(this.label, this.children, {this.color, super.key});
  final String label;
  final List<Widget> children;
  final Color? color;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (label.isNotEmpty)
          Padding(
            padding: const EdgeInsetsDirectional.only(start: 12, bottom: 6),
            child: Semantics(
              header: true,
              child: Text(
                label,
                style: theme.textTheme.labelLarge?.copyWith(
                  color: context.visualTokens.textSecondary,
                ),
              ),
            ),
          ),
        AppCard(
          padding: EdgeInsets.zero,
          child: ListTileTheme(
            data: theme.listTileTheme.copyWith(
              iconColor: color ?? context.visualTokens.brand,
              contentPadding: const EdgeInsets.symmetric(horizontal: 14),
              minLeadingWidth: 22,
              horizontalTitleGap: 12,
              minTileHeight: 51,
              titleTextStyle: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w600,
                color: context.visualTokens.textPrimary,
              ),
              minVerticalPadding: 8,
            ),
            child: Column(
              children: [
                for (final (index, child) in children.indexed) ...[
                  if (index > 0)
                    Divider(
                      height: 1,
                      indent: MediaQuery.textScalerOf(context).scale(16) > 20
                          ? 14
                          : 48,
                      endIndent: 14,
                    ),
                  child,
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}
