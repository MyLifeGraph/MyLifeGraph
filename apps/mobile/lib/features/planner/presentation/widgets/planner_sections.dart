import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../composition/planner_view_preferences.dart';
import '../../../../core/constants/app_radii.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/time/profile_timezone.dart';
import '../../../../core/theme/app_category_visuals.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_liquid_glass.dart';
import '../../../../core/theme/app_visual_tokens.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_menu_icon.dart';
import '../../../../core/widgets/app_schedule_day_card.dart';
import '../../../../core/widgets/app_surface.dart';
import '../../../deadline_plans/domain/exam_week_outlook.dart';
import '../../../deadline_plans/domain/exam_plan_health.dart';
import '../../domain/planner.dart';

class PlannerLockedCard extends StatelessWidget {
  const PlannerLockedCard({super.key});

  @override
  Widget build(BuildContext context) {
    final tokens = context.visualTokens;
    final text = Theme.of(context).textTheme;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: Padding(
          key: const ValueKey('planner-locked'),
          padding: EdgeInsets.symmetric(
            horizontal: 20,
            vertical: (MediaQuery.sizeOf(context).height * .14).clamp(
              28.0,
              126.0,
            ),
          ),
          child: Column(
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Icon(
                    AppIcons.calendarTodayOutlined,
                    size: 54,
                    color: tokens.brand,
                  ),
                  PositionedDirectional(
                    end: -6,
                    bottom: -4,
                    child: CircleAvatar(
                      radius: 15,
                      backgroundColor: tokens.surfaceInteractive,
                      child: AppMenuIcon(
                        AppIcons.lockOutline,
                        color: tokens.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              Text(
                'Synced Planner unavailable',
                style: text.titleLarge,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                'Planning requires a synced account. Guest sessions stay on this device.',
                style: text.bodyMedium?.copyWith(color: tokens.textSecondary),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyAgenda extends StatelessWidget {
  const _EmptyAgenda();

  @override
  Widget build(BuildContext context) {
    final tokens = context.visualTokens;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(AppIcons.calendarTodayOutlined, size: 26, color: tokens.brand),
            const SizedBox(height: 8),
            Text(
              'No planned or fixed items.',
              textAlign: TextAlign.center,
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: tokens.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}

class PlannerAddNewSection extends StatelessWidget {
  const PlannerAddNewSection({
    super.key,
    required this.busy,
    required this.calendarPreference,
    required this.availabilityIncomplete,
    required this.onTask,
    required this.onHabit,
    required this.onExam,
    required this.onAssignment,
    required this.onCommitment,
    required this.onReviewSetup,
    required this.onCalendarPreference,
    this.showCreationActions = true,
  });

  final bool busy;
  final PlannerPreferences? calendarPreference;
  final bool availabilityIncomplete;
  final VoidCallback onTask;
  final VoidCallback onHabit;
  final VoidCallback onExam;
  final VoidCallback onAssignment;
  final VoidCallback onCommitment;
  final VoidCallback onReviewSetup;
  final ValueChanged<bool>? onCalendarPreference;
  final bool showCreationActions;

  Future<void> openCreationMenu(BuildContext context) async {
    if (busy) return;
    await _openPlannerAddNewSheet(
      context,
      onTask: onTask,
      onHabit: onHabit,
      onExam: onExam,
      onAssignment: onAssignment,
      onCommitment: onCommitment,
    );
  }

  Widget buildCreationButton(BuildContext context) => FilledButton.icon(
    key: const ValueKey('planner-add-new-button'),
    onPressed: busy ? null : () => openCreationMenu(context),
    icon: const Icon(AppIcons.add),
    label: const Text('Add'),
  );

  @override
  Widget build(BuildContext context) {
    return AppCard(
      key: const ValueKey('planner-add-new'),
      padding: showCreationActions || availabilityIncomplete
          ? const EdgeInsets.all(AppSpacing.md)
          : const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.xs,
            ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (showCreationActions && MediaQuery.sizeOf(context).width < 620)
            SizedBox(
              width: double.infinity,
              child: FilledButton.tonalIcon(
                key: const ValueKey('planner-add-new-button'),
                onPressed: busy
                    ? null
                    : () => _openPlannerAddNewSheet(
                        context,
                        onTask: onTask,
                        onHabit: onHabit,
                        onExam: onExam,
                        onAssignment: onAssignment,
                        onCommitment: onCommitment,
                      ),
                icon: const Icon(AppIcons.add),
                label: const Text('Add new'),
              ),
            )
          else if (showCreationActions) ...[
            Text('Add new', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: AppSpacing.md),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                _CreateButton(
                  key: const ValueKey('planner-add-task'),
                  category: AppCategory.task,
                  icon: AppIcons.taskAltOutlined,
                  label: 'Task',
                  onPressed: busy ? null : onTask,
                ),
                _CreateButton(
                  key: const ValueKey('planner-add-habit'),
                  category: AppCategory.habit,
                  icon: AppIcons.repeatOutlined,
                  label: 'Habit',
                  onPressed: busy ? null : onHabit,
                ),
                _CreateButton(
                  key: const ValueKey('planner-add-exam'),
                  category: AppCategory.preparation,
                  icon: AppIcons.schoolOutlined,
                  label: 'Exam',
                  onPressed: busy ? null : onExam,
                ),
                _CreateButton(
                  key: const ValueKey('planner-add-assignment'),
                  category: AppCategory.preparation,
                  icon: AppIcons.assignmentOutlined,
                  label: 'Assignment',
                  onPressed: busy ? null : onAssignment,
                ),
                _CreateButton(
                  key: const ValueKey('planner-add-commitment'),
                  category: AppCategory.fixedCommitment,
                  icon: AppIcons.eventOutlined,
                  label: 'Fixed commitment',
                  onPressed: busy ? null : onCommitment,
                ),
              ],
            ),
          ],
          if (availabilityIncomplete) ...[
            if (showCreationActions) const Divider(height: AppSpacing.xl),
            Column(
              key: const ValueKey('planner-availability-warning'),
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(AppIcons.eventNoteOutlined),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Availability may be incomplete',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          const Text(
                            'Add recurring classes or work times before the first automatic plan. Calendar import stays optional.',
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                FilledButton.tonalIcon(
                  key: const ValueKey('planner-review-setup-schedule'),
                  onPressed: busy ? null : onReviewSetup,
                  icon: const Icon(AppIcons.calendarViewWeekOutlined),
                  label: const Text('Add weekly schedule'),
                ),
              ],
            ),
          ],
          if (calendarPreference != null) ...[
            if (showCreationActions || availabilityIncomplete)
              const Divider(height: AppSpacing.xl),
            SwitchListTile(
              key: const ValueKey('planner-calendar-consent'),
              contentPadding: EdgeInsets.zero,
              value: calendarPreference!.useCalendarBusyTime,
              onChanged: busy ? null : onCalendarPreference,
              title: const Text('Plan around calendar events'),
              subtitle: Text(
                calendarPreference!.calendarAvailable
                    ? 'Read-only · Review plans after import'
                    : 'Import a calendar first (.ics).',
              ),
            ),
          ],
        ],
      ),
    );
  }
}

Future<void> _openPlannerAddNewSheet(
  BuildContext context, {
  required VoidCallback onTask,
  required VoidCallback onHabit,
  required VoidCallback onExam,
  required VoidCallback onAssignment,
  required VoidCallback onCommitment,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: Theme.of(context).colorScheme.surface.withAlpha(255),
    builder: (sheetContext) {
      final options =
          <
            ({
              String key,
              AppCategory category,
              IconData icon,
              String label,
              VoidCallback onSelect,
            })
          >[
            (
              key: 'planner-add-task',
              category: AppCategory.task,
              icon: AppIcons.taskAltOutlined,
              label: 'Task',
              onSelect: onTask,
            ),
            (
              key: 'planner-add-habit',
              category: AppCategory.habit,
              icon: AppIcons.repeatOutlined,
              label: 'Habit',
              onSelect: onHabit,
            ),
            (
              key: 'planner-add-exam',
              category: AppCategory.preparation,
              icon: AppIcons.schoolOutlined,
              label: 'Exam',
              onSelect: onExam,
            ),
            (
              key: 'planner-add-assignment',
              category: AppCategory.preparation,
              icon: AppIcons.assignmentOutlined,
              label: 'Assignment',
              onSelect: onAssignment,
            ),
            (
              key: 'planner-add-commitment',
              category: AppCategory.fixedCommitment,
              icon: AppIcons.eventOutlined,
              label: 'Fixed commitment',
              onSelect: onCommitment,
            ),
          ];
      return SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Add new',
                        style: Theme.of(sheetContext).textTheme.titleLarge,
                      ),
                    ),
                    IconButton(
                      tooltip: MaterialLocalizations.of(
                        sheetContext,
                      ).closeButtonTooltip,
                      icon: const Icon(AppIcons.close),
                      onPressed: () => Navigator.pop(sheetContext),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  AppSpacing.sm,
                  AppSpacing.md,
                  AppSpacing.lg,
                ),
                child: Column(
                  children: [
                    for (final option in options) ...[
                      if (option.key == 'planner-add-exam' ||
                          option.key == 'planner-add-commitment')
                        const Divider(height: AppSpacing.md),
                      ListTile(
                        key: ValueKey(option.key),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.sm,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppRadii.md),
                        ),
                        leading: AppMenuIcon(
                          option.icon,
                          color: scheduleAccent(sheetContext, option.category),
                        ),
                        title: Text(
                          option.label,
                          style: Theme.of(sheetContext).textTheme.titleMedium,
                        ),
                        subtitle: option.key == 'planner-add-commitment'
                            ? Semantics(
                                hint: 'One-time or weekly appointment',
                                excludeSemantics: true,
                                child: Text(
                                  'One-time or weekly appointment',
                                  style: Theme.of(sheetContext)
                                      .textTheme
                                      .bodySmall
                                      ?.copyWith(
                                        color: sheetContext
                                            .visualTokens
                                            .textSecondary,
                                      ),
                                ),
                              )
                            : null,
                        trailing: const AppMenuIcon.end(),
                        onTap: () {
                          Navigator.pop(sheetContext);
                          option.onSelect();
                        },
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

class _CreateButton extends StatelessWidget {
  const _CreateButton({
    required this.category,
    required this.icon,
    required this.label,
    required this.onPressed,
    super.key,
  });

  final AppCategory category;
  final IconData icon;
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final visual = category.visual(context);
    return OutlinedButton.icon(
      style: OutlinedButton.styleFrom(
        foregroundColor: visual.foreground,
        backgroundColor: visual.background,
        side: BorderSide.none,
      ),
      onPressed: onPressed,
      icon: Icon(icon),
      label: Text(label),
    );
  }
}

class PlannerExamWeekOutlookSection extends StatelessWidget {
  const PlannerExamWeekOutlookSection({
    super.key,
    required this.value,
    required this.onRetry,
    required this.onEveningCheckIn,
    required this.onReviewPlan,
    required this.onReplan,
    this.enabled = true,
  });

  final AsyncValue<ExamWeekOutlook?> value;
  final VoidCallback onRetry;
  final VoidCallback onEveningCheckIn;
  final ValueChanged<String> onReviewPlan;
  final ValueChanged<String> onReplan;
  final bool enabled;

  @override
  Widget build(BuildContext context) => value.when(
    loading: () => const AppCard(
      key: ValueKey('planner-exam-week-outlook-loading'),
      child: Row(
        children: [
          SizedBox.square(
            dimension: 20,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
          SizedBox(width: AppSpacing.md),
          Expanded(child: Text('Checking the next exam window…')),
        ],
      ),
    ),
    error: (_, __) => AppCard(
      key: const ValueKey('planner-exam-week-outlook-error'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Exam outlook unavailable',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: AppSpacing.sm),
          const Text(
            'Capacity and sleep context could not be read. Try loading the outlook again.',
          ),
          const SizedBox(height: AppSpacing.md),
          OutlinedButton.icon(
            onPressed: onRetry,
            icon: const Icon(AppIcons.refresh),
            label: const Text('Retry outlook'),
          ),
        ],
      ),
    ),
    data: (outlook) {
      if (outlook == null || outlook.mode == 'inactive') {
        return const SizedBox.shrink();
      }
      return _ExamWeekOutlookCard(
        outlook: outlook,
        onEveningCheckIn: onEveningCheckIn,
        onReviewPlan: onReviewPlan,
        onReplan: onReplan,
        enabled: enabled,
      );
    },
  );
}

class _ExamWeekOutlookCard extends StatelessWidget {
  const _ExamWeekOutlookCard({
    required this.outlook,
    required this.onEveningCheckIn,
    required this.onReviewPlan,
    required this.onReplan,
    required this.enabled,
  });

  final ExamWeekOutlook outlook;
  final VoidCallback onEveningCheckIn;
  final ValueChanged<String> onReviewPlan;
  final ValueChanged<String> onReplan;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final urgent =
        outlook.mode == 'overdue' ||
        {'high', 'critical'}.contains(outlook.riskLevel);
    final accent = urgent ? colors.error : colors.tertiary;
    final shortNights = outlook.recentSleepNights
        .where((night) => night.atLeastOneHourShort)
        .length;
    return AppCard(
      key: ValueKey('planner-exam-week-outlook-${outlook.mode}'),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xs,
      ),
      child: ExpansionTile(
        key: const PageStorageKey('planner-exam-outlook-details'),
        tilePadding: EdgeInsets.zero,
        childrenPadding: EdgeInsets.zero,
        shape: const Border(),
        collapsedShape: const Border(),
        leading: Icon(
          outlook.mode == 'overdue'
              ? AppIcons.reportGmailerrorredOutlined
              : outlook.mode == 'exam_week'
              ? AppIcons.schoolOutlined
              : AppIcons.visibilityOutlined,
          color: accent,
        ),
        title: Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.xs,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              _outlookTitle(outlook.mode),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            _OutlookRiskChip(
              label: _riskLabel(outlook.riskLevel),
              color: accent,
            ),
          ],
        ),
        subtitle: Text(_outlookSummary(outlook)),
        children: [
          const SizedBox(height: AppSpacing.md),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: colors.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(AppRadii.lg),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _capacityLabel(outlook.capacityStatus),
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  '${_minutes(outlook.minutes.remainingMinutes)} remaining · '
                  '${_minutes(outlook.minutes.futureScheduledMinutes)} already scheduled before the warning buffer',
                ),
                if (outlook.minutes.missedPreparationMinutes > 0)
                  Text(
                    '${_minutes(outlook.minutes.missedPreparationMinutes)} in missed, uncredited blocks',
                  ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          if (outlook.currentSleepPlan == null) ...[
            const Text(
              'No personal sleep plan is saved yet. The protected-capacity comparison remains unknown.',
            ),
            const SizedBox(height: AppSpacing.sm),
            OutlinedButton.icon(
              key: const ValueKey('exam-outlook-evening-check-in'),
              onPressed: onEveningCheckIn,
              icon: const Icon(AppIcons.bedtimeOutlined),
              label: const Text('Set it in Evening check-in'),
            ),
          ] else ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(AppIcons.bedtimeOutlined),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    'Sleep plan ${outlook.currentSleepPlan!.plannedSleepTime} · '
                    '${_minutes(outlook.currentSleepPlan!.sleepTargetMinutes)} target. '
                    'This outlook protects it hypothetically; it does not lock time.',
                  ),
                ),
              ],
            ),
            if (shortNights >= 2) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(
                '$shortNights of the last ${outlook.recentSleepNights.length} valid nights were at least one hour below their saved target.',
                style: Theme.of(
                  context,
                ).textTheme.bodyMedium?.copyWith(color: accent),
              ),
            ],
          ],
          if (outlook.warningCodes.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.md),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: outlook.warningCodes
                  .map(
                    (code) => Chip(
                      avatar: Icon(
                        AppIcons.warningAmberOutlined,
                        size: 18,
                        color: accent,
                      ),
                      label: Text(_warningLabel(code)),
                    ),
                  )
                  .toList(growable: false),
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          for (final exam in outlook.exams) ...[
            _OutlookExamRow(
              exam: exam,
              onReview: enabled ? () => onReviewPlan(exam.planId) : null,
              onReplan: enabled ? () => onReplan(exam.planId) : null,
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
          if (outlook.assignments.isNotEmpty) ...[
            const Divider(),
            Text(
              'Assignments counted in capacity',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: AppSpacing.xs),
            for (final assignment in outlook.assignments)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                child: Text(
                  '${assignment.title} · ${_minutes(assignment.remainingMinutes)} remaining · due ${_outlookDueLabel(assignment)}',
                ),
              ),
          ],
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Read-only outlook. Opening this card neither creates a preview nor changes your current saved plan.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

class _OutlookRiskChip extends StatelessWidget {
  const _OutlookRiskChip({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(
      horizontal: AppSpacing.sm,
      vertical: AppSpacing.xs,
    ),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(AppRadii.pill),
    ),
    child: Text(
      label,
      style: Theme.of(context).textTheme.labelLarge?.copyWith(color: color),
    ),
  );
}

class _OutlookExamRow extends StatelessWidget {
  const _OutlookExamRow({
    required this.exam,
    required this.onReview,
    required this.onReplan,
  });

  final ExamWeekPlanOutlook exam;
  final VoidCallback? onReview;
  final VoidCallback? onReplan;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(AppSpacing.md),
    decoration: BoxDecoration(
      border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
      borderRadius: BorderRadius.circular(AppRadii.lg),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(top: AppSpacing.sm),
                child: Text(
                  exam.title,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
            ),
            IconButton(
              tooltip: 'Review plan',
              onPressed: onReview,
              icon: const Icon(AppIcons.visibilityOutlined, size: 20),
            ),
            IconButton(
              tooltip: 'Replan remaining time',
              onPressed: onReplan,
              icon: const Icon(AppIcons.editCalendarOutlined, size: 20),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          '${_outlookDueLabel(exam)} · ${_minutes(exam.remainingMinutes)} remaining',
        ),
        if (exam.missedPreparationMinutes > 0)
          Text(
            '${_minutes(exam.missedPreparationMinutes)} missed and still uncredited',
          ),
        if (exam.pendingPreviewSleepOverlap)
          const Text(
            'The staged preview overlaps the saved sleep window. It remains unconfirmed.',
          ),
      ],
    ),
  );
}

String _outlookTitle(String mode) => switch (mode) {
  'watch' => 'Exam watch · next 14 days',
  'exam_week' => 'Exam week',
  'overdue' => 'Exam plan overdue',
  _ => 'Exam outlook',
};

String _outlookSummary(ExamWeekOutlook outlook) => switch (outlook.mode) {
  'watch' =>
    '${outlook.exams.length} upcoming exam${outlook.exams.length == 1 ? '' : 's'}',
  'exam_week' =>
    '${outlook.exams.length} exam${outlook.exams.length == 1 ? '' : 's'} in the next 7 days',
  'overdue' => 'Preparation left after the exam deadline',
  _ => '',
};

String _riskLabel(String risk) => switch (risk) {
  'on_track' => 'On track',
  'attention' => 'Attention',
  'high' => 'High risk',
  'critical' => 'Critical',
  _ => 'Unknown',
};

String _capacityLabel(String capacity) => switch (capacity) {
  'fits_with_sleep_protected' => 'Remaining work fits with sleep protected',
  'fits_only_using_sleep_window' =>
    'Remaining work fits only by using the sleep window',
  'does_not_fit_before_buffer' =>
    'Remaining work does not fit before the warning buffer',
  _ => 'Capacity is incomplete',
};

String _warningLabel(String code) => switch (code) {
  'exam_overdue' => 'Exam overdue',
  'missing_recommended_buffer' => 'Missing exam buffer',
  'missed_preparation_blocks' => 'Missed preparation',
  'remaining_work_does_not_fit' => 'Remaining work does not fit',
  'sleep_capacity_tradeoff' => 'Sleep-capacity tradeoff',
  'repeated_sleep_shortfall' => 'Repeated sleep shortfall',
  'sleep_plan_missing' => 'Sleep plan missing',
  'capacity_incomplete' => 'Capacity incomplete',
  'pending_preview_sleep_overlap' => 'Preview overlaps sleep',
  _ => code,
};

String _outlookDueLabel(ExamWeekPlanOutlook plan) {
  if (plan.daysRemaining < 0) {
    return '${-plan.daysRemaining} day${plan.daysRemaining == -1 ? '' : 's'} overdue';
  }
  if (plan.daysRemaining == 0) return 'due today';
  return 'due in ${plan.daysRemaining} day${plan.daysRemaining == 1 ? '' : 's'}';
}

class PlannerNeedsAttentionSection extends StatelessWidget {
  const PlannerNeedsAttentionSection({
    super.key,
    required this.items,
    required this.examPlanHealth,
    required this.onOpen,
    required this.onOpenExamHealth,
    required this.onRetryExamHealth,
    this.enabled = true,
  });

  final List<PlannerAttention> items;
  final AsyncValue<ExamPlanHealth?> examPlanHealth;
  final ValueChanged<PlannerAttention> onOpen;
  final ValueChanged<String> onOpenExamHealth;
  final VoidCallback onRetryExamHealth;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final healthLoading = examPlanHealth.isLoading;
    final healthError = !healthLoading && examPlanHealth.hasError;
    final healthItems = healthLoading || healthError
        ? const <ExamPlanHealthItem>[]
        : examPlanHealth.valueOrNull?.needsAttention ??
              const <ExamPlanHealthItem>[];
    final showEmpty =
        items.isEmpty &&
        healthItems.isEmpty &&
        !healthLoading &&
        examPlanHealth.hasValue &&
        !healthError;
    final healthPlanIds = healthItems.map((exam) => exam.planId).toSet();
    final otherItems = items
        .where(
          (item) =>
              item.kind != 'unscheduled' ||
              !healthPlanIds.contains(item.planId),
        )
        .toList();
    return AppCard(
      key: const ValueKey('planner-needs-attention'),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.md,
        AppSpacing.sm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!showEmpty)
            _PlannerSectionHeading(
              title: 'Needs attention',
              color: context.visualTokens.danger,
              count: healthLoading || healthError
                  ? null
                  : otherItems.length + healthItems.length,
            ),
          if (showEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: AppSpacing.sm),
              child: Row(
                children: [
                  Icon(AppIcons.checkCircleOutline),
                  SizedBox(width: AppSpacing.sm),
                  Expanded(child: Text('Nothing currently needs review.')),
                ],
              ),
            ),
          for (final item in otherItems)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(
                item.kind == 'stale_preview'
                    ? AppIcons.updateOutlined
                    : item.kind == 'unscheduled'
                    ? AppIcons.timerOffOutlined
                    : AppIcons.warningAmberOutlined,
                color: Theme.of(context).colorScheme.error,
              ),
              title: Text(item.title),
              subtitle: Text(
                item.kind == 'unscheduled' && item.unplacedMinutes > 0
                    ? '${_minutes(item.unplacedMinutes)} without a time block'
                    : item.detail,
              ),
              trailing: item.planId == null
                  ? (item.target == 'study_setup'
                        ? const Icon(AppIcons.chevronRight)
                        : item.unplacedMinutes > 0
                        ? Text('${item.unplacedMinutes} min')
                        : null)
                  : const Icon(AppIcons.chevronRight),
              onTap:
                  !enabled ||
                      item.planId == null && item.target != 'study_setup'
                  ? null
                  : () => onOpen(item),
            ),
          if (healthLoading)
            const ListTile(
              contentPadding: EdgeInsets.zero,
              leading: SizedBox.square(
                dimension: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
              title: Text('Checking Exam capacity…'),
            )
          else if (healthError)
            ListTile(
              key: const ValueKey('planner-exam-health-transport-error'),
              contentPadding: EdgeInsets.zero,
              leading: const Icon(AppIcons.syncProblemOutlined),
              title: const Text('Exam capacity unavailable'),
              subtitle: const Text('Could not load. Try again.'),
              trailing: IconButton(
                tooltip: 'Retry Exam Plan Health',
                onPressed: onRetryExamHealth,
                icon: const Icon(AppIcons.refresh),
              ),
            ),
          for (final exam in healthItems)
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ListTile(
                  key: ValueKey('planner-exam-health-${exam.planId}'),
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    _plannerExamHealthIcon(exam.status),
                    color: _plannerExamHealthColor(context, exam.status),
                  ),
                  title: Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.xs,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(exam.title),
                      AppStatusPill(
                        label: _plannerExamHealthLabel(exam.status),
                        icon: _plannerExamHealthIcon(exam.status),
                        tone: _plannerExamHealthTone(exam.status),
                      ),
                    ],
                  ),
                  subtitle: Text(
                    '${_minutes(exam.minutesToSchedule)} without a time block',
                  ),
                  trailing: const Icon(AppIcons.chevronRight),
                  onTap: enabled ? () => onOpenExamHealth(exam.planId) : null,
                ),
                ExpansionTile(
                  key: ValueKey('planner-attention-details-${exam.planId}'),
                  tilePadding: EdgeInsets.zero,
                  title: const Text('Details'),
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        exam.reserveMinutes == null
                            ? 'Spare time unknown'
                            : exam.reserveMinutes! < 0
                            ? '${_minutes(-exam.reserveMinutes!)} short'
                            : '${_minutes(exam.reserveMinutes!)} spare',
                      ),
                    ),
                    for (final item in items.where(
                      (item) =>
                          item.kind == 'unscheduled' &&
                          item.planId == exam.planId,
                    ))
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          item.kind == 'unscheduled' && item.unplacedMinutes > 0
                              ? '${_minutes(item.unplacedMinutes)} unplaced in saved plan'
                              : item.detail,
                        ),
                        trailing: const Icon(AppIcons.chevronRight),
                        onTap: enabled ? () => onOpen(item) : null,
                      ),
                  ],
                ),
              ],
            ),
        ],
      ),
    );
  }
}

String _plannerExamHealthLabel(ExamPlanHealthStatus status) => switch (status) {
  ExamPlanHealthStatus.green => 'Healthy capacity',
  ExamPlanHealthStatus.yellow => 'Plan soon',
  ExamPlanHealthStatus.red => 'Not enough time',
  ExamPlanHealthStatus.unknown => 'Availability unknown',
};

AppStatusTone _plannerExamHealthTone(ExamPlanHealthStatus status) =>
    switch (status) {
      ExamPlanHealthStatus.green => AppStatusTone.success,
      ExamPlanHealthStatus.yellow => AppStatusTone.attention,
      ExamPlanHealthStatus.red => AppStatusTone.danger,
      ExamPlanHealthStatus.unknown => AppStatusTone.info,
    };

IconData _plannerExamHealthIcon(ExamPlanHealthStatus status) =>
    switch (status) {
      ExamPlanHealthStatus.green => AppIcons.checkCircleOutline,
      ExamPlanHealthStatus.yellow => AppIcons.warningAmberOutlined,
      ExamPlanHealthStatus.red => AppIcons.errorOutline,
      ExamPlanHealthStatus.unknown => AppIcons.infoOutline,
    };

Color _plannerExamHealthColor(
  BuildContext context,
  ExamPlanHealthStatus status,
) => switch (status) {
  ExamPlanHealthStatus.green => Theme.of(context).colorScheme.primary,
  ExamPlanHealthStatus.yellow => Theme.of(context).colorScheme.tertiary,
  ExamPlanHealthStatus.red => Theme.of(context).colorScheme.error,
  ExamPlanHealthStatus.unknown => Theme.of(context).colorScheme.secondary,
};

enum _SevenDayView { swipe, list }

class PlannerSevenDaySection extends ConsumerStatefulWidget {
  const PlannerSevenDaySection({
    super.key,
    required this.days,
    required this.timezone,
    required this.onItemTap,
    this.onImportCalendar,
    this.onAdd,
    this.showAddButton = false,
    this.enabled = true,
  });

  final List<PlannerDay> days;
  final String timezone;
  final ValueChanged<PlannerDayItem> onItemTap;
  final VoidCallback? onImportCalendar;
  final VoidCallback? onAdd;
  final bool showAddButton;
  final bool enabled;

  @override
  ConsumerState<PlannerSevenDaySection> createState() =>
      _PlannerSevenDaySectionState();
}

class _PlannerSevenDaySectionState extends ConsumerState<PlannerSevenDaySection>
    with AutomaticKeepAliveClientMixin<PlannerSevenDaySection> {
  @override
  bool get wantKeepAlive => true;

  _SevenDayView get _view =>
      ref.watch(plannerListProvider) ? _SevenDayView.list : _SevenDayView.swipe;
  set _view(_SevenDayView value) => ref
      .read(plannerListProvider.notifier)
      .select(value == _SevenDayView.list);
  late int _page;

  @override
  void initState() {
    super.initState();
    _page = _initialPage(widget.days);
  }

  @override
  void didUpdateWidget(PlannerSevenDaySection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.days.length != widget.days.length ||
        (widget.days.isNotEmpty &&
            oldWidget.days.first.localDate != widget.days.first.localDate)) {
      _page = _initialPage(widget.days);
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide =
            constraints.maxWidth >= 600 &&
            MediaQuery.textScalerOf(context).scale(16) < 24;
        final title = Text(
          'Next seven days',
          style: wide
              ? Theme.of(context).textTheme.headlineSmall
              : Theme.of(context).textTheme.titleLarge,
        );
        final controls = Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (wide && _view == _SevenDayView.swipe)
              TextButton(
                onPressed: widget.days.isEmpty
                    ? null
                    : () => _goTo(_initialPage(widget.days)),
                child: const Text('Today'),
              ),
            if (widget.onImportCalendar != null)
              IconButton(
                key: const ValueKey('planner-import-calendar'),
                tooltip: 'Import calendar (.ics)',
                onPressed: widget.onImportCalendar,
                icon: const Icon(AppIcons.downloadOutlined),
              ),
            if (widget.showAddButton) ...[
              OutlinedButton.icon(
                key: const ValueKey('planner-add-new-button'),
                onPressed: widget.onAdd,
                icon: const Icon(AppIcons.add, size: 20),
                label: const Text('Add'),
                style: OutlinedButton.styleFrom(
                  backgroundColor: AppLiquidGlass.violetOf(context)
                      ? AppLiquidGlass.controlTint
                      : context.visualTokens.brand.withValues(alpha: .16),
                  foregroundColor: context.visualTokens.textPrimary,
                  side: BorderSide.none,
                  minimumSize: const Size(0, 44),
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                  ),
                  visualDensity: wide
                      ? VisualDensity.compact
                      : VisualDensity.standard,
                  shape: const StadiumBorder(),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
            ],
            if (wide && _view == _SevenDayView.swipe) ...[
              IconButton(
                tooltip: 'Previous day',
                onPressed: _page > 0 ? () => _goTo(_page - 1) : null,
                icon: const RotatedBox(
                  quarterTurns: 2,
                  child: Icon(AppIcons.chevronRight),
                ),
              ),
              IconButton(
                tooltip: 'Next day',
                onPressed: _page < widget.days.length - 1
                    ? () => _goTo(_page + 1)
                    : null,
                icon: const Icon(AppIcons.chevronRight),
              ),
            ],
            _sevenDayViewToggle(context),
          ],
        );
        final content = Column(
          key: const ValueKey('planner-seven-days'),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (wide)
              Row(
                children: [
                  Expanded(child: title),
                  controls,
                ],
              )
            else
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.xs,
                children: [title, controls],
              ),
            const SizedBox(height: AppSpacing.sm),
            if (_view == _SevenDayView.list)
              _sevenDayList()
            else
              _sevenDayPager(context, wide: wide),
          ],
        );
        return content;
      },
    );
  }

  Widget _sevenDayViewToggle(BuildContext context) {
    final tokens = context.visualTokens;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: tokens.surfaceSubtle,
        borderRadius: BorderRadius.circular(AppRadii.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _sevenDayViewIcon(
            context,
            key: const ValueKey('planner-seven-days-swipe'),
            selected: _view == _SevenDayView.swipe,
            icon: AppIcons.viewTimelineOutlined,
            tooltip: 'Days',
            onPressed: () => setState(() => _view = _SevenDayView.swipe),
          ),
          _sevenDayViewIcon(
            context,
            key: const ValueKey('planner-seven-days-list'),
            selected: _view == _SevenDayView.list,
            icon: AppIcons.descriptionOutlined,
            tooltip: 'List',
            onPressed: () => setState(() => _view = _SevenDayView.list),
          ),
        ],
      ),
    );
  }

  Widget _sevenDayViewIcon(
    BuildContext context, {
    required Key key,
    required bool selected,
    required IconData icon,
    required String tooltip,
    required VoidCallback onPressed,
  }) {
    final tokens = context.visualTokens;
    return IconButton(
      key: key,
      tooltip: tooltip,
      isSelected: selected,
      visualDensity: VisualDensity.standard,
      onPressed: onPressed,
      icon: Icon(
        icon,
        size: 19,
        color: selected ? tokens.textPrimary : tokens.textSecondary,
      ),
      style: IconButton.styleFrom(
        shape: const StadiumBorder(),
        backgroundColor: selected
            ? (AppLiquidGlass.violetOf(context)
                  ? AppLiquidGlass.controlTint
                  : tokens.brand.withValues(alpha: 0.22))
            : null,
      ),
    );
  }

  Widget _dayCard(PlannerDay day, {required bool showDate}) =>
      AppScheduleDayCard(
        timelineStyle: true,
        localDate: day.localDate,
        showDate: showDate,
        items: day.items
            .map(
              (item) => _plannerDayItemView(
                item,
                enabled: widget.enabled,
                timezone: widget.timezone,
              ),
            )
            .toList(growable: false),
        emptyLabel: 'No planned or fixed items.',
        onItemTap: (view) => widget.onItemTap(view.payload! as PlannerDayItem),
      );

  Widget _sevenDayList() {
    if (widget.days.isEmpty) return const _EmptyAgenda();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final day in widget.days) ...[
          _dayCard(day, showDate: true),
          if (day != widget.days.last) const SizedBox(height: AppSpacing.sm),
        ],
      ],
    );
  }

  Widget _sevenDayPager(BuildContext context, {required bool wide}) {
    if (widget.days.isEmpty) {
      return _dayViewport(context, child: const _EmptyAgenda());
    }
    final day = widget.days[_page.clamp(0, widget.days.length - 1)];
    final tokens = context.visualTokens;
    return Column(
      children: [
        if (!wide)
          Row(
            children: [
              IconButton(
                tooltip: 'Previous day',
                onPressed: _page > 0 ? () => _goTo(_page - 1) : null,
                icon: const RotatedBox(
                  quarterTurns: 2,
                  child: Icon(AppIcons.chevronRight),
                ),
              ),
              Expanded(
                child: Text(
                  DateFormat('EEEE, MMM d').format(day.localDate),
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              IconButton(
                tooltip: 'Next day',
                onPressed: _page < widget.days.length - 1
                    ? () => _goTo(_page + 1)
                    : null,
                icon: const Icon(AppIcons.chevronRight),
              ),
            ],
          ),
        LayoutBuilder(
          builder: (context, constraints) {
            final scaled = MediaQuery.textScalerOf(context).scale(16);
            final dayWidth = (constraints.maxWidth / widget.days.length).clamp(
              scaled >= 24
                  ? 76.0
                  : scaled > 18
                  ? 44.0
                  : 40.0,
              double.infinity,
            );
            final chips = Row(
              children: [
                for (var index = 0; index < widget.days.length; index++)
                  SizedBox(
                    width: dayWidth,
                    child: Semantics(
                      selected: index == _page,
                      button: true,
                      label: DateFormat(
                        'EEEE, MMMM d',
                      ).format(widget.days[index].localDate),
                      child: Padding(
                        padding: EdgeInsets.symmetric(horizontal: wide ? 4 : 1),
                        child: Material(
                          color: index == _page
                              ? AppLiquidGlass.violetOf(context)
                                    ? AppLiquidGlass.controlTint
                                    : tokens.brand.withValues(alpha: .36)
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(AppRadii.lg),
                          clipBehavior: Clip.antiAlias,
                          child: InkWell(
                            key: ValueKey('planner-day-chip-$index'),
                            onTap: () => _goTo(index),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 7),
                              child: Column(
                                children: [
                                  Text(
                                    DateFormat(
                                      'E',
                                    ).format(widget.days[index].localDate),
                                    style: Theme.of(context)
                                        .textTheme
                                        .labelMedium
                                        ?.copyWith(
                                          color: index == _page
                                              ? tokens.textPrimary
                                              : tokens.textSecondary,
                                        ),
                                  ),
                                  const SizedBox(height: AppSpacing.xs),
                                  Text(
                                    DateFormat.d().format(
                                      widget.days[index].localDate,
                                    ),
                                    style: Theme.of(
                                      context,
                                    ).textTheme.titleLarge,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            );
            return dayWidth * widget.days.length <= constraints.maxWidth + .5
                ? chips
                : SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: chips,
                  );
          },
        ),
        const SizedBox(height: AppSpacing.md),
        if (wide) ...[
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              DateFormat('EEEE, MMMM d').format(day.localDate),
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        GestureDetector(
          onHorizontalDragEnd: (details) {
            final velocity = details.primaryVelocity ?? 0;
            if (velocity < -180) _goTo(_page + 1);
            if (velocity > 180) _goTo(_page - 1);
          },
          child: _dayViewport(
            context,
            child: day.items.isEmpty
                ? const _EmptyAgenda()
                : _dayCard(day, showDate: false),
          ),
        ),
      ],
    );
  }

  Widget _dayViewport(BuildContext context, {required Widget child}) {
    return Container(
      key: const ValueKey('planner-day-viewport'),
      constraints: const BoxConstraints(minHeight: 96),
      width: double.infinity,
      child: child,
    );
  }

  void _goTo(int page) {
    final last = widget.days.length - 1;
    final next = page.clamp(0, last);
    if (next == _page) return;
    setState(() => _page = next);
  }

  int _initialPage(List<PlannerDay> days) {
    final today = DateTime.now();
    for (var i = 0; i < days.length; i++) {
      final date = days[i].localDate;
      if (date.year == today.year &&
          date.month == today.month &&
          date.day == today.day) {
        return i;
      }
    }
    return 0;
  }
}

AppScheduleDayItem _plannerDayItemView(
  PlannerDayItem item, {
  required bool enabled,
  required String timezone,
}) {
  final visual = _visual(item.kind);
  String clock(DateTime instant) => DateFormat.Hm().format(
    profileDateTimeAt(instant: instant, timezoneName: timezone),
  );
  final time = item.allDay
      ? 'All day'
      : item.recoveryMinutes > 0
      ? '${clock(item.startsAt!)}–'
            '${clock(item.endsAt!)} focus + '
            '${item.recoveryMinutes} min recovery · reserved until '
            '${clock(item.reservedEndsAt!)}'
      : '${clock(item.startsAt!)}–${clock(item.endsAt!)}';
  return AppScheduleDayItem(
    id: item.id,
    title: item.title,
    detail: time,
    category: visual.category,
    icon: visual.icon,
    actionable:
        enabled &&
        const {
          'manual_commitment',
          'task_block',
          'habit_slot',
          'preparation',
        }.contains(item.kind),
    payload: item,
  );
}

class PlannerPreparationSection extends StatelessWidget {
  const PlannerPreparationSection({
    super.key,
    required this.plans,
    required this.timezone,
    required this.onOpen,
    this.enabled = true,
  });

  final List<PlannerPreparation> plans;
  final String timezone;
  final ValueChanged<PlannerPreparation> onOpen;
  final bool enabled;

  @override
  Widget build(BuildContext context) => AppCard(
    key: const ValueKey('planner-ongoing-preparation'),
    padding: const EdgeInsets.fromLTRB(
      AppSpacing.md,
      AppSpacing.sm,
      AppSpacing.md,
      AppSpacing.sm,
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _PlannerSectionHeading(
          title: 'Ongoing preparation',
          count: plans.length,
        ),
        if (plans.isEmpty)
          const Padding(
            padding: EdgeInsets.only(top: AppSpacing.xs, bottom: AppSpacing.sm),
            child: Text('No active exams or assignments.'),
          )
        else
          for (final plan in plans)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(
                AppIcons.schoolOutlined,
                color: context.visualTokens.info,
              ),
              title: Text(plan.title),
              subtitle: Text(
                '${_minutes(plan.remainingMinutes)} remaining · '
                '${plan.nextBlockStartsAt == null ? 'no next block' : 'next ${DateFormat.MMMd().add_Hm().format(profileDateTimeAt(instant: plan.nextBlockStartsAt!, timezoneName: timezone))}'}',
              ),
              trailing: plan.hasPendingPreview
                  ? const Chip(label: Text('Preview'))
                  : const Icon(AppIcons.chevronRight),
              onTap: enabled ? () => onOpen(plan) : null,
            ),
      ],
    ),
  );
}

class PlannerPendingPreviewsSection extends StatelessWidget {
  const PlannerPendingPreviewsSection({
    super.key,
    required this.plans,
    required this.onOpen,
    this.enabled = true,
  });

  final List<PlannerActionPlan> plans;
  final ValueChanged<PlannerActionPlan> onOpen;
  final bool enabled;

  @override
  Widget build(BuildContext context) => AppCard(
    key: const ValueKey('planner-pending-previews'),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Pending previews', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: AppSpacing.xs),
        const Text(
          'Review every staged Task or Habit change before confirmation.',
        ),
        const SizedBox(height: AppSpacing.sm),
        for (final plan in plans)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(
              plan.targetKind == 'task'
                  ? AppIcons.taskOutlined
                  : AppIcons.repeatOutlined,
            ),
            title: Text(plan.pendingRevision!.targetTitle),
            subtitle: Text(
              '${plan.targetKind == 'task' ? 'Task' : 'Habit'} preview · '
              '${plan.pendingRevision!.plannedMinutes} min placed',
            ),
            trailing: const Icon(AppIcons.chevronRight),
            onTap: enabled ? () => onOpen(plan) : null,
          ),
      ],
    ),
  );
}

class PlannerHabitsSection extends StatelessWidget {
  const PlannerHabitsSection({
    super.key,
    required this.items,
    required this.onOpen,
    this.onManage,
    this.enabled = true,
  });

  final List<PlannerHabitSummary> items;
  final ValueChanged<PlannerHabitSummary> onOpen;
  final ValueChanged<PlannerHabitSummary>? onManage;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final unplanned = items
        .where((item) => item.planningStatus == 'unplanned')
        .length;
    return AppCard(
      key: const ValueKey('planner-habits'),
      padding: EdgeInsets.zero,
      child: ExpansionTile(
        initiallyExpanded: false,
        leading: _PlannerSummaryIcon(
          icon: AppIcons.repeatOutlined,
          color: context.visualTokens.info,
        ),
        title: Text('Habits', style: Theme.of(context).textTheme.titleMedium),
        subtitle: Text('${items.length} active · $unplanned unplanned'),
        children: [
          if (items.isEmpty)
            const Padding(
              padding: EdgeInsets.all(AppSpacing.md),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text('No active Habits.'),
              ),
            )
          else
            for (final item in items)
              ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                ),
                leading: const Icon(AppIcons.repeatOutlined),
                title: Text(item.title),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${_habitCadence(item)} · '
                      '${item.durationMinutes == null ? 'duration not set' : '${item.durationMinutes} min'} · '
                      '${item.planningStatus == 'scheduled' ? 'Scheduled' : 'Unplanned'}',
                    ),
                    if (item.ownership == 'setup' || item.hasPendingPreview)
                      Wrap(
                        spacing: AppSpacing.sm,
                        runSpacing: AppSpacing.xs,
                        children: [
                          if (item.ownership == 'setup')
                            const Text('Managed in Setup'),
                          if (item.hasPendingPreview)
                            const Text('Preview ready'),
                        ],
                      ),
                  ],
                ),
                trailing: onManage == null
                    ? const Icon(AppIcons.chevronRight)
                    : IconButton(
                        tooltip: 'Manage / remove habit',
                        icon: const Icon(AppIcons.tune),
                        onPressed: enabled ? () => onManage!(item) : null,
                      ),
                onTap: enabled ? () => onOpen(item) : null,
              ),
        ],
      ),
    );
  }
}

class PlannerUnscheduledTasksSection extends StatelessWidget {
  const PlannerUnscheduledTasksSection({
    super.key,
    required this.items,
    required this.onOpen,
    this.enabled = true,
    this.onAdd,
    this.onComplete,
    this.onRemove,
    this.updatingIds = const {},
  });

  final List<PlannerUnscheduledTask> items;
  final ValueChanged<PlannerUnscheduledTask> onOpen;
  final bool enabled;
  final VoidCallback? onAdd;
  final ValueChanged<PlannerUnscheduledTask>? onComplete;
  final ValueChanged<PlannerUnscheduledTask>? onRemove;
  final Set<String> updatingIds;

  @override
  Widget build(BuildContext context) => AppCard(
    key: const ValueKey('planner-unscheduled-tasks'),
    padding: const EdgeInsets.fromLTRB(
      AppSpacing.md,
      AppSpacing.sm,
      AppSpacing.md,
      AppSpacing.sm,
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _PlannerSectionHeading(
          title: 'Unscheduled tasks',
          count: items.length,
          action: onAdd == null
              ? null
              : IconButton(
                  tooltip: 'Add task',
                  onPressed: enabled ? onAdd : null,
                  icon: const Icon(AppIcons.add),
                ),
        ),
        if (items.isEmpty)
          const Padding(
            padding: EdgeInsets.only(bottom: AppSpacing.sm),
            child: Text('No tasks waiting for a plan.'),
          )
        else
          for (final item in items)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: updatingIds.contains(item.id)
                  ? const SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : IconButton(
                      tooltip: 'Complete task',
                      icon: const Icon(AppIcons.radioButtonUnchecked),
                      onPressed: enabled && onComplete != null
                          ? () => onComplete!(item)
                          : null,
                    ),
              title: Text(item.title),
              subtitle: Text(_reason(item)),
              trailing: PopupMenuButton<String>(
                tooltip: 'Task actions',
                enabled: enabled && !updatingIds.contains(item.id),
                onSelected: (value) =>
                    value == 'remove' ? onRemove?.call(item) : onOpen(item),
                itemBuilder: (_) => [
                  const PopupMenuItem(value: 'plan', child: Text('Plan task')),
                  if (onRemove != null)
                    const PopupMenuItem(
                      value: 'remove',
                      child: Text('Remove task'),
                    ),
                ],
              ),
              onTap: enabled && !updatingIds.contains(item.id)
                  ? () => onOpen(item)
                  : null,
              onLongPress:
                  enabled && !updatingIds.contains(item.id) && onRemove != null
                  ? () => onRemove!(item)
                  : null,
            ),
      ],
    ),
  );
}

class PlannerHistorySection extends StatelessWidget {
  const PlannerHistorySection({super.key, required this.items});

  final List<PlannerHistoryItem> items;

  @override
  Widget build(BuildContext context) => AppCard(
    key: const ValueKey('planner-history'),
    padding: EdgeInsets.zero,
    child: ExpansionTile(
      leading: _PlannerSummaryIcon(
        icon: AppIcons.archiveOutlined,
        color: context.visualTokens.textSecondary,
      ),
      title: Text(
        'Completed and archived',
        style: Theme.of(context).textTheme.titleMedium,
      ),
      subtitle: Text(items.length == 1 ? '1 item' : '${items.length} items'),
      children: [
        if (items.isEmpty)
          const Padding(
            padding: EdgeInsets.all(AppSpacing.md),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text('No history yet.'),
            ),
          )
        else
          for (final item in items)
            ListTile(
              leading: const Icon(AppIcons.history),
              title: Text(item.title),
              subtitle: Text(item.kind == 'task' ? 'Task' : 'Habit'),
            ),
      ],
    ),
  );
}

class _PlannerSummaryIcon extends StatelessWidget {
  const _PlannerSummaryIcon({required this.icon, required this.color});
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) => AppLiquidGlass.violetOf(context)
      ? Icon(icon, size: 22, color: color)
      : Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: color.withValues(alpha: .12),
            borderRadius: BorderRadius.circular(AppRadii.sm),
          ),
          child: Icon(icon, size: 22, color: color),
        );
}

class _PlannerSectionHeading extends StatelessWidget {
  const _PlannerSectionHeading({
    required this.title,
    this.color,
    this.count,
    this.action,
  });
  final String title;
  final Color? color;
  final int? count;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Padding(
          padding: const EdgeInsets.only(top: AppSpacing.xs),
          child: Text(
            title,
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
              color: color ?? context.visualTokens.textSecondary,
            ),
          ),
        ),
      ),
      if ((count ?? 0) > 1)
        Text('$count', style: Theme.of(context).textTheme.labelMedium),
      if (action != null) action!,
    ],
  );
}

class PlannerMutationError extends StatelessWidget {
  const PlannerMutationError({
    super.key,
    required this.exactRetryRequired,
    required this.conflict,
    required this.onRetryExact,
    required this.onReload,
  });

  final bool exactRetryRequired;
  final bool conflict;
  final VoidCallback? onRetryExact;
  final VoidCallback onReload;

  @override
  Widget build(BuildContext context) => AppCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          exactRetryRequired
              ? 'Result not confirmed'
              : conflict
              ? 'Planner changed'
              : 'Could not save change',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          exactRetryRequired
              ? 'Retry the exact submitted values, or reload before starting another change.'
              : conflict
              ? 'Reload current data and create a new preview. Active reservations were not changed.'
              : 'Your entered values are retained on this page.',
        ),
        const SizedBox(height: AppSpacing.sm),
        OverflowBar(
          alignment: onRetryExact != null
              ? MainAxisAlignment.end
              : MainAxisAlignment.start,
          overflowAlignment: OverflowBarAlignment.end,
          spacing: AppSpacing.sm,
          overflowSpacing: AppSpacing.sm,
          children: [
            if (onRetryExact != null)
              FilledButton(
                onPressed: onRetryExact,
                child: const Text('Retry same change'),
              ),
            OutlinedButton(
              onPressed: onReload,
              child: const Text('Reload Planner'),
            ),
          ],
        ),
      ],
    ),
  );
}

class PlannerLoadError extends StatelessWidget {
  const PlannerLoadError({super.key, required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => AppCard(
    child: Column(
      children: [
        const Text(
          'Planner could not be loaded. Check your connection and try again.',
        ),
        const SizedBox(height: AppSpacing.sm),
        OutlinedButton.icon(
          onPressed: onRetry,
          icon: const Icon(AppIcons.refresh),
          label: const Text('Retry'),
        ),
      ],
    ),
  );
}

class _BlockVisual {
  const _BlockVisual(this.icon, this.category);

  final IconData icon;
  final AppCategory category;
}

_BlockVisual _visual(String kind) => switch (kind) {
  'setup_commitment' => const _BlockVisual(
    AppIcons.settingsSuggestOutlined,
    AppCategory.setup,
  ),
  'manual_commitment' => const _BlockVisual(
    AppIcons.eventBusyOutlined,
    AppCategory.fixedCommitment,
  ),
  'task_block' => const _BlockVisual(AppIcons.taskOutlined, AppCategory.task),
  'habit_slot' => const _BlockVisual(
    AppIcons.repeatOutlined,
    AppCategory.habit,
  ),
  'preparation' => const _BlockVisual(
    AppIcons.schoolOutlined,
    AppCategory.preparation,
  ),
  _ => const _BlockVisual(AppIcons.calendarMonthOutlined, AppCategory.calendar),
};

String _reason(PlannerUnscheduledTask task) {
  if (task.reason == 'missing_scheduling_inputs') {
    final missing = [
      if (task.estimatedMinutes == null) 'duration',
      if (task.deadlineAt == null) 'deadline',
      if (task.preferredSessionMinutes == null) 'session length',
    ];
    if (missing.length == 3) return 'Set duration, deadline and session length';
    return 'Set ${missing.join(' and ')}';
  }
  return switch (task.reason) {
    'released' => 'Time released · Plan again',
    'no_time_available' => 'No time within current limits',
    _ => 'No time reserved',
  };
}

String _habitCadence(PlannerHabitSummary item) => switch (item.cadenceKind) {
  'daily' => 'Daily',
  'weekdays' => item.scheduledWeekdays.map(_weekdayShort).join(', '),
  _ => '${item.weeklyTarget} times per week',
};

String _weekdayShort(int value) =>
    const ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'][value - 1];

String _minutes(int value) {
  final hours = value ~/ 60;
  final minutes = value % 60;
  if (hours == 0) return '$minutes min';
  if (minutes == 0) return '$hours h';
  return '$hours h $minutes min';
}
