import 'package:flutter/cupertino.dart' show CupertinoPage;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../capabilities/app_surface_capabilities.dart';
import '../config/app_config.dart';
import '../../features/auth/presentation/pages/auth_page.dart';
import '../../features/auth/presentation/pages/onboarding_page.dart';
import '../../features/auth/presentation/pages/password_recovery_page.dart';
import '../../features/auth/presentation/pages/pilot_participation_page.dart';
import '../../features/auth/presentation/pages/pilot_privacy_notice_page.dart';
import 'package:my_life_graph/composition/auth_providers.dart';
import '../../composition/projection_refresh_providers.dart';
import '../../composition/root_tab_reads.dart';
import '../../features/calendar_integration/presentation/pages/calendar_integration_page.dart';
import '../../features/coach/presentation/pages/coach_page.dart';
import '../../features/deadline_plans/domain/deadline_plan.dart';
import '../../features/deadline_plans/presentation/pages/deadline_plans_page.dart';
import '../../features/dashboard/presentation/pages/dashboard_page.dart';
import '../../features/focus/domain/focus_session.dart';
import '../../features/focus/presentation/pages/focus_session_page.dart';
import '../../features/focus_protection/application/focus_protection_gateway.dart';
import '../../features/focus_protection/presentation/pages/blocking_page.dart';
import '../../features/focus_protection/application/windows_blocking.dart';
import '../../features/focus_protection/presentation/pages/windows_blocking_page.dart';
import '../../features/focus_protection/presentation/pages/phone_lock_page.dart';
import '../../features/focus_protection/domain/phone_lock.dart';
import '../../features/insights/presentation/pages/insights_page.dart';
import '../../features/learning/presentation/pages/personal_learning_page.dart';
import '../../features/notifications/presentation/pages/notifications_page.dart';
import '../../features/notifications/presentation/pages/notification_settings_page.dart';
import '../../features/planner/presentation/pages/planner_page.dart';
import '../../features/quick_action/presentation/pages/habit_completion_page.dart';
import '../../features/quick_action/presentation/pages/habit_management_page.dart';
import '../../features/quick_action/presentation/pages/morning_calibration_page.dart';
import '../../features/quick_action/domain/capture_draft_proposal.dart';
import '../../features/quick_action/presentation/pages/ultra_quick_check_in_page.dart';
import '../../features/quick_action/presentation/pages/quick_mood_check_in_page.dart';
import '../../features/quick_action/presentation/pages/quick_action_page.dart';
import '../../features/settings/presentation/pages/settings_page.dart';
import '../../features/settings/presentation/pages/account_deletion_recovery_page.dart';
import '../../features/shell/presentation/main_shell.dart';
import '../../features/weekly_review/presentation/pages/weekly_review_page.dart';
import 'app_routes.dart';
import 'root_tab_pager.dart';

const _postAuthContinuationParameter = 'continue';
const _postAuthContinuationPaths = <String>{
  '/',
  AppRoutes.dashboard,
  AppRoutes.onboarding,
  AppRoutes.settings,
  AppRoutes.notificationSettings,
  AppRoutes.focusProtection,
  AppRoutes.phoneLock,
  AppRoutes.personalLearning,
  AppRoutes.calendarIntegration,
  AppRoutes.preparationPlans,
  AppRoutes.planner,
  AppRoutes.plannerReplan,
  AppRoutes.insights,
  AppRoutes.quickAction,
  AppRoutes.ultraQuickCheckIn,
  AppRoutes.quickMoodCheckIn,
  AppRoutes.morningCalibration,
  AppRoutes.habitCompletion,
  AppRoutes.habitManagement,
  AppRoutes.weeklyReview,
  AppRoutes.alerts,
  AppRoutes.notifications,
  AppRoutes.dailyCheckIn,
  AppRoutes.deepWork,
  AppRoutes.coach,
  AppRoutes.more,
};

final appRouterProvider = Provider<GoRouter>((ref) {
  GoRouter.optionURLReflectsImperativeAPIs = true;
  Uri? pendingPostAuthLocation;
  final router = GoRouter(
    initialLocation: AppRoutes.dashboard,
    redirect: (context, state) {
      final authState = ref.read(authControllerProvider);
      final passwordRecoveryActive = ref.read(passwordRecoveryActiveProvider);
      final path = state.uri.path;
      final isAuthRoute = path == AppRoutes.auth;
      final isPasswordRecoveryRoute = path == AppRoutes.passwordRecovery;
      final isPilotPrivacyRoute = path == AppRoutes.pilotPrivacyNotice;
      final isPilotParticipationRoute = path == AppRoutes.pilotParticipation;
      final isAccountDeletionRecoveryRoute =
          path == AppRoutes.accountDeletionRecovery;

      if (passwordRecoveryActive) {
        return isPasswordRecoveryRoute ? null : AppRoutes.passwordRecovery;
      }

      if (isPasswordRecoveryRoute) {
        return AppRoutes.auth;
      }

      if (authState.isLoading) {
        if (isAuthRoute || isPilotPrivacyRoute) return null;
        pendingPostAuthLocation = _validPostAuthLocation(state.uri);
        return _authLocationFor(state.uri);
      }

      final session = authState.valueOrNull;
      final isOnboardingRoute = path == AppRoutes.onboarding;
      final isEditingOnboarding =
          isOnboardingRoute && state.uri.queryParameters['edit'] == '1';

      if (session == null) {
        if (isAuthRoute || isPilotPrivacyRoute) return null;
        pendingPostAuthLocation = _validPostAuthLocation(state.uri);
        return _authLocationFor(state.uri);
      }

      if (isPilotPrivacyRoute) return null;

      if (session.isDeletionRecovery) {
        return isAccountDeletionRecoveryRoute
            ? null
            : AppRoutes.accountDeletionRecovery;
      }
      if (isAccountDeletionRecoveryRoute) return AppRoutes.dashboard;

      final participationRequired =
          ref.read(appConfigProvider).requiresPilotParticipation &&
          session.isAuthenticated &&
          !session.profile.hasCurrentPilotParticipation;
      if (participationRequired) {
        return isPilotParticipationRoute ? null : AppRoutes.pilotParticipation;
      }

      if (isPilotParticipationRoute) {
        if (ref.read(appConfigProvider).isHostedEnvironment &&
            session.isAuthenticated &&
            !session.profile.hasCurrentPilotParticipation) {
          return null;
        }
        if (session.requiresOnboarding) return AppRoutes.onboarding;
        final continuation = pendingPostAuthLocation?.toString();
        pendingPostAuthLocation = null;
        return continuation ?? AppRoutes.dashboard;
      }

      if (session.requiresOnboarding && !isOnboardingRoute) {
        pendingPostAuthLocation = null;
        return AppRoutes.onboarding;
      }

      if (isAuthRoute) {
        final continuation =
            _postAuthContinuation(state.uri) ??
            pendingPostAuthLocation?.toString();
        pendingPostAuthLocation = null;
        return continuation ?? AppRoutes.dashboard;
      }

      if (!session.requiresOnboarding &&
          isOnboardingRoute &&
          !isEditingOnboarding) {
        return AppRoutes.dashboard;
      }

      return null;
    },
    routes: [
      GoRoute(path: '/', redirect: (context, state) => AppRoutes.dashboard),
      GoRoute(
        path: AppRoutes.auth,
        builder: (context, state) => const AuthPage(),
      ),
      GoRoute(
        path: AppRoutes.passwordRecovery,
        builder: (context, state) => const PasswordRecoveryPage(),
      ),
      GoRoute(
        path: AppRoutes.pilotPrivacyNotice,
        builder: (context, state) => const PilotPrivacyNoticePage(),
      ),
      GoRoute(
        path: AppRoutes.pilotParticipation,
        builder: (context, state) => const PilotParticipationPage(),
      ),
      GoRoute(
        path: AppRoutes.accountDeletionRecovery,
        builder: (context, state) => const AccountDeletionRecoveryPage(),
      ),
      GoRoute(
        path: AppRoutes.onboarding,
        builder: (context, state) => OnboardingPage(
          editing: state.uri.queryParameters['edit'] == '1',
          openStudySetup: state.uri.queryParameters['section'] == 'study',
        ),
      ),
      GoRoute(
        path: AppRoutes.quickMoodCheckIn,
        builder: (context, state) => QuickMoodCheckInPage(
          openToday: state.extra == AppRoutes.todayEvening,
          proposal: state.extra is CaptureDraftProposal
              ? state.extra as CaptureDraftProposal
              : null,
        ),
      ),
      GoRoute(
        path: AppRoutes.morningCalibration,
        builder: (context, state) => MorningCalibrationPage(
          proposal: state.extra is CaptureDraftProposal
              ? state.extra as CaptureDraftProposal
              : null,
        ),
      ),
      GoRoute(
        path: AppRoutes.ultraQuickCheckIn,
        builder: (context, state) => const UltraQuickCheckInPage(),
      ),
      ShellRoute(
        builder: (context, state, child) => MainShell(
          currentPath: state.uri.path,
          usesRootPager: true,
          child: child,
        ),
        routes: [
          GoRoute(
            path: AppRoutes.dashboard,
            pageBuilder: (context, state) => _rootTabPage(context, ref, state),
          ),
          GoRoute(
            path: AppRoutes.settings,
            pageBuilder: (context, state) => CupertinoPage<void>(
              key: state.pageKey,
              child: SettingsPage(
                detail: state.uri.queryParameters['detail'],
                target: state.extra is String ? state.extra as String : null,
              ),
            ),
          ),
          GoRoute(
            path: AppRoutes.notificationSettings,
            redirect: (context, state) =>
                ref.read(appSurfaceCapabilitiesProvider).canUseSyncedExecution
                ? null
                : AppRoutes.settings,
            builder: (context, state) => NotificationSettingsPage(
              target: state.extra is String ? state.extra as String : null,
            ),
          ),
          GoRoute(
            path: AppRoutes.focusProtection,
            redirect: (context, state) {
              if (windowsBlockingAvailable) return null;
              final capabilities = ref.read(appSurfaceCapabilitiesProvider);
              return capabilities.canUseDeviceFocusProtection &&
                      ref.read(focusProtectionPlatformSupportedProvider)
                  ? null
                  : AppRoutes.settings;
            },
            builder: (context, state) => windowsBlockingAvailable
                ? const WindowsBlockingPage()
                : const BlockingPage(),
          ),
          GoRoute(
            path: AppRoutes.phoneLock,
            redirect: (context, state) =>
                ref.read(focusProtectionPlatformSupportedProvider) &&
                    ref
                        .read(appSurfaceCapabilitiesProvider)
                        .canUseDeviceFocusProtection
                ? null
                : AppRoutes.settings,
            pageBuilder: (context, state) => PhoneLockRoutePage(
              key: state.pageKey,
              launch: state.extra is PhoneLockLaunch
                  ? state.extra as PhoneLockLaunch
                  : null,
            ),
          ),
          GoRoute(
            path: AppRoutes.personalLearning,
            redirect: (context, state) =>
                ref.read(appSurfaceCapabilitiesProvider).canUseSyncedExecution
                ? null
                : AppRoutes.settings,
            builder: (context, state) => const PersonalLearningPage(),
          ),
          GoRoute(
            path: AppRoutes.calendarIntegration,
            builder: (context, state) => const CalendarIntegrationPage(),
          ),
          GoRoute(
            path: AppRoutes.planner,
            pageBuilder: (context, state) => _rootTabPage(context, ref, state),
          ),
          GoRoute(
            path: AppRoutes.insights,
            pageBuilder: (context, state) => _rootTabPage(context, ref, state),
          ),
          GoRoute(
            path: AppRoutes.quickAction,
            builder: (context, state) => const QuickActionPage(),
          ),
          GoRoute(
            path: AppRoutes.habitCompletion,
            redirect: (context, state) =>
                ref.read(appSurfaceCapabilitiesProvider).canUseSyncedHabits
                ? null
                : AppRoutes.quickAction,
            builder: (context, state) => const HabitCompletionPage(),
          ),
          GoRoute(
            path: AppRoutes.habitManagement,
            redirect: (context, state) =>
                ref.read(appSurfaceCapabilitiesProvider).canUseSyncedHabits
                ? null
                : AppRoutes.planner,
            builder: (context, state) => const HabitManagementPage(),
          ),
          GoRoute(
            path: AppRoutes.weeklyReview,
            redirect: (context, state) =>
                ref.read(appSurfaceCapabilitiesProvider).canUseWeeklyReview
                ? null
                : AppRoutes.dashboard,
            builder: (context, state) => const WeeklyReviewPage(),
          ),
          GoRoute(
            path: AppRoutes.alerts,
            builder: (context, state) => const NotificationsPage(),
          ),
          GoRoute(
            path: AppRoutes.notifications,
            redirect: (context, state) => AppRoutes.alerts,
          ),
          GoRoute(
            path: AppRoutes.dailyCheckIn,
            redirect: (context, state) => AppRoutes.quickMoodCheckIn,
          ),
          GoRoute(
            path: AppRoutes.deepWork,
            redirect: (context, state) =>
                ref.read(appSurfaceCapabilitiesProvider).canUseSyncedExecution
                ? null
                : AppRoutes.quickAction,
            builder: (context, state) => FocusSessionPage(
              initialTargetKind: FocusTargetKind.fromCode(
                state.uri.queryParameters['target_kind'],
              ),
              initialTargetId: state.uri.queryParameters['target_id'],
              initialPlannedMinutes: _focusMinutes(
                state.uri.queryParameters['planned_minutes'],
              ),
              initialRecoveryMinutes: _recoveryMinutes(
                state.uri.queryParameters['recovery_minutes'],
              ),
              initialSourceKind: FocusScheduleSourceKind.fromCode(
                state.uri.queryParameters['source_kind'],
              ),
              initialSourceBlockId:
                  state.uri.queryParameters['source_block_id'],
              initialSessionId: state.uri.queryParameters['session_id'],
            ),
          ),
          GoRoute(
            path: AppRoutes.coach,
            redirect: (context, state) =>
                ref.read(appSurfaceCapabilitiesProvider).canShowCoachSurface
                ? null
                : AppRoutes.settings,
            pageBuilder: (context, state) => _rootTabPage(context, ref, state),
          ),
          GoRoute(
            path: AppRoutes.more,
            redirect: (context, state) => AppRoutes.coach,
          ),
        ],
      ),
      GoRoute(
        path: AppRoutes.preparationPlans,
        builder: (context, state) => Scaffold(
          body: DeadlinePlansPage(
            initialKind: DeadlinePlanKind.fromCode(
              state.uri.queryParameters['kind'],
            ),
            initialPlanId: state.uri.queryParameters['plan_id'],
            initialBalanceId: state.uri.queryParameters['balance_id'],
            openInitialReplan: state.uri.queryParameters['action'] == 'replan',
            sourceCalendarEventId:
                state.uri.queryParameters['calendar_event_id'],
          ),
        ),
      ),
      GoRoute(
        path: AppRoutes.plannerReplan,
        builder: (context, state) => Scaffold(
          body: DeadlinePlansPage(
            initialPlanId: state.uri.queryParameters['plan_id'],
            openInitialReplan: true,
            focusedReplan: true,
          ),
        ),
      ),
    ],
  );
  ref.listen(authControllerProvider, (_, __) => router.refresh());
  ref.listen(passwordRecoveryActiveProvider, (_, __) => router.refresh());
  ref.listen(appSurfaceCapabilitiesProvider, (_, __) => router.refresh());
  ref.listen(
    focusProtectionPlatformSupportedProvider,
    (_, __) => router.refresh(),
  );
  ref.onDispose(router.dispose);
  return router;
});

Page<void> _rootTabPage(BuildContext context, Ref ref, GoRouterState state) {
  Widget pageFor(String path) => switch (path) {
    AppRoutes.dashboard => const DashboardPage(),
    AppRoutes.insights => const InsightsPage(),
    AppRoutes.planner => PlannerPage(
      openCommitment: state.extra == AppRoutes.addPlannerCommitment,
    ),
    _ => const CoachPage(),
  };
  // GoRouter gives imperative pushes a distinct page identity. Preserve those
  // push/back surfaces; only the four declarative root locations share a pager.
  if (state.pageKey.value != state.fullPath) {
    return MaterialPage<void>(
      key: state.pageKey,
      child: pageFor(state.uri.path),
    );
  }
  final paths = [
    AppRoutes.dashboard,
    AppRoutes.insights,
    AppRoutes.planner,
    if (ref.read(appSurfaceCapabilitiesProvider).canShowCoachSurface)
      AppRoutes.coach,
  ];
  return MaterialPage<void>(
    key: const ValueKey('root-tabs'),
    child: Consumer(
      builder: (context, ref, _) {
        final tabs = ref.watch(_rootTabs);
        if (tabs == null) return const SizedBox.shrink();
        watchRootTabReads(ref, state.uri.path);
        return RootTabPager(
          key: ValueKey(tabs.owner),
          index: paths.indexOf(state.uri.path),
          count: paths.length,
          onSettled: (index) => context.go(paths[index]),
          pageBuilder: (context, index) => switch (paths[index]) {
            AppRoutes.dashboard => tabs.today,
            AppRoutes.planner => tabs.planner,
            final path => pageFor(path),
          },
        );
      },
    ),
  );
}

final _rootTabs = Provider.autoDispose((ref) {
  // Reuse immutable widget configurations, never Elements or controllers.
  // PageView still lazily mounts and disposes pages. Session changes discard
  // the configurations and both read-only previews.
  final auth = ref.watch(authControllerProvider);
  final session = auth.asData?.value;
  if (session == null ||
      session.isDeletionRecovery ||
      session.requiresOnboarding) {
    return null;
  }
  return (
    owner: (session.profile.id, session.isGuestSession),
    today: DashboardPage(preview: ref.watch(todayTabPreviewProvider)),
    planner: PlannerPage(preview: ref.watch(plannerTabPreviewProvider)),
  );
});

int? _focusMinutes(String? value) {
  if (value == null || !RegExp(r'^\d{1,3}$').hasMatch(value)) return null;
  final minutes = int.tryParse(value);
  return minutes != null && minutes >= 5 && minutes <= 240 ? minutes : null;
}

int? _recoveryMinutes(String? value) {
  if (value == null || !RegExp(r'^\d{1,2}$').hasMatch(value)) return null;
  final minutes = int.tryParse(value);
  if (minutes == 0) return 0;
  return minutes != null &&
          minutes >= 5 &&
          minutes <= 60 &&
          minutes.remainder(5) == 0
      ? minutes
      : null;
}

String _authLocationFor(Uri intendedLocation) {
  return Uri(
    path: AppRoutes.auth,
    queryParameters: {
      _postAuthContinuationParameter: intendedLocation.toString(),
    },
  ).toString();
}

String? _postAuthContinuation(Uri authLocation) {
  final raw = authLocation.queryParameters[_postAuthContinuationParameter];
  if (raw == null || raw.isEmpty) return null;

  final target = Uri.tryParse(raw);
  return target == null ? null : _validPostAuthLocation(target)?.toString();
}

Uri? _validPostAuthLocation(Uri target) {
  if (target.hasScheme ||
      target.hasAuthority ||
      target.fragment.isNotEmpty ||
      !_postAuthContinuationPaths.contains(target.path)) {
    return null;
  }
  return target;
}
