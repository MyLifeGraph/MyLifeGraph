import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:my_life_graph/composition/quick_check_in_providers.dart';
import 'package:my_life_graph/composition/widgets/app_header_actions.dart';
import 'package:my_life_graph/core/theme/app_icons.dart';

import '../../../../core/capabilities/app_surface_capabilities.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/navigation/app_routes.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_page.dart';
import '../../../../core/widgets/app_menu_icon.dart';
import '../../../../core/theme/app_visual_tokens.dart';
import '../../../../core/constants/app_radii.dart';

class QuickActionPage extends ConsumerWidget {
  const QuickActionPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final latestCheckIn = ref.watch(latestQuickCheckInProvider);
    final loadedCheckIn = switch (latestCheckIn) {
      AsyncData(:final value) => value,
      _ => null,
    };
    final capabilities = ref.watch(appSurfaceCapabilitiesProvider);

    return AppPage(
      title: 'Quick actions',
      compactHeader: true,
      maxWidth: 680,
      actions: const [AppHeaderActions()],
      children: [
        _ActionGroup(
          children: [
            _ActionTile(
              icon: AppIcons.wbSunnyOutlined,
              title: 'Morning check-in',
              subtitle: 'Sleep and energy',
              completedToday: loadedCheckIn?.morning != null,
              onTap: () => context.push(AppRoutes.morningCalibration),
            ),
            _ActionTile(
              icon: AppIcons.nightsStayOutlined,
              title: 'Evening check-in',
              subtitle: 'Mood, energy and stress',
              completedToday: loadedCheckIn?.evening != null,
              onTap: () => context.push(AppRoutes.quickMoodCheckIn),
            ),
            if (capabilities.canUseSyncedExecution)
              _ActionTile(
                icon: AppIcons.microphone,
                title: 'Ultra Quick Check-in',
                subtitle: 'Speak, review, save',
                onTap: () => context.push(AppRoutes.ultraQuickCheckIn),
              ),
          ],
        ),
        ...latestCheckIn.when(
          data: (_) => const <Widget>[],
          loading: () => const [LinearProgressIndicator(minHeight: 2)],
          error: (_, __) => [
            _SavedCheckInError(
              onRetry: () => ref.invalidate(latestQuickCheckInProvider),
            ),
          ],
        ),
        if (capabilities.canUseSyncedHabits)
          _ActionGroup(
            children: [
              _ActionTile(
                icon: AppIcons.timerOutlined,
                title: 'Focus',
                subtitle: 'Timer or stopwatch',
                onTap: () => context.push(AppRoutes.deepWork),
              ),
              _ActionTile(
                icon: AppIcons.taskAltOutlined,
                title: 'Habit completion',
                subtitle: 'Record today’s habits',
                onTap: () => context.push(AppRoutes.habitCompletion),
              ),
            ],
          ),
      ],
    );
  }
}

class _ActionGroup extends StatelessWidget {
  const _ActionGroup({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => AppCard(
    padding: EdgeInsets.zero,
    child: Material(
      type: MaterialType.transparency,
      borderRadius: BorderRadius.circular(AppRadii.lg),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (final (index, item) in children.indexed) ...[
            if (index > 0)
              const Divider(height: 1, indent: 54, endIndent: AppSpacing.md),
            item,
          ],
        ],
      ),
    ),
  );
}

class _SavedCheckInError extends StatelessWidget {
  const _SavedCheckInError({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            'Today\'s saved check-in could not be loaded.',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ),
        IconButton(
          tooltip: 'Retry loading check-in',
          onPressed: onRetry,
          icon: const Icon(AppIcons.refresh),
        ),
      ],
    );
  }
}

class _ActionTile extends StatelessWidget {
  const _ActionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.completedToday = false,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final bool completedToday;

  @override
  Widget build(BuildContext context) {
    final semanticLabel = completedToday
        ? '$title. $subtitle. Completed today. '
              'Opens today\'s saved answers for editing.'
        : '$title. $subtitle.';
    return Semantics(
      label: semanticLabel,
      button: true,
      onTap: onTap,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            children: [
              AppMenuIcon(
                icon,
                color: switch (icon) {
                  AppIcons.wbSunnyOutlined => context.visualTokens.attention,
                  AppIcons.nightsStayOutlined =>
                    context.visualTokens.dataViolet,
                  AppIcons.taskAltOutlined => context.visualTokens.success,
                  _ => Theme.of(context).colorScheme.primary,
                },
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: Theme.of(context).textTheme.titleMedium),
                    if (completedToday) ...[
                      const SizedBox(height: AppSpacing.xs),
                      Row(
                        children: [
                          Icon(
                            AppIcons.check,
                            size: 16,
                            color: context.visualTokens.success,
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          Flexible(
                            child: Text(
                              'Completed today',
                              style: Theme.of(context).textTheme.labelMedium
                                  ?.copyWith(
                                    color: context.visualTokens.success,
                                  ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              const AppMenuIcon.end(),
            ],
          ),
        ),
      ),
    );
  }
}
