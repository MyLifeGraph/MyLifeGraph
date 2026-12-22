import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/navigation/app_router.dart';
import 'core/feedback/app_haptics.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/app_theme_selection_provider.dart';
import 'core/widgets/app_backdrop.dart';
import 'core/widgets/offline_status_banner.dart';
import 'core/widgets/hosted_environment_banner.dart';
import 'core/config/app_config.dart';
import 'composition/widgets/health_connect_sync_host.dart';
import 'composition/widgets/push_sync_host.dart';
import 'composition/widgets/focus_timer_host.dart';

class PersonalOptimizationApp extends ConsumerWidget {
  const PersonalOptimizationApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);
    final themeSelection = ref.watch(appThemeSelectionProvider);
    // Warm up feedback without rebuilding MaterialApp on preference changes.
    ref.read(appHapticsProvider);
    final config = ref.watch(appConfigProvider);

    return MaterialApp.router(
      title: 'MyLifeGraph',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.resolve(themeSelection),
      routerConfig: router,
      builder: (context, child) {
        final content = AppHaptics(
          onSelection: () => ref.read(appHapticsProvider.notifier).selection(),
          child: AppBackdrop(
            child: HostedEnvironmentBanner(
              environment: config.environment,
              child: HealthConnectSyncHost(
                child: OfflineStatusBanner(
                  child: FocusTimerHost(
                    child: PushSyncHost(
                      child: child ?? const SizedBox.shrink(),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        final highContrast = MediaQuery.highContrastOf(context);
        final disableAnimations = MediaQuery.disableAnimationsOf(context);
        final resolvedTheme = highContrast
            ? AppTheme.resolve(themeSelection, highContrast: true)
            : Theme.of(context);
        // Keep ordinary feedback compact on wide screens. Explicit notification
        // widths and actions stay under the control of their own SnackBar.
        final width = MediaQuery.sizeOf(context).width;
        final feedback = SnackBarTheme(
          data: width > 512
              ? resolvedTheme.snackBarTheme.copyWith(width: 480)
              : resolvedTheme.snackBarTheme,
          child: content,
        );
        if (!highContrast && !disableAnimations) return feedback;
        return Theme(
          data: disableAnimations
              ? AppTheme.withoutAnimations(resolvedTheme)
              : resolvedTheme,
          child: feedback,
        );
      },
    );
  }
}
