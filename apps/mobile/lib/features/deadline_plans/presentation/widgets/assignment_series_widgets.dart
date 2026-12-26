part of '../pages/deadline_plans_page.dart';

class _AssignmentSeriesEditorSheet extends StatefulWidget {
  const _AssignmentSeriesEditorSheet({
    required this.profileTimezone,
    required this.seriesId,
    required this.baseRevision,
    required this.existing,
    required this.retainedDraft,
    required this.accountDailyPreparationBudgetKnown,
    required this.accountDailyPreparationBudgetMinutes,
    required this.currentTime,
    required this.onOpenPlanner,
  });

  final String seriesId;
  final String profileTimezone;
  final int baseRevision;
  final AssignmentSeriesRevision? existing;
  final AssignmentSeriesProposalDraft? retainedDraft;
  final bool accountDailyPreparationBudgetKnown;
  final int? accountDailyPreparationBudgetMinutes;
  final DateTime? currentTime;
  final VoidCallback onOpenPlanner;

  @override
  State<_AssignmentSeriesEditorSheet> createState() =>
      _AssignmentSeriesEditorSheetState();
}

class _AssignmentSeriesEditorSheetState
    extends State<_AssignmentSeriesEditorSheet> {
  late final TextEditingController _titleController;
  late final TextEditingController _countController;
  late final TextEditingController _totalHoursController;
  late final TextEditingController _totalMinutesController;
  late final TextEditingController _dailyCapController;
  DateTime? _nextDeadline;
  int _step = 0;
  _StudySection? _section;
  String? _validation;
  final _validationKey = GlobalKey();
  late String _sessionInput;
  int get _sessionMinutes => int.tryParse(_sessionInput.trim()) ?? 0;
  int _bufferDays = 1;
  bool _useCalendarAvailability = false;

  DateTime get _now => widget.currentTime ?? DateTime.now();

  DateTime _profileLocal(DateTime instant) => profileDateTimeAt(
    instant: instant, timezoneName: widget.profileTimezone);

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    final retained = widget.retainedDraft;
    final futureOccurrences = (existing?.keptOccurrences
                .where((item) => item.deadlineAt.isAfter(_now)) ??
            const <AssignmentSeriesOccurrence>[])
        .toList();
    futureOccurrences.sort(
      (left, right) => left.deadlineAt.compareTo(right.deadlineAt),
    );
    final total =
        retained?.estimatedTotalMinutes ?? existing?.estimatedTotalMinutes;
    _titleController = TextEditingController(
      text: retained?.title ?? existing?.title ?? '',
    );
    _countController = TextEditingController(
      text:
          '${retained?.remainingOccurrences ?? (widget.baseRevision == 0 ? 12 : futureOccurrences.isEmpty ? 1 : futureOccurrences.length)}',
    );
    _totalHoursController = TextEditingController(
      text: total == null ? '' : '${total ~/ 60}',
    );
    _totalMinutesController = TextEditingController(
      text: total == null ? '' : '${total % 60}',
    );
    _dailyCapController = TextEditingController(
      text:
          '${retained?.maxDailyMinutes ?? existing?.maxDailyMinutes ?? defaultAssignmentDailyPreparationMinutes}',
    );
    _nextDeadline = retained?.nextDeadlineAt ??
        (futureOccurrences.isEmpty
            ? existing?.nextDeadlineAt.isAfter(_now) == true
                ? existing?.nextDeadlineAt
                : null
            : futureOccurrences.first.deadlineAt);
    _sessionInput = (retained?.preferredSessionMinutes ??
        existing?.preferredSessionMinutes ??
        50).toString();
    _bufferDays = retained?.bufferDays ?? existing?.bufferDays ?? 1;
    _useCalendarAvailability = retained?.useCalendarAvailability ??
        existing?.useCalendarAvailability ??
        false;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _countController.dispose();
    _totalHoursController.dispose();
    _totalMinutesController.dispose();
    _dailyCapController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final inset = MediaQuery.sizeOf(context).width < 400
        ? AppSpacing.md
        : AppSpacing.lg;
    return PopScope<AssignmentSeriesProposalDraft>(
      canPop: _step == 0,
      onPopInvokedWithResult: (popped, _) {
        if (!popped && _step > 0) _changeStep(_step - 1);
      },
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
              return AppEditorViewport(
                key: ValueKey(_step),
                pinFooter: constraints.maxHeight >= 245 * scale,
                footer: Column(
                  children: [
                    const Divider(height: 1),
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: inset, vertical: AppSpacing.sm),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (_step == 2) ...[
                            Text(
                              'Confirm the whole series to reserve time.',
                              textAlign: TextAlign.center,
                              style: theme.textTheme.bodySmall,
                            ),
                            const SizedBox(height: AppSpacing.xs),
                          ],
                          _navigation(context),
                        ],
                      ),
                    ),
                  ],
                ),
                child: Padding(
                  padding: EdgeInsets.only(left: inset, right: inset, bottom: AppSpacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _PreparationHeader(
                        closeLabel: 'Close assignment editor',
                        progress: AppEditorProgress(step: _step, count: 3),
                        title: Semantics(
                          key: const ValueKey('assignment-series-locked-kind'),
                          label: 'Assignment, type cannot be changed',
                          header: true,
                          child: Text(widget.baseRevision == 0
                              ? 'Add weekly assignments'
                              : 'Edit future assignments',
                            style: theme.textTheme.titleLarge,
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      AppEditorStep(
                        step: _step,
                        child: switch (_step) {
                          0 => _identityStep(context),
                          1 => _workStep(context),
                          _ => _preferencesStep(context),
                        },
                      ),
                      if (_validation != null) ...[
                        const SizedBox(height: AppSpacing.sm),
                        Semantics(
                          key: _validationKey,
                          liveRegion: true,
                          child: Text(_validation!,
                            style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.error),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _identityStep(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          key: const ValueKey('assignment-series-title'),
          controller: _titleController,
          onChanged: (_) => _clearValidation(),
          maxLength: 160,
          decoration: const InputDecoration(
            labelText: 'Shared assignment title',
            counterText: '',
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        ListTile(
          key: const ValueKey('assignment-series-next-deadline'),
          contentPadding: EdgeInsets.zero,
          leading: const AppMenuIcon(AppIcons.eventOutlined),
          trailing: const AppMenuIcon.end(),
          title: const Text('Next due date'),
          subtitle: Text(
            _nextDeadline == null
                ? 'Choose date and time'
                : DateFormat.yMMMd().add_Hm().format(
                    _profileLocal(_nextDeadline!),
                  ),
          ),
          onTap: _pickDeadline,
        ),
        const Divider(height: AppSpacing.md),
        Text(
          'Weekly at the same local time in ${widget.profileTimezone}, even when clocks change.',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: context.visualTokens.textSecondary,
          ),
        ),
      ],
    );
  }

  int get _minimumCount => widget.baseRevision == 0 ? 2 : 1;

  Widget _workStep(BuildContext context) {
    final count = int.tryParse(_countController.text.trim());
    final first = _nextDeadline == null ? null : _profileLocal(_nextDeadline!);
    final end =
        count == null || count < _minimumCount || count > 20 || first == null
        ? null
        : DateTime.utc(first.year, first.month, first.day + 7 * (count - 1));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          key: const ValueKey('assignment-series-count'),
          controller: _countController,
          keyboardType: TextInputType.number,
          onChanged: (_) => setState(() => _validation = null),
          decoration: InputDecoration(
            labelText: widget.baseRevision == 0
                ? 'Assignments (2–20)'
                : 'Remaining (1–20)',
          ),
        ),
        if (end != null) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Last due ${DateFormat.yMMMd().format(end)}',
            key: const ValueKey('assignment-series-end-summary'),
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: context.visualTokens.textSecondary,
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.lg),
        Text(
          'Study time per assignment',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: AppSpacing.sm),
        _DurationFields(
          prefix: 'assignment-series-estimate',
          onChanged: () => setState(() => _validation = null),
          hours: _totalHoursController,
          minutes: _totalMinutesController,
          label: 'Preparation estimate for each assignment',
        ),
        const SizedBox(height: AppSpacing.sm),
        _PreparationChoices(
          children: [
            for (final hours in const [1, 2, 5])
              ChoiceChip(
                key: ValueKey('assignment-series-estimate-${hours}h'),
                showCheckmark: false,
                label: SizedBox(
                  width: double.infinity,
                  child: Text('$hours h', textAlign: TextAlign.center),
                ),
                selected: _totalMinutes == hours * 60,
                onSelected: (_) => setState(() {
                  _validation = null;
                  _totalHoursController.text = '$hours';
                  _totalMinutesController.text = '0';
                }),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'Each assignment gets its own editable plan.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }

  void _toggle(_StudySection section) {
    FocusScope.of(context).unfocus();
    setState(() => _section = _section == section ? null : section);
  }

  Widget _preferencesStep(BuildContext context) {
    final theme = Theme.of(context);
    final detail = theme.textTheme.bodySmall?.copyWith(
      color: context.visualTokens.textSecondary,
    );
    final daily = int.tryParse(_dailyCapController.text.trim());
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          '${_countController.text.trim()} × ${_duration(_totalMinutes!)} · ${_titleController.text.trim()}',
          style: theme.textTheme.titleMedium,
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          widget.baseRevision == 0
              ? 'Editing the series later replaces individual changes to future assignments.'
              : 'Future edits will be replaced. Completed work is kept.',
          style: detail,
        ),
        const SizedBox(height: AppSpacing.md),
        _StudyOption(
          key: const ValueKey('series-rhythm'),
          section: _StudySection.rhythm,
          summary: _blockSummary(_sessionMinutes),
          expanded: _section == _StudySection.rhythm,
          onToggle: () => _toggle(_StudySection.rhythm),
          children: [
            _PreparationSessionPicker(
              input: _sessionInput,
              uniformChoices: true,
              onChanged: (value) => setState(() {
                _validation = null;
                _sessionInput = value;
              }),
            ),
          ],
        ),
        _StudyOption(
          key: const ValueKey('series-limits'),
          section: _StudySection.limits,
          summary: _limitsSummary(daily, _bufferDays, _sessionMinutes),
          expanded: _section == _StudySection.limits,
          onToggle: () => _toggle(_StudySection.limits),
          children: [
            TextField(
              key: const ValueKey('assignment-series-daily-cap'),
              controller: _dailyCapController,
              onChanged: (_) => _clearValidation(),
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Daily limit per assignment',
                suffixText: 'min',
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            DropdownButtonFormField<int>(
              isExpanded: true,
              itemHeight: null,
              initialValue: _bufferDays,
              decoration: const InputDecoration(labelText: 'Clear days before due date'),
              items: List.generate(
                8,
                (days) => DropdownMenuItem(
                  value: days,
                  child: Text('$days ${days == 1 ? 'clear day' : 'clear days'}'),
                ),
              ),
              onChanged: (value) {
                if (value != null) setState(() => _bufferDays = value);
              },
            ),
          ],
        ),
        const Divider(height: 1),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const AppMenuIcon(AppIcons.eventBusyOutlined),
          title: const Text('Calendar busy times'),
          subtitle: const Text('Read-only for all assignments'),
          trailing: const AppMenuIcon.end(icon: AppIcons.openInNewOutlined),
          onTap: () {
            Navigator.of(context).pop();
            widget.onOpenPlanner();
          },
        ),
        const Divider(height: 1),
        const SizedBox(height: AppSpacing.md),
        Text(
          !widget.accountDailyPreparationBudgetKnown
              ? 'Total budget unavailable. Your saved limit still applies.'
              : widget.accountDailyPreparationBudgetMinutes == null
              ? 'No daily limit across plans.'
              : 'Shared across all plans · ${_duration(widget.accountDailyPreparationBudgetMinutes!)} per day',
          style: detail,
        ),
      ],
    );
  }

  Widget _navigation(BuildContext context) {
    final primary = FilledButton(
      key: ValueKey(
        _step == 2
            ? 'assignment-series-create-preview'
            : 'assignment-series-next',
      ),
      onPressed: _step == 2 ? _submit : _next,
      child: Text(_step == 2 ? 'Create series preview' : 'Continue'),
    );
    final secondary = TextButton(
      onPressed: _step == 0
          ? () => Navigator.of(context).pop()
          : () => _changeStep(_step - 1),
      child: Text(_step == 0 ? 'Cancel' : 'Back'),
    );
    return AppEditorActions(primary: primary, secondary: secondary);
  }

  void _changeStep(int step) {
    FocusScope.of(context).unfocus();
    setState(() {
      _step = step;
      _section = null;
      _validation = null;
    });
  }

  void _next() {
    if (_step == 0) {
      if (_titleController.text.trim().isEmpty || _nextDeadline == null) {
        _showValidation('Enter a title and the next future due time.');
        return;
      }
      if (!_nextDeadline!.isAfter(_now)) {
        _showValidation('The next assignment due time must be in the future.');
        return;
      }
    } else if (_step == 1) {
      final count = int.tryParse(_countController.text.trim());
      final total = _totalMinutes;
      if (count == null || count < _minimumCount || count > 20) {
        _showValidation(
          widget.baseRevision == 0
              ? 'Choose 2 to 20 weekly assignments.'
              : 'Choose 1 to 20 remaining weekly assignments.',
        );
        return;
      }
      if (total == null || total < 30 || total > 30000) {
        _showValidation(
          'Enter 30 minutes to 500 hours of preparation per assignment.',
        );
        return;
      }
      final last = _nextDeadline!.add(Duration(days: 7 * (count - 1)));
      if (last.difference(_now).inDays > 366) {
        _showValidation('The series must finish within the next 366 days.');
        return;
      }
    }
    _changeStep(_step + 1);
  }

  Future<void> _pickDeadline() async {
    final now = _profileLocal(_now);
    final lastDate = DateTime(now.year, now.month, now.day + 366);
    final initial = _nextDeadline == null
        ? DateTime(now.year, now.month, now.day + 7, now.hour, now.minute)
        : _profileLocal(_nextDeadline!);
    final date = await showAppDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: lastDate,
      helpText: 'Next weekly assignment due date',
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initial),
      helpText: 'Weekly assignment due time',
    );
    if (time == null || !mounted) return;
    try {
      final instant = profileDateTimeFromComponents(
        year: date.year,
        month: date.month,
        day: date.day,
        hour: time.hour,
        minute: time.minute,
        timezoneName: widget.profileTimezone,
      );
      setState(() {
        _nextDeadline = instant;
        _validation = null;
      });
    } on ProfileTimezoneException {
      _showValidation(
        'That time is ambiguous or unavailable in your timezone. Choose another time.',
      );
    }
  }

  void _submit() {
    if (_sessionMinutes < 25 || _sessionMinutes > 180) {
      _section = _StudySection.rhythm;
      _showValidation('Enter a focus block from 25 to 180 minutes.');
      return;
    }
    final count = int.tryParse(_countController.text.trim());
    final total = _totalMinutes;
    final daily = int.tryParse(_dailyCapController.text.trim());
    if (daily == null || daily < _sessionMinutes || daily > 480) {
      _section = _StudySection.limits;
      _showValidation('Set the daily limit between $_sessionMinutes and 480 minutes.');
      return;
    }
    if (count == null || total == null || _nextDeadline == null) {
      _showValidation('Review all required assignment series values.');
      return;
    }
    try {
      Navigator.of(context).pop(
        AssignmentSeriesProposalDraft(
          seriesId: widget.seriesId,
          baseRevision: widget.baseRevision,
          title: _titleController.text,
          nextDeadlineAt: _nextDeadline!,
          remainingOccurrences: count,
          estimatedTotalMinutes: total,
          preferredSessionMinutes: _sessionMinutes,
          maxDailyMinutes: daily,
          bufferDays: _bufferDays,
          useCalendarAvailability: _useCalendarAvailability,
        ),
      );
    } on AssignmentSeriesAccessException catch (error) {
      _showValidation(error.message);
    }
  }

  int? get _totalMinutes =>
      _durationInput(_totalHoursController.text, _totalMinutesController.text);

  void _clearValidation() {
    if (_validation != null) setState(() => _validation = null);
  }

  void _showValidation(String message) {
    setState(() => _validation = message);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final target = _validationKey.currentContext;
      if (mounted && target != null) {
        Scrollable.ensureVisible(
          target,
          alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
        );
      }
    });
  }
}

class _AssignmentSeriesOperationError extends StatelessWidget {
  const _AssignmentSeriesOperationError({
    required this.error,
    required this.exactRetry,
    required this.isBusy,
    required this.onRetry,
    required this.onReload,
    required this.onDismiss,
    this.onReview,
  });

  final Object error;
  final bool exactRetry;
  final bool isBusy;
  final VoidCallback onRetry;
  final VoidCallback onReload;
  final VoidCallback onDismiss;
  final VoidCallback? onReview;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            exactRetry ? 'Could not confirm the series save' : 'Could not update the series',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: Theme.of(context).colorScheme.error,
                ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            exactRetry
                ? 'Your submitted values are kept and locked. Retry unchanged to check the result safely.'
                : deadlinePlanConflictGuidance(error) ?? _errorMessage(error),
          ),
          const SizedBox(height: AppSpacing.sm),
          OverflowBar(
            alignment: !exactRetry && !deadlinePlanMutationSuggestsReload(error)
                ? MainAxisAlignment.end
                : MainAxisAlignment.start,
            overflowAlignment: OverflowBarAlignment.end,
            spacing: AppSpacing.sm,
            overflowSpacing: AppSpacing.sm,
            children: [
              if (exactRetry)
                OutlinedButton(
                  onPressed: isBusy ? null : onRetry,
                  child: const Text('Retry unchanged'),
                )
              else ...[
                OutlinedButton(
                  onPressed: isBusy ? null : onReload,
                  child: const Text('Reload series'),
                ),
                if (onReview != null && !deadlinePlanMutationSuggestsReload(error))
                  OutlinedButton(
                    onPressed: isBusy ? null : onReview,
                    child: const Text('Review series values'),
                  ),
                if (!deadlinePlanMutationSuggestsReload(error))
                  TextButton(
                    onPressed: isBusy ? null : onDismiss,
                    child: const Text('Dismiss'),
                  ),
              ],
            ],
          ),
        ],
      );
}

class _AssignmentSeriesCard extends StatelessWidget {
  const _AssignmentSeriesCard({
    super.key,
    required this.series,
    required this.profileTimezone,
    required this.plans,
    required this.expanded,
    required this.isBusy,
    required this.exactRetryLocked,
    required this.operationError,
    required this.onToggle,
    required this.onEditSeries,
    required this.onEditOccurrence,
    required this.onConfirm,
    required this.onCancelFuture,
    required this.onRetry,
    required this.onReload,
    required this.onDismissError,
  });

  final AssignmentSeries series;
  final String? profileTimezone;
  final Map<String, DeadlinePlan> plans;
  final bool expanded;
  final bool isBusy;
  final bool exactRetryLocked;
  final Object? operationError;
  final VoidCallback onToggle;
  final VoidCallback onEditSeries;
  final ValueChanged<DeadlinePlan> onEditOccurrence;
  final VoidCallback onConfirm;
  final VoidCallback onCancelFuture;
  final VoidCallback onRetry;
  final Future<void> Function() onReload;
  final VoidCallback onDismissError;

  @override
  Widget build(BuildContext context) {
    final revision = series.displayedRevision;
    final occurrences = revision?.occurrences ?? const [];
    final kept = occurrences
        .where((item) => item.action != AssignmentSeriesOccurrenceAction.cancel)
        .toList(growable: false);
    final removed = occurrences.length - kept.length;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: onToggle,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    series.isCancelled
                        ? AppIcons.eventBusyOutlined
                        : AppIcons.eventRepeatOutlined,
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          revision?.title ?? series.title,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          series.hasPendingPreview
                              ? '${revision?.remainingOccurrences ?? 0} future weekly assignments · preview'
                              : series.isCancelled
                                  ? 'Future assignments cancelled · history kept'
                                  : '${kept.length} assignment occurrences · confirmed',
                        ),
                      ],
                    ),
                  ),
                  Icon(expanded ? AppIcons.expandLess : AppIcons.expandMore),
                ],
              ),
            ),
          ),
          if (expanded && revision != null) ...[
            const Divider(),
            Text(
              '${_duration(revision.estimatedTotalMinutes)} preparation per assignment · '
              '${_duration(revision.preferredSessionMinutes)} blocks · '
              '${revision.bufferDays} ${revision.bufferDays == 1 ? 'clear day' : 'clear days'}',
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              '${_duration(revision.plannedMinutes)} staged across future occurrences'
              '${revision.unscheduledMinutes > 0 ? ' · ${_duration(revision.unscheduledMinutes)} could not be placed' : ''}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            if (removed > 0) ...[
              const SizedBox(height: AppSpacing.xs),
              Text(
                '$removed future ${removed == 1 ? 'occurrence is' : 'occurrences are'} removed by this preview.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
            const SizedBox(height: AppSpacing.md),
            for (final occurrence in occurrences)
              _AssignmentOccurrenceRow(
                occurrence: occurrence,
                profileTimezone: profileTimezone,
                plan: plans[occurrence.planId],
                enabled: !isBusy && !exactRetryLocked,
                onEdit: onEditOccurrence,
              ),
            if (operationError != null) ...[
              const SizedBox(height: AppSpacing.md),
              _AssignmentSeriesOperationError(
                error: operationError!,
                exactRetry: deadlinePlanMutationRequiresExactRetry(operationError!),
                isBusy: isBusy,
                onRetry: onRetry,
                onReload: onReload,
                onDismiss: onDismissError,
              ),
            ],
            const SizedBox(height: AppSpacing.md),
            OverflowBar(
              alignment: !series.isCancelled
                  ? MainAxisAlignment.end
                  : MainAxisAlignment.start,
              overflowAlignment: OverflowBarAlignment.end,
              spacing: AppSpacing.sm,
              overflowSpacing: AppSpacing.sm,
              children: [
                if (!series.isCancelled)
                  OutlinedButton.icon(
                    key: const ValueKey('assignment-series-edit-future'),
                    onPressed: isBusy || exactRetryLocked ? null : onEditSeries,
                    icon: const Icon(AppIcons.editOutlined),
                    label: const Text('Edit all future'),
                  ),
                if (series.hasPendingPreview)
                  FilledButton.icon(
                    key: const ValueKey('assignment-series-confirm-preview'),
                    onPressed: isBusy || exactRetryLocked ? null : onConfirm,
                    icon: const Icon(AppIcons.checkCircleOutline),
                    label: const Text('Confirm whole series'),
                  ),
                if (!series.isCancelled)
                  TextButton.icon(
                    key: const ValueKey('assignment-series-cancel-future'),
                    onPressed:
                        isBusy || exactRetryLocked ? null : onCancelFuture,
                    icon: const Icon(AppIcons.eventBusyOutlined),
                    label: const Text('Cancel future'),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _AssignmentOccurrenceRow extends StatelessWidget {
  const _AssignmentOccurrenceRow({
    required this.occurrence,
    required this.profileTimezone,
    required this.plan,
    required this.enabled,
    required this.onEdit,
  });

  final AssignmentSeriesOccurrence occurrence;
  final String? profileTimezone;
  final DeadlinePlan? plan;
  final bool enabled;
  final ValueChanged<DeadlinePlan> onEdit;

  @override
  Widget build(BuildContext context) {
    final removed =
        occurrence.action == AssignmentSeriesOccurrenceAction.cancel;
    final status = removed
        ? 'Will be removed when confirmed'
        : plan == null
            ? 'Loading independent plan…'
            : switch (plan!.status) {
                DeadlinePlanStatus.draft => 'Preview',
                DeadlinePlanStatus.active => 'Confirmed',
                DeadlinePlanStatus.completed => 'Completed',
                DeadlinePlanStatus.cancelled => 'Cancelled',
              };
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            removed
                ? AppIcons.removeCircleOutline
                : AppIcons.assignmentOutlined,
            size: 20,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Week ${occurrence.position} · ${_profileDeadlineCopy(occurrence.deadlineAt, profileTimezone)}',
                ),
                Text(status, style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
          ),
          if (!removed && plan != null && !plan!.isTerminal)
            TextButton(
              onPressed: enabled ? () => onEdit(plan!) : null,
              child: const Text('Edit one'),
            ),
        ],
      ),
    );
  }
}
