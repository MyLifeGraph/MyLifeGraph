import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/navigation/tab_preview.dart';
import '../features/dashboard/domain/entities/dashboard_snapshot.dart';
import '../features/planner/domain/planner.dart';
import 'profile_local_date_providers.dart';
import 'package:my_life_graph/composition/dashboard_providers.dart';
import 'package:my_life_graph/composition/deadline_plan_providers.dart';
import '../features/planner/presentation/providers/planner_providers.dart';
import 'package:my_life_graph/composition/quick_check_in_providers.dart';
import '../features/snapshots/presentation/providers/snapshot_providers.dart';
import 'projection_refresh_coordinator.dart';

export 'projection_refresh_coordinator.dart';

// Explicit foreign mutations also refresh Today's retained post-write snapshot.
final todayExternalRefreshRevisionProvider = StateProvider<int>((ref) => 0);

// Only the signed-in root pager watches these. Invalidate its read-only
// previews together with the affected projections, even while a tab is away.
final todayTabPreviewProvider = Provider.autoDispose((ref) {
  final dates = ref.watch(profileLocalDateSourceProvider);
  return TabPreview<DashboardSnapshot>(dates.today);
});

final plannerTabPreviewProvider = Provider.autoDispose((ref) {
  final dates = ref.watch(profileLocalDateSourceProvider);
  return TabPreview<PlannerOverview>(dates.today);
});

final projectionRefreshCoordinatorProvider =
    Provider<ProjectionRefreshCoordinator>((ref) {
      return ProjectionRefreshCoordinator(
        refreshDailySnapshot: (targetDate) => ref
            .read(snapshotRefreshServiceProvider)
            .refreshDailyAfterUserSignal(targetDate: targetDate),
        invalidateProjection: (projection) {
          switch (projection) {
            case ProductProjection.latestDailyCapture:
              ref.invalidate(latestQuickCheckInProvider);
            case ProductProjection.today:
              ref.invalidate(todayTabPreviewProvider);
              ref.read(todayExternalRefreshRevisionProvider.notifier).state++;
              ref.invalidate(dashboardSnapshotProvider);
            case ProductProjection.todayLatestCheckIn:
              ref.invalidate(dashboardLatestCheckInProvider);
            case ProductProjection.todayFullWeek:
              ref.invalidate(dashboardFullWeekProvider);
            case ProductProjection.planner:
              ref.invalidate(plannerTabPreviewProvider);
              ref.invalidate(plannerControllerProvider);
            case ProductProjection.preparationWorkload:
              ref.invalidate(preparationWorkloadProvider);
            case ProductProjection.examWeekOutlook:
              ref.invalidate(examWeekOutlookProvider);
            case ProductProjection.examPlanHealth:
              ref.invalidate(examPlanHealthProvider);
          }
        },
      );
    });
