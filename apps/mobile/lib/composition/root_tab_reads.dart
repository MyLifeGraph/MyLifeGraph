import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/capabilities/app_surface_capabilities.dart';
import '../core/navigation/app_routes.dart';
import '../features/coach/presentation/providers/coach_providers.dart';
import '../features/insights/presentation/providers/insights_providers.dart';
import '../features/planner/presentation/providers/planner_providers.dart';
import 'dashboard_providers.dart';

/// Start the selected page's own reads in the route frame, before PageView
/// lays out the incoming tab. Watch handles only, so arriving data rebuilds
/// the page, not the pager. Switching away drops the route's subscriptions.
void watchRootTabReads(WidgetRef ref, String path) {
  switch (path) {
    case AppRoutes.dashboard:
      ref.watch(dashboardSnapshotProvider.future);
    case AppRoutes.planner:
      if (ref.watch(appSurfaceCapabilitiesProvider).canUseSyncedExecution) {
        ref.watch(plannerControllerProvider.notifier);
      }
    case AppRoutes.insights:
      ref.watch(insightsProvider.future);
      ref.watch(personalPatternsProvider.future);
      ref.watch(sleepRecommendationProvider.future);
      ref.watch(correlationReportProvider.future);
    case AppRoutes.coach:
      if (ref.watch(appSurfaceCapabilitiesProvider).canShowCoachSurface) {
        ref.watch(coachControllerProvider.notifier);
      }
  }
}
