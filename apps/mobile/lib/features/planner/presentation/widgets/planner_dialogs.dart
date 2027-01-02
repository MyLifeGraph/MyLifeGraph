import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/constants/app_radii.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_category_visuals.dart';
import '../../../../core/theme/app_visual_tokens.dart';
import '../../../../core/widgets/app_editor.dart';
import '../../../../core/widgets/app_menu_icon.dart';
import '../../../../core/widgets/app_repeat_choices.dart';
import '../../../../core/widgets/app_schedule_day_card.dart';
import '../../../../core/widgets/app_date_picker.dart';
import '../../../../core/time/profile_timezone.dart';
import '../../domain/planner.dart';

class PlannerPlanPreviewDialog extends StatelessWidget {
  const PlannerPlanPreviewDialog({super.key, required this.plan});

  final PlannerActionPlan plan;

  @override
  Widget build(BuildContext context) {
    final revision = plan.pendingRevision!;
    final task = revision.targetTaskDraft;
    final manual =
        task != null &&
        revision.taskBlocks.isEmpty &&
        revision.unscheduledMinutes == 0 &&
        task.estimatedMinutes == null &&
        task.preferredSessionMinutes == null;
    DateTime local(DateTime instant) =>
        profileDateTimeAt(instant: instant, timezoneName: revision.timezone);
    return AppEditorDialog(
      title: 'Review plan preview',
      icon: AppIcons.eventNoteOutlined,
      secondary: TextButton(
        onPressed: () => Navigator.pop(context, false),
        child: const Text('Keep as draft'),
      ),
      primary: FilledButton(
        key: const ValueKey('planner-confirm-plan'),
        onPressed: () => Navigator.pop(context, true),
        child: Text(manual ? 'Save task' : 'Confirm plan'),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            revision.targetTitle,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: AppSpacing.xs),
          if (manual && task.deadlineAt != null)
            Text('${_dueLabel(local(task.deadlineAt!))} · ${revision.timezone}')
          else if (!manual)
            Text(
              '${revision.plannedMinutes} min placed · '
              '${revision.unscheduledMinutes} min unplaced',
            ),
          if (revision.timingPreference.usedLearnedPattern) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              revision.timingPreference.fellBackToSetup
                  ? 'Learned timing considered · Setup fallback · '
                        '${revision.timingPreference.evidenceCount} rated sessions'
                  : 'Learned timing applied · '
                        '${revision.timingPreference.evidenceCount} rated sessions',
              key: const Key('planner-learned-timing-applied'),
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ] else if (revision.timingPreference.warning != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Personal pattern unavailable · Setup timing used',
              key: const Key('planner-learned-timing-fallback'),
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.error,
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          if (revision.taskBlocks.isEmpty && revision.habitSlots.isEmpty)
            const Text('No time is reserved.'),
          for (final block in revision.taskBlocks)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(AppIcons.viewTimelineOutlined),
              title: Text('${block.plannedMinutes} min'),
              subtitle: Text(
                block.recoveryMinutes > 0
                    ? '${DateFormat.yMMMd().add_Hm().format(local(block.startsAt))} · '
                          '${block.plannedMinutes} min focus + ${block.recoveryMinutes} min recovery · '
                          'reserved until ${DateFormat.Hm().format(local(block.reservedEndsAt))}'
                    : DateFormat.yMMMd().add_Hm().format(local(block.startsAt)),
              ),
            ),
          for (final slot in revision.habitSlots)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(AppIcons.repeatOutlined),
              title: Text(
                '${_weekdayLabel(slot.weekday)} · ${slot.durationMinutes} min',
              ),
              subtitle: Text(
                '${slot.startsAt.substring(0, 5)}–${slot.endsAt.substring(0, 5)} every week',
              ),
            ),
          if (revision.unscheduledMinutes > 0) ...[
            const SizedBox(height: AppSpacing.sm),
            const Text(
              'Unplaced minutes stay explicit. Planner will not extend the deadline or overlap another reservation.',
            ),
          ],
        ],
      ),
    );
  }
}

String _dueLabel(DateTime day) {
  final date = DateFormat.yMMMd().format(day);
  return day.hour == 23 && day.minute == 59
      ? 'Due $date · End of day'
      : 'Due $date · ${DateFormat.Hm().format(day)}';
}

class _ManualDeadline extends StatelessWidget {
  const _ManualDeadline({
    required this.date,
    required this.timezone,
    required this.onChanged,
    required this.onError,
  });

  final DateTime? date;
  final String timezone;
  final ValueChanged<DateTime?> onChanged;
  final ValueChanged<String> onError;

  static const _end = TimeOfDay(hour: 23, minute: 59);

  void _resolve(DateTime day, TimeOfDay time) {
    try {
      onChanged(
        profileDateTimeFromComponents(
          year: day.year,
          month: day.month,
          day: day.day,
          hour: time.hour,
          minute: time.minute,
          timezoneName: timezone,
        ),
      );
    } on ProfileTimezoneException {
      onError('Clock change. Choose another time.');
    }
  }

  Future<void> _day(BuildContext context) async {
    final now = profileDateTimeAt(
      instant: DateTime.now(),
      timezoneName: timezone,
    );
    final today = DateTime(now.year, now.month, now.day);
    final chosen = await showAppDatePicker(
      context: context,
      helpText: 'Due date',
      initialDate: date ?? today,
      currentDate: today,
      firstDate: today,
      lastDate: DateTime(now.year, now.month, now.day + 365),
    );
    if (!context.mounted || chosen == null) return;
    _resolve(chosen, date == null ? _end : TimeOfDay.fromDateTime(date!));
  }

  Future<void> _time(BuildContext context) async {
    final current = date!;
    final value = TimeOfDay.fromDateTime(current);
    final chosen = await showTimePicker(
      context: context,
      helpText: 'Due time',
      initialTime: value == _end ? const TimeOfDay(hour: 17, minute: 0) : value,
    );
    if (context.mounted && chosen != null) _resolve(current, chosen);
  }

  @override
  Widget build(BuildContext context) {
    final day = date;
    final end = day != null && TimeOfDay.fromDateTime(day) == _end;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 4,
          children: [
            TextButton.icon(
              key: const ValueKey('planner-manual-date'),
              onPressed: () => _day(context),
              icon: const Icon(AppIcons.calendarTodayOutlined, size: 18),
              label: Text(
                day == null ? 'Add date' : DateFormat.yMMMd().format(day),
              ),
            ),
            if (day != null) ...[
              TextButton.icon(
                key: const ValueKey('planner-manual-time'),
                onPressed: () => _time(context),
                icon: const Icon(AppIcons.schedule, size: 18),
                label: Text(end ? 'Add time' : DateFormat.Hm().format(day)),
              ),
              if (!end)
                IconButton(
                  tooltip: 'Remove time',
                  onPressed: () => _resolve(day, _end),
                  icon: const Icon(AppIcons.close, size: 18),
                ),
              IconButton(
                tooltip: 'Remove date',
                onPressed: () => onChanged(null),
                icon: const Icon(AppIcons.deleteOutline, size: 18),
              ),
            ],
          ],
        ),
        if (day != null)
          Padding(
            padding: const EdgeInsets.only(left: 12, bottom: 8),
            child: Text(
              end ? 'Due by 23:59 · $timezone' : 'Due · $timezone',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: context.visualTokens.textSecondary,
              ),
            ),
          ),
      ],
    );
  }
}

class PlannerTaskDialog extends StatefulWidget {
  const PlannerTaskDialog({
    super.key,
    required this.initial,
    required this.timezone,
  });

  final PlannerTaskDraft? initial;
  final String timezone;

  @override
  State<PlannerTaskDialog> createState() => _TaskDialogState();
}

class _TaskDialogState extends State<PlannerTaskDialog> {
  late final TextEditingController _title;
  late final TextEditingController _description;
  late final TextEditingController _duration;
  late final TextEditingController _session;
  late String _priority;
  late bool _schedule;
  bool _planning = false;
  late bool _useStudyRhythm;
  DateTime? _deadline;
  DateTime? _manual;
  String? _error;

  @override
  void initState() {
    super.initState();
    final initial = widget.initial;
    _title = TextEditingController(text: initial?.title);
    _description = TextEditingController(text: initial?.description);
    _duration = TextEditingController(
      text: initial?.estimatedMinutes?.toString(),
    );
    _session = TextEditingController(
      text: initial?.preferredSessionMinutes?.toString(),
    );
    _priority = initial?.priority ?? 'medium';
    _deadline = initial?.deadlineAt == null
        ? null
        : profileDateTimeAt(
            instant: initial!.deadlineAt!,
            timezoneName: widget.timezone,
          );
    _schedule =
        initial?.estimatedMinutes != null ||
        initial?.preferredSessionMinutes != null;
    if (!_schedule) _manual = _deadline;
    _useStudyRhythm = initial?.useStudyRhythm ?? false;
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _duration.dispose();
    _session.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PopScope<PlannerTaskDraft>(
    canPop: !_planning,
    onPopInvokedWithResult: (popped, _) {
      if (!popped && _planning) _showPlanning(false);
    },
    child: AppEditorDialog(
      title: _planning
          ? 'Plan time'
          : widget.initial?.targetId == null
          ? 'Add task'
          : 'Plan task',
      icon: _planning ? AppIcons.schedule : AppIcons.taskAltOutlined,
      iconColor: scheduleAccent(context, AppCategory.task),
      progress: _schedule
          ? AppEditorProgress(step: _planning ? 1 : 0, count: 2)
          : null,
      error: _error,
      secondary: TextButton(
        onPressed: _planning
            ? () => _showPlanning(false)
            : () => Navigator.pop(context),
        child: Text(_planning ? 'Back' : 'Cancel'),
      ),
      primary: FilledButton(
        key: ValueKey(
          _schedule && !_planning
              ? 'planner-task-next'
              : 'planner-task-preview',
        ),
        onPressed: _submit,
        child: Text(
          _planning
              ? 'Preview plan'
              : _schedule
              ? 'Continue'
              : 'Review task',
        ),
      ),
      child: AppEditorStep(
        step: _planning,
        child: _planning ? _timing(context) : _basics(context),
      ),
    ),
  );

  void _showPlanning(bool active) {
    FocusScope.of(context).unfocus();
    setState(() {
      _error = null;
      _planning = active;
    });
  }

  Widget _basics(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      TextField(
        key: const ValueKey('planner-task-title'),
        controller: _title,
        onChanged: (_) {
          if (_error != null) setState(() => _error = null);
        },
        textInputAction: TextInputAction.next,
        maxLength: 160,
        decoration: const InputDecoration(
          labelText: 'Title *',
          counterText: '',
        ),
      ),
      if (!_schedule)
        _ManualDeadline(
          date: _manual,
          timezone: widget.timezone,
          onChanged: (value) => setState(() {
            _manual = value;
            _error = null;
          }),
          onError: (value) => setState(() => _error = value),
        ),
      AppOptionalTextField(
        fieldKey: const ValueKey('planner-task-description'),
        controller: _description,
        label: 'Description',
        maxLength: 2000,
        maxLines: 3,
      ),
      const SizedBox(height: AppSpacing.xs),
      DropdownButtonFormField<String>(
        key: const ValueKey('planner-task-priority'),
        initialValue: _priority,
        isExpanded: true,
        itemHeight: null,
        decoration: const InputDecoration(labelText: 'Priority'),
        items: const [
          DropdownMenuItem(value: 'low', child: Text('Low')),
          DropdownMenuItem(value: 'medium', child: Text('Medium')),
          DropdownMenuItem(value: 'high', child: Text('High')),
          DropdownMenuItem(value: 'critical', child: Text('Critical')),
        ],
        onChanged: (value) => setState(() => _priority = value!),
      ),
      const SizedBox(height: AppSpacing.md),
      const Divider(height: 1),
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        key: const ValueKey('planner-task-schedule'),
        value: _schedule,
        onChanged: (value) => setState(() {
          _error = null;
          _schedule = value;
          if (value && _manual != null) _deadline = _manual;
          if (!value) _useStudyRhythm = false;
        }),
        title: const Text('Plan for me'),
        subtitle: _schedule
            ? const Text('Preview before reserving time')
            : null,
      ),
    ],
  );

  Widget _timing(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(_title.text.trim(), style: Theme.of(context).textTheme.titleMedium),
      const SizedBox(height: AppSpacing.md),
      _DurationPair(
        total: TextField(
          textInputAction: TextInputAction.next,
          key: const ValueKey('planner-task-duration'),
          controller: _duration,
          onChanged: (_) {
            if (_error != null) setState(() => _error = null);
          },
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(labelText: 'Total minutes *'),
        ),
        session: TextField(
          key: const ValueKey('planner-task-session'),
          controller: _session,
          onChanged: (_) {
            if (_error != null) setState(() => _error = null);
          },
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(labelText: 'Session (min) *'),
        ),
      ),
      const SizedBox(height: AppSpacing.sm),
      ListTile(
        contentPadding: EdgeInsets.zero,
        title: const Text('Exact deadline *'),
        subtitle: Text(
          _deadline == null
              ? 'Choose date and time · ${widget.timezone}'
              : '${DateFormat.yMMMd().add_Hm().format(_deadline!)} · ${widget.timezone}',
        ),
        trailing: const Icon(AppIcons.editCalendarOutlined),
        onTap: _pickDeadline,
      ),
      const Divider(height: 1),
      SwitchListTile.adaptive(
        key: const ValueKey('planner-task-study-rhythm'),
        contentPadding: EdgeInsets.zero,
        value: _useStudyRhythm,
        onChanged: (value) {
          setState(() => _useStudyRhythm = value);
        },
        title: const Text('Use study rhythm'),
        subtitle: const Text('Focus and recovery from Settings'),
      ),
      const SizedBox(height: AppSpacing.sm),
    ],
  );

  Future<void> _pickDeadline() async {
    final now = profileDateTimeAt(
      instant: DateTime.now(),
      timezoneName: widget.timezone,
    );
    final today = DateTime(now.year, now.month, now.day);
    final current = _deadline;
    final initialDay = current == null
        ? DateTime(now.year, now.month, now.day + 1)
        : DateTime(current.year, current.month, current.day);
    final day = await showAppDatePicker(
      context: context,
      helpText: 'Deadline date',
      currentDate: today,
      firstDate: initialDay.isBefore(today) ? initialDay : today,
      lastDate: DateTime(now.year + 1, now.month, now.day),
      initialDate: initialDay,
    );
    if (!mounted || day == null) return;
    final selectedTime = await showTimePicker(
      context: context,
      helpText: 'Deadline time',
      initialTime: _deadline == null
          ? const TimeOfDay(hour: 17, minute: 0)
          : TimeOfDay.fromDateTime(_deadline!),
    );
    if (!mounted || selectedTime == null) return;
    try {
      final deadline = profileDateTimeFromComponents(
        year: day.year,
        month: day.month,
        day: day.day,
        hour: selectedTime.hour,
        minute: selectedTime.minute,
        timezoneName: widget.timezone,
      );
      setState(() {
        _deadline = deadline;
        _error = null;
      });
    } on ProfileTimezoneException {
      setState(
        () => _error =
            'This time is skipped or repeated by a clock change. Choose another time.',
      );
    }
  }

  void _submit() {
    final title = _title.text.trim();
    final duration = _schedule ? int.tryParse(_duration.text.trim()) : null;
    final session = _schedule ? int.tryParse(_session.text.trim()) : null;
    if (title.isEmpty) {
      setState(() => _error = 'Enter a Task title.');
      return;
    }
    if (_schedule && !_planning) {
      _showPlanning(true);
      return;
    }
    if (_schedule &&
        (duration == null ||
            duration < 5 ||
            duration > 480 ||
            session == null ||
            session < 5 ||
            session > 240 ||
            session % 5 != 0 ||
            _deadline == null ||
            !_deadline!.isAfter(DateTime.now()))) {
      setState(() {
        _error = duration == null || duration < 5 || duration > 480
            ? 'Enter 5–480 total minutes.'
            : session == null ||
                  session < 5 ||
                  session > 240 ||
                  session % 5 != 0
            ? 'Use 5–240 minutes per session in five-minute steps.'
            : 'Choose a future deadline.';
      });
      return;
    }
    Navigator.pop(
      context,
      PlannerTaskDraft(
        title: title,
        description: _description.text.trim().isEmpty
            ? null
            : _description.text.trim(),
        priority: _priority,
        estimatedMinutes: duration,
        deadlineAt: _schedule ? _deadline : _manual,
        preferredSessionMinutes: session,
        useStudyRhythm: _schedule && _useStudyRhythm,
        targetId: widget.initial?.targetId,
        expectedUpdatedAt: widget.initial?.expectedUpdatedAt,
      ),
    );
  }
}

class PlannerHabitDialog extends StatefulWidget {
  const PlannerHabitDialog({
    super.key,
    required this.initial,
    this.definitionReadOnly = false,
  }) : assert(!definitionReadOnly || initial != null);

  final PlannerHabitDraft? initial;
  final bool definitionReadOnly;

  @override
  State<PlannerHabitDialog> createState() => _HabitDialogState();
}

class _HabitDialogState extends State<PlannerHabitDialog> {
  late final TextEditingController _title;
  late final TextEditingController _description;
  late final TextEditingController _duration;
  String? _cadence;
  Set<int> _weekdays = {};
  int _weeklyTarget = 3;
  String? _error;

  bool get _durationOptional => widget.initial?.targetId == null;
  bool get _withoutPlan => _durationOptional && _duration.text.trim().isEmpty;

  @override
  void initState() {
    super.initState();
    final initial = widget.initial;
    _title = TextEditingController(text: initial?.title);
    _description = TextEditingController(text: initial?.description);
    _duration = TextEditingController(
      text: initial?.durationMinutes?.toString(),
    );
    _cadence = initial?.cadenceKind;
    _weekdays = initial?.scheduledWeekdays.toSet() ?? {};
    _weeklyTarget = initial?.weeklyTarget ?? 3;
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _duration.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AppEditorDialog(
    title: widget.initial?.targetId == null ? 'Add habit' : 'Plan habit',
    icon: AppIcons.repeatOutlined,
    iconColor: scheduleAccent(context, AppCategory.habit),
    error: _error,
    secondary: TextButton(
      onPressed: () => Navigator.pop(context),
      child: const Text('Cancel'),
    ),
    primary: FilledButton(
      key: const ValueKey('planner-habit-preview'),
      onPressed: _submit,
      child: Text(_withoutPlan ? 'Save habit' : 'Preview plan'),
    ),

    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.definitionReadOnly) ...[
          const Text(
            'Managed in Setup',
            key: ValueKey('planner-habit-managed-in-setup'),
          ),
          const SizedBox(height: AppSpacing.xs),
          const Text(
            'Title, description, and cadence stay managed in Settings. You can change the duration used for this preview.',
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
        if (widget.definitionReadOnly) ...[
          _ReadOnlyHabitDefinition(
            title: widget.initial!.title,
            description: widget.initial!.description,
            cadence: _habitCadenceLabel(widget.initial!),
          ),
        ] else ...[
          TextField(
            key: const ValueKey('planner-habit-title'),
            controller: _title,
            onChanged: (_) {
              if (_error != null) setState(() => _error = null);
            },
            textInputAction: TextInputAction.next,
            maxLength: 160,
            decoration: const InputDecoration(
              labelText: 'Title *',
              counterText: '',
            ),
          ),
          AppOptionalTextField(
            fieldKey: const ValueKey('planner-habit-description'),
            controller: _description,
            label: 'Description',
            maxLength: 2000,
            maxLines: 3,
          ),
          const SizedBox(height: AppSpacing.xs),
          AppRepeatChoices(
            groupKey: const ValueKey('planner-habit-cadence'),
            keyPrefix: 'planner-habit-cadence',
            value: _cadence,
            onChanged: (value) => setState(() {
              _cadence = value;
              _error = null;
            }),
            days: _weekdays,
            onDayChanged: (day) => setState(() {
              if (!_weekdays.remove(day)) _weekdays.add(day);
              _error = null;
            }),
          ),
        ],
        if (!widget.definitionReadOnly && _cadence == 'weekly_target') ...[
          const SizedBox(height: AppSpacing.md),
          DropdownButtonFormField<int>(
            initialValue: _weeklyTarget,
            isExpanded: true,
            itemHeight: null,
            decoration: const InputDecoration(labelText: 'Times per week'),
            items: [
              for (var value = 1; value <= 7; value++)
                DropdownMenuItem(value: value, child: Text('$value')),
            ],
            onChanged: (value) => setState(() => _weeklyTarget = value!),
          ),
        ],
        const SizedBox(height: AppSpacing.md),
        TextField(
          key: const ValueKey('planner-habit-duration'),
          controller: _duration,
          keyboardType: TextInputType.number,
          onChanged: (_) => setState(() => _error = null),
          decoration: InputDecoration(
            prefixIcon: const Icon(AppIcons.schedule),
            labelText: _durationOptional
                ? 'Minutes (optional)'
                : 'Minutes per occurrence *',
          ),
        ),
        if (!_withoutPlan) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Checks the next four weeks. Later conflicts appear in Needs attention.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ],
    ),
  );
  void _submit() {
    final initial = widget.initial;
    final title = widget.definitionReadOnly
        ? initial!.title
        : _title.text.trim();
    final duration = int.tryParse(_duration.text.trim());
    if (title.isEmpty || _cadence == null) {
      setState(
        () => _error = title.isEmpty
            ? 'Enter a title.'
            : 'Choose how often to repeat.',
      );
      return;
    }
    if (_cadence == 'weekdays' && _weekdays.isEmpty) {
      setState(() => _error = 'Choose at least one weekday.');
      return;
    }
    if (!_withoutPlan &&
        (duration == null ||
            duration < 5 ||
            duration > 240 ||
            duration % 5 != 0)) {
      setState(() => _error = 'Choose 5–240 minutes in five-minute steps.');
      return;
    }
    Navigator.pop(
      context,
      PlannerHabitDraft(
        title: title,
        description: widget.definitionReadOnly
            ? initial!.description
            : (_description.text.trim().isEmpty
                  ? null
                  : _description.text.trim()),
        cadenceKind: widget.definitionReadOnly
            ? initial!.cadenceKind
            : _cadence!,
        scheduledWeekdays: widget.definitionReadOnly
            ? initial!.scheduledWeekdays
            : (_cadence == 'weekdays'
                  ? (_weekdays.toList()..sort())
                  : const []),
        weeklyTarget: widget.definitionReadOnly
            ? initial!.weeklyTarget
            : (_cadence == 'weekly_target' ? _weeklyTarget : 1),
        durationMinutes: duration,
        targetId: widget.initial?.targetId,
        expectedUpdatedAt: widget.initial?.expectedUpdatedAt,
      ),
    );
  }
}

class _ReadOnlyHabitDefinition extends StatelessWidget {
  const _ReadOnlyHabitDefinition({
    required this.title,
    required this.description,
    required this.cadence,
  });

  final String title;
  final String? description;
  final String cadence;

  @override
  Widget build(BuildContext context) => Semantics(
    key: const ValueKey('planner-habit-read-only-definition'),
    container: true,
    label: _habitDefinitionSemanticsLabel(
      title: title,
      description: description,
      cadence: cadence,
    ),
    readOnly: true,
    child: ExcludeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Title', style: Theme.of(context).textTheme.labelLarge),
          Text(title),
          const SizedBox(height: AppSpacing.sm),
          Text('Description', style: Theme.of(context).textTheme.labelLarge),
          Text(description ?? 'None'),
          const SizedBox(height: AppSpacing.sm),
          Text('Cadence', style: Theme.of(context).textTheme.labelLarge),
          Text(cadence),
          const SizedBox(height: AppSpacing.sm),
        ],
      ),
    ),
  );
}

String _habitDefinitionSemanticsLabel({
  required String title,
  required String? description,
  required String cadence,
}) {
  final spokenDescription = (description ?? 'none').replaceFirst(
    RegExp(r'[.!?;:]+$'),
    '',
  );
  return 'Habit definition: title $title; description $spokenDescription; '
      'cadence $cadence.';
}

String _habitCadenceLabel(PlannerHabitDraft habit) =>
    switch (habit.cadenceKind) {
      'daily' => 'Daily',
      'weekdays' => habit.scheduledWeekdays.map(_weekdayLabel).join(', '),
      _ => '${habit.weeklyTarget} times per week',
    };

class _DurationPair extends StatelessWidget {
  const _DurationPair({required this.total, required this.session});
  final Widget total;
  final Widget session;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, bounds) {
      final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
      if (bounds.maxWidth < 308 * scale) {
        return Column(
          children: [
            total,
            const SizedBox(height: AppSpacing.sm),
            session,
          ],
        );
      }
      return Row(
        children: [
          Expanded(child: total),
          const SizedBox(width: AppSpacing.sm),
          Expanded(child: session),
        ],
      );
    },
  );
}

class _TimeChoice extends StatelessWidget {
  const _TimeChoice({
    required this.label,
    required this.value,
    required this.onTap,
  });
  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(AppRadii.md),
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 50),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
        child: Row(
          children: [
            Expanded(
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: AppSpacing.md,
                runSpacing: AppSpacing.xs,
                children: [
                  Text(label, style: Theme.of(context).textTheme.titleSmall),
                  Text(
                    value,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: context.visualTokens.textSecondary,
                    ),
                  ),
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

PlannerCommitmentDraft commitmentEditorDraft(PlannerCommitment commitment) =>
    PlannerCommitmentDraft(
      title: commitment.title,
      location: commitment.location,
      recurrence: commitment.recurrence,
      startsAt: commitment.startsAt,
      endsAt: commitment.endsAt,
      weekday: commitment.weekday,
      localStartsAt: commitment.localStartsAt,
      localEndsAt: commitment.localEndsAt,
    );

class _CommitmentDetails extends StatelessWidget {
  const _CommitmentDetails({required this.draft, required this.timezone});

  final PlannerCommitmentDraft draft;
  final String timezone;

  String _when(BuildContext context) {
    if (draft.recurrence == 'weekly') {
      return 'Every ${_weekdayLabel(draft.weekday!)} · '
          '${_parseTime(draft.localStartsAt)!.format(context)} – ${_parseTime(draft.localEndsAt)!.format(context)}';
    }
    final start = profileDateTimeAt(
      instant: draft.startsAt!,
      timezoneName: timezone,
    );
    final end = profileDateTimeAt(
      instant: draft.endsAt!,
      timezoneName: timezone,
    );
    final date = DateFormat.yMMMd().add_Hm();
    final until = DateUtils.isSameDay(start, end) ? DateFormat.Hm() : date;
    return '${date.format(start)} – ${until.format(end)}';
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          header: true,
          child: Text(draft.title, style: text.titleLarge),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(_when(context), style: text.bodyMedium),
        if (draft.location != null) Text(draft.location!),
        Text(
          timezone,
          style: text.bodySmall?.copyWith(
            color: context.visualTokens.textSecondary,
          ),
        ),
      ],
    );
  }
}

class PlannerCommitmentActions extends StatelessWidget {
  const PlannerCommitmentActions({
    required this.commitment,
    required this.timezone,
    super.key,
  });

  final PlannerCommitment commitment;
  final String timezone;

  @override
  Widget build(BuildContext context) => _PlannerActionSheet(
    title: _CommitmentDetails(
      draft: commitmentEditorDraft(commitment),
      timezone: timezone,
    ),
    children: [
      _PlannerAction(
        icon: AppIcons.editOutlined,
        label: 'Edit commitment',
        result: 'edit',
      ),
      const Divider(height: 1),
      _PlannerAction(
        icon: AppIcons.archiveOutlined,
        label: 'Archive commitment',
        hint:
            'Frees this time. Previous slots won’t be restored automatically.',
        result: 'archive',
      ),
    ],
  );
}

class PlannerPlanActions extends StatelessWidget {
  const PlannerPlanActions({required this.plan, super.key});
  final PlannerActionPlan plan;

  @override
  Widget build(BuildContext context) {
    final task = plan.targetKind == 'task';
    return _PlannerActionSheet(
      title: Semantics(
        header: true,
        child: Text(
          plan.activeRevision?.targetTitle ??
              plan.pendingRevision?.targetTitle ??
              'Action plan',
          style: Theme.of(context).textTheme.titleLarge,
        ),
      ),
      children: [
        if (plan.activeRevision != null) ...[
          FilledButton.tonalIcon(
            onPressed: () => Navigator.pop(context, 'start'),
            icon: Icon(task ? AppIcons.playArrow : AppIcons.checkCircleOutline),
            label: Text(task ? 'Start focus' : 'Log habit outcome'),
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
        _PlannerAction(
          key: const ValueKey('planner-cancel-reservations'),
          icon: AppIcons.eventBusyOutlined,
          label: 'Cancel reservations',
          hint: task
              ? 'Free future slots and keep the task.'
              : 'Free future slots and keep the habit.',
          result: 'release',
        ),
        const Divider(height: 1),
        _PlannerAction(
          icon: task ? AppIcons.deleteOutline : AppIcons.tuneOutlined,
          label: task ? 'Remove task' : 'Manage / remove habit',
          hint: 'History is kept.',
          result: 'remove',
          destructive: task,
        ),
      ],
    );
  }
}

class _PlannerActionSheet extends StatelessWidget {
  const _PlannerActionSheet({required this.title, required this.children});
  final Widget title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.md,
        AppSpacing.md,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
            child: title,
          ),
          const SizedBox(height: AppSpacing.md),
          ...children,
        ],
      ),
    ),
  );
}

class _PlannerAction extends StatelessWidget {
  const _PlannerAction({
    required this.icon,
    required this.label,
    required this.result,
    this.hint,
    this.destructive = false,
    super.key,
  });
  final IconData icon;
  final String label;
  final String result;
  final String? hint;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final tint = destructive ? context.visualTokens.danger : null;
    return ListTile(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.md),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
      leading: AppMenuIcon(icon, color: tint),
      title: Text(label, style: text.titleMedium?.copyWith(color: tint)),
      subtitle: hint == null
          ? null
          : Text(
              hint!,
              style: text.bodySmall?.copyWith(
                color: context.visualTokens.textSecondary,
              ),
            ),
      trailing: result == 'archive' ? null : const AppMenuIcon.end(),
      onTap: () => Navigator.pop(context, result),
    );
  }
}

class PlannerCommitmentReview extends StatelessWidget {
  const PlannerCommitmentReview({
    required this.draft,
    required this.timezone,
    required this.conflicts,
    super.key,
  });

  final PlannerCommitmentDraft draft;
  final String timezone;
  final List<String> conflicts;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return AppEditorDialog(
      title: 'Save fixed commitment?',
      icon: AppIcons.eventOutlined,
      iconColor: scheduleAccent(context, AppCategory.fixedCommitment),
      secondary: TextButton(
        onPressed: () => Navigator.pop(context, false),
        child: const Text('Back'),
      ),
      primary: FilledButton(
        key: const ValueKey('planner-confirm-commitment'),
        onPressed: () => Navigator.pop(context, true),
        child: const Text('Save commitment'),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _CommitmentDetails(draft: draft, timezone: timezone),

          const Divider(height: AppSpacing.xl),
          if (conflicts.isEmpty)
            const Text('No visible confirmed plan overlaps this time.')
          else ...[
            Text(
              'Visible plans that need attention:',
              style: text.titleSmall?.copyWith(
                color: context.visualTokens.attention,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            for (final title in conflicts) Text('• $title'),
          ],
          const SizedBox(height: AppSpacing.sm),
          const Text(
            'This blocks your time. Existing plans won’t move automatically.',
          ),
        ],
      ),
    );
  }
}

class PlannerCommitmentDialog extends StatefulWidget {
  const PlannerCommitmentDialog({
    super.key,
    required this.initial,
    required this.timezone,
    this.editingExisting = false,
    this.onUntimed,
  });

  final bool editingExisting;
  final ValueChanged<PlannerTaskDraft>? onUntimed;
  final PlannerCommitmentDraft? initial;
  final String timezone;

  @override
  State<PlannerCommitmentDialog> createState() => _CommitmentDialogState();
}

class _CommitmentDialogState extends State<PlannerCommitmentDialog> {
  late final TextEditingController _title;
  late final TextEditingController _location;
  String? _recurrence;
  bool _untimed = false;
  DateTime? _manual;
  DateTime? _startsAt;
  DateTime? _endsAt;
  int? _weekday;
  TimeOfDay? _weeklyStart;
  TimeOfDay? _weeklyEnd;
  String? _error;

  @override
  void initState() {
    super.initState();
    final initial = widget.initial;
    _title = TextEditingController(text: initial?.title);
    _location = TextEditingController(text: initial?.location);
    _recurrence = initial?.recurrence ?? 'one_off';
    _startsAt = initial?.startsAt == null
        ? null
        : profileDateTimeAt(
            instant: initial!.startsAt!,
            timezoneName: widget.timezone,
          );
    _endsAt = initial?.endsAt == null
        ? null
        : profileDateTimeAt(
            instant: initial!.endsAt!,
            timezoneName: widget.timezone,
          );
    _weekday = initial?.weekday;
    _weeklyStart = _parseTime(initial?.localStartsAt);
    _weeklyEnd = _parseTime(initial?.localEndsAt);
  }

  @override
  void dispose() {
    _title.dispose();
    _location.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AppEditorDialog(
    title: widget.editingExisting
        ? 'Edit fixed commitment'
        : 'Add fixed commitment',
    icon: AppIcons.eventOutlined,
    iconColor: scheduleAccent(context, AppCategory.fixedCommitment),
    error: _error,
    secondary: TextButton(
      onPressed: () => Navigator.pop(context),
      child: const Text('Cancel'),
    ),
    primary: FilledButton(
      key: const ValueKey('planner-commitment-review'),
      onPressed: _submit,
      child: Text(
        widget.editingExisting
            ? 'Save changes'
            : _untimed
            ? 'Review as task'
            : 'Review commitment',
      ),
    ),

    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          key: const ValueKey('planner-commitment-title'),
          controller: _title,
          onChanged: (_) {
            if (_error != null) setState(() => _error = null);
          },
          textInputAction: TextInputAction.next,
          maxLength: 160,
          decoration: const InputDecoration(
            labelText: 'Title *',
            counterText: '',
          ),
        ),
        AppOptionalTextField(
          label: 'Location',
          controller: _location,
          maxLength: 300,
        ),
        const SizedBox(height: AppSpacing.xs),
        if (widget.onUntimed != null && !widget.editingExisting)
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            key: const ValueKey('planner-untimed'),
            title: const Text('No fixed time'),
            subtitle: _untimed ? const Text('Save as a task') : null,
            value: _untimed,
            onChanged: (v) => setState(() {
              _untimed = v;
              _error = null;
            }),
          ),
        if (_untimed)
          _ManualDeadline(
            date: _manual,
            timezone: widget.timezone,
            onChanged: (value) => setState(() {
              _manual = value;
              _error = null;
            }),
            onError: (value) => setState(() => _error = value),
          )
        else ...[
          const SizedBox(height: AppSpacing.sm),
          LayoutBuilder(
            builder: (context, bounds) {
              final stack =
                  bounds.maxWidth <
                  252 * MediaQuery.textScalerOf(context).scale(14) / 14;
              return SegmentedButton<String>(
                direction: stack ? Axis.vertical : Axis.horizontal,
                expandedInsets: stack ? null : EdgeInsets.zero,
                emptySelectionAllowed: _recurrence == null,
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(
                    value: 'one_off',
                    label: Text('One time'),
                    icon: Icon(AppIcons.eventOutlined, size: 18),
                  ),
                  ButtonSegment(
                    value: 'weekly',
                    label: Text('Every week'),
                    icon: Icon(AppIcons.repeatOutlined, size: 18),
                  ),
                ],
                selected: {if (_recurrence != null) _recurrence!},
                onSelectionChanged: (values) {
                  if (values.isEmpty) return;
                  setState(() {
                    _recurrence = values.single;
                    _error = null;
                  });
                },
              );
            },
          ),
          if (_recurrence == 'weekly') ...[
            const SizedBox(height: AppSpacing.md),
            DropdownButtonFormField<int>(
              initialValue: _weekday,
              isExpanded: true,
              itemHeight: null,
              decoration: const InputDecoration(labelText: 'Weekday *'),
              items: [
                for (var day = 1; day <= 7; day++)
                  DropdownMenuItem(value: day, child: Text(_weekdayLabel(day))),
              ],
              onChanged: (value) => setState(() {
                _weekday = value;
                _error = null;
              }),
            ),
          ],
          if (_recurrence != null) ...[
            const SizedBox(height: AppSpacing.md),
            for (final start in [true, false]) ...[
              if (!start) const Divider(height: 1),
              _TimeChoice(
                label: start ? 'Starts *' : 'Ends *',
                value: _timeLabel(context, start),
                onTap: () => _recurrence == 'weekly'
                    ? _pickWeekly(start: start)
                    : _pickOneOff(start: start),
              ),
            ],
            const SizedBox(height: AppSpacing.sm),
            Text(
              widget.timezone,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: context.visualTokens.textSecondary,
              ),
            ),
          ],
        ],
      ],
    ),
  );

  String _timeLabel(BuildContext context, bool start) {
    if (_recurrence == 'weekly') {
      return (start ? _weeklyStart : _weeklyEnd)?.format(context) ??
          'Choose time';
    }
    final value = start ? _startsAt : _endsAt;
    return value == null
        ? 'Choose date and time'
        : DateFormat.yMMMd().add_Hm().format(value);
  }

  Future<void> _pickOneOff({required bool start}) async {
    // Suggest an end near the selected start, even across midnight. This
    // moves only the picker cursor. Cancelling leaves the draft unchanged.
    final current = start ? _startsAt : _endsAt;
    final cursor =
        current ?? (start ? null : _startsAt?.add(const Duration(hours: 1)));
    final now = profileDateTimeAt(
      instant: DateTime.now(),
      timezoneName: widget.timezone,
    );
    final today = DateTime(now.year, now.month, now.day);
    final initialDay = cursor == null
        ? today
        : DateTime(cursor.year, cursor.month, cursor.day);
    final lastDay = DateTime(now.year + 1, now.month, now.day);
    final day = await showAppDatePicker(
      context: context,
      helpText: start ? 'Start date' : 'End date',
      firstDate: initialDay.isBefore(today) ? initialDay : today,
      lastDate: lastDay,
      initialDate: initialDay,
      currentDate: today,
    );
    if (!mounted || day == null) return;
    final value = await showTimePicker(
      context: context,
      helpText: start ? 'Start time' : 'End time',
      initialTime: cursor == null
          ? TimeOfDay(hour: start ? 9 : 10, minute: 0)
          : current == null && initialDay.isAfter(lastDay)
          ? const TimeOfDay(hour: 23, minute: 59)
          : TimeOfDay.fromDateTime(cursor),
    );
    if (!mounted || value == null) return;
    try {
      final instant = profileDateTimeFromComponents(
        year: day.year,
        month: day.month,
        day: day.day,
        hour: value.hour,
        minute: value.minute,
        timezoneName: widget.timezone,
      );
      setState(() {
        if (start) {
          _startsAt = instant;
        } else {
          _endsAt = instant;
        }
        _error = null;
      });
    } on ProfileTimezoneException {
      setState(
        () => _error =
            'This time is skipped or repeated by a clock change. Choose another time.',
      );
    }
  }

  Future<void> _pickWeekly({required bool start}) async {
    final from = _weeklyStart ?? const TimeOfDay(hour: 9, minute: 0);
    // A weekly commitment must end within the same weekday.
    final until = from.hour == 23
        ? const TimeOfDay(hour: 23, minute: 59)
        : from.replacing(hour: from.hour + 1);
    final value = await showTimePicker(
      context: context,
      helpText: start ? 'Start time' : 'End time',
      initialTime: start ? from : _weeklyEnd ?? until,
    );
    if (!mounted || value == null) return;
    setState(() {
      if (start) {
        _weeklyStart = value;
      } else {
        _weeklyEnd = value;
      }
      _error = null;
    });
  }

  void _submit() {
    final title = _title.text.trim();
    if (title.isEmpty || _recurrence == null) {
      setState(
        () => _error = title.isEmpty
            ? 'Enter a title.'
            : 'Choose One time or Every week.',
      );
      return;
    }
    if (_untimed && widget.onUntimed != null && !widget.editingExisting) {
      widget.onUntimed!(
        PlannerTaskDraft(
          title: title,
          description: _location.text.trim().isEmpty
              ? null
              : _location.text.trim(),
          priority: 'medium',
          estimatedMinutes: null,
          deadlineAt: _manual,
          preferredSessionMinutes: null,
        ),
      );
      Navigator.pop(context);
      return;
    }
    if (_recurrence == 'one_off' &&
        (_startsAt == null ||
            _endsAt == null ||
            !_endsAt!.isAfter(_startsAt!))) {
      setState(
        () => _error = _startsAt == null || _endsAt == null
            ? 'Choose a start and end time.'
            : 'Choose an end after the start.',
      );
      return;
    }
    if (_recurrence == 'weekly' &&
        (_weekday == null ||
            _weeklyStart == null ||
            _weeklyEnd == null ||
            _minuteOfDay(_weeklyEnd!) <= _minuteOfDay(_weeklyStart!))) {
      setState(
        () => _error = _weekday == null
            ? 'Choose a weekday.'
            : _weeklyStart == null || _weeklyEnd == null
            ? 'Choose a start and end time.'
            : 'Choose an end after the start.',
      );
      return;
    }
    Navigator.pop(
      context,
      PlannerCommitmentDraft(
        title: title,
        location: _location.text.trim().isEmpty ? null : _location.text.trim(),
        recurrence: _recurrence!,
        startsAt: _recurrence == 'one_off' ? _startsAt : null,
        endsAt: _recurrence == 'one_off' ? _endsAt : null,
        weekday: _recurrence == 'weekly' ? _weekday : null,
        localStartsAt: _recurrence == 'weekly'
            ? _timeString(_weeklyStart!)
            : null,
        localEndsAt: _recurrence == 'weekly' ? _timeString(_weeklyEnd!) : null,
      ),
    );
  }
}

String _weekdayLabel(int value) =>
    const ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'][value - 1];

int _minuteOfDay(TimeOfDay value) => value.hour * 60 + value.minute;

String _timeString(TimeOfDay value) =>
    '${value.hour.toString().padLeft(2, '0')}:'
    '${value.minute.toString().padLeft(2, '0')}:00';

TimeOfDay? _parseTime(String? value) {
  if (value == null) return null;
  final parts = value.split(':');
  return TimeOfDay(hour: int.parse(parts[0]), minute: int.parse(parts[1]));
}
