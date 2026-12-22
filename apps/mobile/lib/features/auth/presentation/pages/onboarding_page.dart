import 'package:flutter/material.dart';

import 'package:my_life_graph/core/constants/app_radii.dart';

import 'package:my_life_graph/core/theme/app_icons.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart' show DateFormat;

import '../../../../composition/projection_refresh_providers.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/navigation/app_routes.dart';
import '../../../../core/theme/app_motion_tokens.dart';
import '../../../../core/theme/app_visual_tokens.dart';
import '../../../../core/widgets/app_date_picker.dart';
import '../../../../core/widgets/app_surface.dart';
import '../../domain/app_session.dart';
import '../../domain/intake_response.dart';
import '../providers/setup_providers.dart';
import '../setup_user_message.dart';

import 'journey.dart';
import 'journey_feedback.dart';

enum _Step { day, energy, review }

enum _Detail {
  routines('Routines', AppIcons.calendarTodayOutlined, 'optional-routines'),
  focus('Focus setup', AppIcons.centerFocusStrong, 'optional-focus-setup'),
  semester(
    'Semester planning',
    AppIcons.schoolOutlined,
    'optional-semester-planning',
  ),
  commitments(
    'Fixed commitments',
    AppIcons.assignmentOutlined,
    'optional-commitments',
  );

  const _Detail(this.title, this.icon, this.id);
  final String title;
  final IconData icon;
  final String id;

  // Reuse the save validator so a different unfinished section doesn't
  // change this row's status. This temporary projection is never persisted.
  bool needsReview(IntakeResponseDraft d) => const IntakeResponseDraft.empty()
      .copyWith(
        weekdayShape: d.weekdayShape,
        bestEnergyWindow: d.bestEnergyWindow,
        routines: this == routines ? d.routines : const [],
        fixedCommitments: this == commitments ? d.fixedCommitments : const [],
        studySetup: StudySetupDraft(
          focusRhythm: this == focus ? d.studySetup?.focusRhythm : null,
          semesterPlanning: this == semester
              ? d.studySetup?.semesterPlanning
              : null,
        ),
      )
      .validationErrors()
      .isNotEmpty;

  bool configured(IntakeResponseDraft d) => switch (this) {
    routines => d.routines.isNotEmpty,
    focus => d.studySetup?.focusRhythm != null,
    semester => d.studySetup?.semesterPlanning != null,
    commitments => d.fixedCommitments.isNotEmpty,
  };
}

class OnboardingPage extends ConsumerStatefulWidget {
  const OnboardingPage({
    super.key,
    this.editing = false,
    this.openStudySetup = false,
  });

  final bool editing;
  final bool openStudySetup;

  @override
  ConsumerState<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends ConsumerState<OnboardingPage> {
  _Step _step = _Step.day;
  _Detail? _detail;

  void _move(_Step step, [_Detail? detail]) {
    FocusScope.of(context).unfocus();
    setState(() {
      _step = step;
      _detail = detail;
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(setupControllerProvider);
    if (state.isLoading) {
      return _LoadingSetupPage(editing: widget.editing);
    }
    if (state.loadError != null || state.draft == null) {
      return _SetupLoadErrorPage(
        editing: widget.editing,
        error: state.loadError,
        onRetry: ref.read(setupControllerProvider.notifier).load,
      );
    }

    final draft = state.draft!;
    if (!widget.editing && !state.isEditLocked) {
      return _walkthrough(state, draft);
    }
    final summary = draft.normalized();
    return Scaffold(
      body: JourneyFrame(
        title: widget.editing
            ? 'Setup and commitments'
            : 'Review your pending setup.',
        subtitle: widget.editing ? 'Your routine and study preferences.' : null,
        backTooltip: 'Back to Settings',
        scrollFormIndependently: true,
        phase: _phase(draft),
        compact: true,
        back: widget.editing ? () => context.go(AppRoutes.settings) : null,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (state.isEditLocked) ...[
              _PendingSetupNotice(
                requestId: state.requestId,
                retryLocked: state.retryLocked,
              ),
              const SizedBox(height: AppSpacing.lg),
            ],
            IgnorePointer(
              ignoring: state.isEditLocked,
              child: Opacity(
                opacity: state.isEditLocked ? .62 : 1,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _groupLabel('Required setup'),
                    _RequiredSetupSection(
                      draft: draft,
                      onChanged: _updateDraft,
                    ),
                    const SizedBox(height: 20),
                    _groupLabel('Optional setup'),
                    _Panel(
                      rows: [
                        TextFormField(
                          key: const ValueKey('setup-display-name'),
                          initialValue: draft.displayName,
                          textInputAction: TextInputAction.next,
                          decoration: _plain(
                            'Name (optional)',
                            icon: AppIcons.personOutlineRounded,
                          ),
                          onChanged: (value) =>
                              _updateDraft(draft.copyWith(displayName: value)),
                        ),
                        for (final item in _Detail.values)
                          _SetupDisclosure(
                            key: ValueKey(item.id),
                            title: item.title,
                            icon: item.icon,
                            summary: _preview(item, summary),
                            initiallyExpanded: switch (item) {
                              _Detail.routines =>
                                widget.editing && draft.routines.isNotEmpty,
                              _Detail.focus => false,
                              _Detail.semester => widget.openStudySetup,
                              _Detail.commitments =>
                                widget.editing &&
                                    draft.fixedCommitments.isNotEmpty,
                            },
                            children: [
                              _editor(item, draft),
                              const SizedBox(height: 12),
                            ],
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            ..._saveActions(state),
            if (widget.editing) ...[
              const SizedBox(height: AppSpacing.sm),
              TextButton(
                onPressed: state.isSaving
                    ? null
                    : () => context.go(AppRoutes.settings),
                child: const Text('Cancel'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _groupLabel(String label) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Semantics(
      header: true,
      child: Text(label, style: Theme.of(context).textTheme.titleMedium),
    ),
  );

  String _preview(_Detail item, IntakeResponseDraft draft) {
    if (item.configured(draft) &&
        draft.hasRequiredAnswers &&
        item.needsReview(draft)) {
      return 'Needs review';
    }
    final focus = draft.studySetup?.focusRhythm;
    return switch (item) {
      _Detail.routines => switch (draft.routines.length) {
        0 => 'Habits you may want to build',
        1 => '1 routine',
        final n => '$n routines',
      },
      _Detail.focus =>
        focus == null
            ? 'Study blocks, breaks and checklist'
            : '${focus.focusMinutes} min focus · ${focus.recoveryMinutes} min recovery',
      _Detail.semester => 'Dates and course selection',
      _Detail.commitments => switch (draft.fixedCommitments.length) {
        0 => 'Weekly classes or shifts',
        1 => '1 weekly block',
        final n => '$n weekly blocks',
      },
    };
  }

  double _phase(IntakeResponseDraft draft) => switch (draft.bestEnergyWindow) {
    'early_morning' => .06,
    'morning' => .29,
    'afternoon' => .63,
    'evening' => .94,
    _ => .45,
  };

  List<Widget> _saveActions(SetupEditorState state) => [
    if (state.saveError != null) ...[
      const SizedBox(height: AppSpacing.lg),
      JourneyNotice(
        message: setupUserMessage(
          state.saveError!,
          operation: SetupFailureOperation.save,
        ),
      ),
    ],
    const SizedBox(height: AppSpacing.xl),
    SizedBox(
      width: double.infinity,
      child: FilledButton.icon(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(56),
          padding: const EdgeInsets.all(AppSpacing.md),
        ),
        onPressed: state.canSave ? _save : null,
        icon: state.isSaving
            ? const SizedBox.square(
                dimension: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : Icon(widget.editing ? AppIcons.check : AppIcons.arrowForward),
        iconAlignment: widget.editing ? IconAlignment.start : IconAlignment.end,
        label: Text(
          state.isSaving
              ? 'Saving setup...'
              : state.retryLocked
              ? 'Retry unchanged'
              : state.isPending
              ? 'Resume pending setup'
              : state.saveError == null
              ? widget.editing
                    ? 'Save setup'
                    : 'Start with Today'
              : 'Retry setup save',
        ),
      ),
    ),
    if (state.isEditLocked || state.reloadSuggested) ...[
      const SizedBox(height: AppSpacing.sm),
      SizedBox(
        width: double.infinity,
        child: OutlinedButton.icon(
          onPressed: state.isSaving
              ? null
              : () {
                  if (!widget.editing) _move(_Step.day);
                  ref.read(setupControllerProvider.notifier).load();
                },
          icon: const Icon(AppIcons.refresh),
          label: const Text('Reload saved setup'),
        ),
      ),
    ],
  ];

  Widget _editor(_Detail kind, IntakeResponseDraft draft) => switch (kind) {
    _Detail.routines => _RoutineEditors(
      routines: draft.routines,
      onChanged: (routines) {
        _updateDraft(draft.copyWith(routines: routines));
      },
      onInvalidActivation: _showMessage,
    ),
    _Detail.focus => _StudyFocusEditor(
      rhythm: draft.studySetup?.focusRhythm,
      onChanged: (rhythm) {
        _updateStudyFocus(draft, rhythm);
      },
    ),
    _Detail.semester => _StudySemesterEditor(
      planning: draft.studySetup?.semesterPlanning,
      showCourses: widget.openStudySetup,
      onChanged: (planning) {
        _updateSemesterPlanning(draft, planning);
      },
    ),
    _Detail.commitments => _CommitmentEditors(
      commitments: draft.fixedCommitments,
      currentSemester: draft.studySetup?.semesterPlanning?.currentSemester,
      onChanged: (commitments) {
        _updateDraft(draft.copyWith(fixedCommitments: commitments));
      },
    ),
  };

  Widget _walkthrough(SetupEditorState state, IntakeResponseDraft draft) {
    final detail = _detail;
    final day = _step == _Step.day;
    final review = _step == _Step.review;
    final summary = review && detail == null ? draft.normalized() : draft;
    final choice = day ? draft.weekdayShape : draft.bestEnergyWindow;
    final options = day ? weekdayOptions : energyWindows;
    final known = options.any((o) => o.$1 == choice);

    void back() {
      if (detail != null) {
        _move(_Step.review);
      } else if (review) {
        _move(_Step.energy);
      } else if (!day) {
        _move(_Step.day);
      }
    }

    final title =
        detail?.title ??
        switch (_step) {
          _Step.day => 'What’s a typical\nweekday like?',
          _Step.energy => 'When do you feel\nmost energized?',
          _Step.review => 'Make it yours',
        };
    return PopScope(
      canPop: day,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !state.isSaving) back();
      },
      child: Scaffold(
        body: JourneyFrame(
          // Both questions share one sky. Review editors still start at the top.
          key: ValueKey<Object>(detail ?? (review ? _Step.review : _Step.day)),
          title: title,
          step: _step.index + 1,
          back: day || state.isSaving ? null : back,
          compact: review,
          phase: day ? .26 : _phase(draft),
          child: Column(
            key: ValueKey(_step),
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (!review) ...[
                JourneyOptions(
                  choices: day && choice != null && !known
                      ? [...options, (choice, choice, AppIcons.eventOutlined)]
                      : options,
                  value: choice,
                  onChanged: (v) => _updateDraft(
                    day
                        ? draft.copyWith(weekdayShape: v)
                        : draft.copyWith(bestEnergyWindow: v),
                  ),
                ),
                const SizedBox(height: 24),
                JourneyButton(
                  'Continue',
                  onPressed: choice == null || (!day && !known)
                      ? null
                      : () => _move(day ? _Step.energy : _Step.review),
                ),
              ] else if (detail != null) ...[
                _editor(detail, draft),
                const SizedBox(height: 24),
                JourneyButton('Done', onPressed: back),
              ] else ...[
                _Panel(
                  rows: [
                    TextFormField(
                      key: const ValueKey('setup-display-name'),
                      initialValue: draft.displayName,
                      enabled: !state.isSaving,
                      decoration: _plain(
                        'Name (optional)',
                        icon: AppIcons.personOutlineRounded,
                      ),
                      onChanged: (v) =>
                          _updateDraft(draft.copyWith(displayName: v)),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                Text(
                  'Optional setup',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 5),
                Text(
                  'You can also do this later in Settings.',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: _SetupColors.muted(context),
                  ),
                ),
                const SizedBox(height: 16),
                AppSurface(
                  radius: AppRadii.xl,
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Column(
                    children: [
                      for (final item in _Detail.values) ...[
                        if (item.index != 0)
                          const Divider(height: 1, indent: 54, endIndent: 16),
                        ListTile(
                          key: ValueKey(item.id),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(AppRadii.lg),
                          ),
                          leading: Icon(item.icon, size: 21),
                          title: Text(item.title),
                          subtitle: item.needsReview(summary)
                              ? const Text('Needs review')
                              : null,
                          trailing:
                              item.configured(summary) &&
                                  !item.needsReview(summary)
                              ? const Icon(
                                  AppIcons.checkCircle,
                                  size: 19,
                                  semanticLabel: 'Configured',
                                )
                              : const Icon(AppIcons.chevronRight, size: 18),
                          onTap: state.isSaving
                              ? null
                              : () => _move(_Step.review, item),
                        ),
                      ],
                    ],
                  ),
                ),
                ..._saveActions(state),
              ],
            ],
          ),
        ),
      ),
    );
  }

  void _updateDraft(IntakeResponseDraft draft) {
    ref.read(setupControllerProvider.notifier).updateDraft(draft);
  }

  void _updateStudyFocus(
    IntakeResponseDraft draft,
    StudyFocusRhythmDraft? rhythm,
  ) {
    final study =
        (draft.studySetup ??
                const StudySetupDraft(
                  focusRhythm: null,
                  semesterPlanning: null,
                ))
            .copyWith(focusRhythm: rhythm);
    _updateDraft(draft.copyWith(studySetup: study.isEmpty ? null : study));
  }

  void _updateSemesterPlanning(
    IntakeResponseDraft draft,
    StudySemesterPlanningDraft? planning,
  ) {
    final study =
        (draft.studySetup ??
                const StudySetupDraft(
                  focusRhythm: null,
                  semesterPlanning: null,
                ))
            .copyWith(semesterPlanning: planning);
    _updateDraft(draft.copyWith(studySetup: study.isEmpty ? null : study));
  }

  Future<void> _save() async {
    final state = ref.read(setupControllerProvider);
    final draft = state.draft?.normalized();
    if (draft == null) {
      return;
    }
    final errors = draft.validationErrors();
    if (errors.isNotEmpty) {
      _showMessage(errors.first);
      return;
    }
    final saved = await ref.read(setupControllerProvider.notifier).save();
    if (!saved || !mounted) {
      return;
    }
    await ref.read(projectionRefreshCoordinatorProvider).setupChanged();
    if (!mounted) return;
    final session = ref.read(setupControllerProvider.notifier).session;
    if (shouldConfirmInitialUtcTimezone(
      editing: widget.editing,
      session: session,
    )) {
      final reviewTimezone = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) => PopScope(
          canPop: false,
          child: AlertDialog(
            title: const Text('Confirm account timezone'),
            content: const Text(
              'This synced account currently uses UTC. Local dates, rule-based plans, briefings, reviews, and budgets follow the account timezone. Keep UTC only if it matches you, or review it in Settings. Existing preparation reservations keep their saved instants.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: const Text('Keep UTC'),
              ),
              FilledButton(
                onPressed: () => Navigator.of(dialogContext).pop(true),
                child: const Text('Review in Settings'),
              ),
            ],
          ),
        ),
      );
      if (!mounted) return;
      context.go(
        reviewTimezone == true ? AppRoutes.settings : AppRoutes.dashboard,
      );
      return;
    }
    context.go(widget.editing ? AppRoutes.settings : AppRoutes.dashboard);
  }

  void _showMessage(String message) {
    showJourneyMessage(context, message);
  }
}

bool shouldConfirmInitialUtcTimezone({
  required bool editing,
  required AppSession? session,
}) {
  return !editing &&
      session?.isAuthenticated == true &&
      session?.profile.timezone == 'UTC';
}

class _RequiredSetupSection extends StatelessWidget {
  const _RequiredSetupSection({required this.draft, required this.onChanged});

  final IntakeResponseDraft draft;
  final ValueChanged<IntakeResponseDraft> onChanged;

  @override
  Widget build(BuildContext context) {
    final weekdayValues = <String, String>{
      'school_or_work': 'Regular school or work hours',
      'flexible': 'Flexible daily schedule',
      'split_day': 'Day split into separate blocks',
      'shift_based': 'Work shifts',
    };
    final savedWeekdayShape = draft.weekdayShape;
    if (savedWeekdayShape != null &&
        !weekdayValues.containsKey(savedWeekdayShape)) {
      weekdayValues[savedWeekdayShape] = savedWeekdayShape;
    }
    return _Panel(
      rows: [
        _NullableSelectField<String>(
          label: 'Typical weekday',
          icon: AppIcons.calendarTodayOutlined,
          value: draft.weekdayShape,
          values: weekdayValues,
          onChanged: (value) {
            onChanged(draft.copyWith(weekdayShape: value));
          },
        ),
        _NullableSelectField<String>(
          label: 'Best energy window',
          icon: AppIcons.boltOutlined,
          value: draft.bestEnergyWindow,
          values: const {
            'early_morning': 'Early morning',
            'morning': 'Morning',
            'afternoon': 'Afternoon',
            'evening': 'Evening',
            'variable': 'It varies',
          },
          onChanged: (value) {
            onChanged(draft.copyWith(bestEnergyWindow: value));
          },
        ),
      ],
    );
  }
}

class _RoutineEditors extends StatelessWidget {
  const _RoutineEditors({
    required this.routines,
    required this.onChanged,
    required this.onInvalidActivation,
  });

  final List<IntakeRoutineDraft> routines;
  final ValueChanged<List<IntakeRoutineDraft>> onChanged;
  final ValueChanged<String> onInvalidActivation;

  @override
  Widget build(BuildContext context) => _EntryList(
    ids: [for (final r in routines) r.key],
    note: 'Choose a schedule, then set the routine to Active.',
    label: 'Add routine candidate',
    add: routines.length >= 5
        ? null
        : () => onChanged([
            ...routines,
            IntakeRoutineDraft(key: generateSetupUuid(), title: ''),
          ]),
    summary: (index) {
      final r = routines[index];
      final frequency = switch (r.frequency) {
        'weekly' => r.target == null ? 'Weekly' : '${r.target} per week',
        'daily' => 'Daily',
        _ => 'No schedule',
      };
      return (
        r.title.trim().isEmpty ? 'Routine ${index + 1}' : r.title,
        '$frequency \u00b7 ${_statusLabel(r.status.name)}',
      );
    },
    editor: (index) {
      final r = routines[index];
      return _Panel(
        rows: [
          _EntryTitle(
            TextFormField(
              key: ValueKey('routine-title-${r.key}'),
              initialValue: r.title,
              maxLines: null,
              keyboardType: TextInputType.text,
              textInputAction: TextInputAction.done,
              decoration: _plain(
                'Routine name',
                icon: AppIcons.eventRepeatOutlined,
              ),
              onChanged: (v) => _replace(index, r.copyWith(title: v)),
            ),
            remove: () => onChanged([...routines]..removeAt(index)),
          ),
          _ChoiceRow<String?>(
            label: 'Schedule',
            icon: AppIcons.calendarTodayOutlined,
            value: r.frequency,
            items: const {null: 'None', 'daily': 'Daily', 'weekly': 'Weekly'},
            select: (frequency) {
              final daily = frequency == 'daily';
              _replace(
                index,
                r.copyWith(
                  frequency: frequency,
                  cadenceConfirmed: daily,
                  target: daily ? 1 : null,
                  status: !daily && r.status.requiresCadence
                      ? IntakeRoutineStatus.candidate
                      : r.status,
                ),
              );
            },
          ),
          if (r.frequency != null)
            TextFormField(
              key: ValueKey('routine-target-${r.key}-${r.frequency}'),
              initialValue: r.target?.toString() ?? '',
              enabled: r.frequency == 'weekly',
              keyboardType: TextInputType.number,
              decoration: _plain(
                r.frequency == 'daily'
                    ? 'Daily target (fixed)'
                    : 'Weekly target (1\u20137)',
                icon: AppIcons.centerFocusStrong,
              ),
              onChanged: (text) {
                final target = int.tryParse(text);
                final confirmed = r.frequency == 'daily'
                    ? target == 1
                    : target != null && target >= 1 && target <= 7;
                _replace(
                  index,
                  r.copyWith(
                    target: target,
                    cadenceConfirmed: confirmed,
                    status: !confirmed && r.status.requiresCadence
                        ? IntakeRoutineStatus.candidate
                        : r.status,
                  ),
                );
              },
            ),
          _ChoiceRow(
            label: 'Routine status',
            icon: AppIcons.checkCircleOutline,
            value: r.status,
            items: {
              for (final s in IntakeRoutineStatus.values)
                s: _statusLabel(s.name),
            },
            select: (status) {
              if (status.requiresCadence &&
                  (!r.cadenceConfirmed || r.frequency == null)) {
                onInvalidActivation(
                  'Choose a schedule first. Weekly routines also need a target.',
                );
                return;
              }
              _replace(index, r.copyWith(status: status));
            },
          ),
        ],
      );
    },
  );
  void _replace(int index, IntakeRoutineDraft value) {
    final updated = [...routines];
    updated[index] = value;
    onChanged(updated);
  }
}

class _StudyFocusEditor extends StatelessWidget {
  const _StudyFocusEditor({required this.rhythm, required this.onChanged});

  final StudyFocusRhythmDraft? rhythm;
  final ValueChanged<StudyFocusRhythmDraft?> onChanged;

  @override
  Widget build(BuildContext context) {
    final value = rhythm;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Panel(
          rows: [
            SwitchListTile.adaptive(
              key: const ValueKey('study-focus-enabled'),
              contentPadding: EdgeInsets.zero,
              title: const Text('Use a study rhythm'),
              subtitle: Text(
                'New study plans reserve a break after each focus block.',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: _SetupColors.muted(context),
                ),
              ),
              value: value != null,
              onChanged: (enabled) =>
                  onChanged(enabled ? StudyFocusRhythmDraft.defaults() : null),
            ),
            if (value != null) ...[
              _ChoiceRow<int>(
                key: const ValueKey('study-focus-minutes'),
                label: 'Focus length',
                icon: AppIcons.centerFocusStrong,
                value: value.focusMinutes,
                items: {for (int i = 25; i <= 180; i += 5) i: '$i min'},
                select: (m) => onChanged(value.copyWith(focusMinutes: m)),
              ),
              _ChoiceRow<int>(
                key: const ValueKey('study-recovery-minutes'),
                label: 'Recovery length',
                icon: AppIcons.pauseCircleOutline,
                value: value.recoveryMinutes,
                items: {for (int i = 5; i <= 60; i += 5) i: '$i min'},
                select: (m) => onChanged(value.copyWith(recoveryMinutes: m)),
              ),
            ],
          ],
        ),
        if (value != null) ...[
          const SizedBox(height: 12),
          const _EditorHeading(AppIcons.factCheckOutlined, 'Start ritual'),
          Text(
            'Check before Focus. Answers stay on this device for one session and are never scored.',
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: _SetupColors.muted(context)),
          ),
          const SizedBox(height: 8),
          if (value.preparationItems.isNotEmpty)
            _RitualList(
              items: value.preparationItems,
              onChanged: (items) =>
                  onChanged(value.copyWith(preparationItems: items)),
            ),
          _AddRow(
            'Add your own item',
            value.preparationItems.length >= 12
                ? null
                : () => onChanged(
                    value.copyWith(
                      preparationItems: [
                        ...value.preparationItems,
                        StudyPreparationItemDraft(
                          key: generateSetupUuid(),
                          label: '',
                          active: true,
                        ),
                      ],
                    ),
                  ),
            key: const ValueKey('study-ritual-add'),
          ),
        ],
      ],
    );
  }
}

class _RitualList extends StatefulWidget {
  const _RitualList({required this.items, required this.onChanged});

  final List<StudyPreparationItemDraft> items;
  final ValueChanged<List<StudyPreparationItemDraft>> onChanged;

  @override
  State<_RitualList> createState() => _RitualListState();
}

class _RitualListState extends State<_RitualList>
    with SingleTickerProviderStateMixin {
  late final _swap = AnimationController(vsync: this);
  final _rows = <String, GlobalKey>{};
  String? _moving;
  String? _neighbor;
  double _travel = 0;
  double _opposite = 0;

  @override
  void dispose() {
    _swap.dispose();
    super.dispose();
  }

  void _move(int index, int direction) {
    if (_swap.isAnimating) return;
    final items = [...widget.items];
    final moving = items[index];
    final neighbor = items[index + direction];
    final duration = context.motionTokens.emphasisFor(context);
    if (duration != Duration.zero) {
      // The new order takes effect immediately. Start each row at its own
      // previous position, including the divider and any wrapped label.
      double extent(String id) => _rows[id]!.currentContext!.size!.height + 1;
      _moving = moving.key;
      _neighbor = neighbor.key;
      _travel = -direction * extent(neighbor.key);
      _opposite = direction * extent(moving.key);
      _swap.duration = duration;
      _swap.forward(from: 0);
    }
    items[index] = neighbor;
    items[index + direction] = moving;
    widget.onChanged(items);
  }

  @override
  Widget build(BuildContext context) {
    final items = widget.items;
    _rows.removeWhere((key, _) => !items.any((item) => item.key == key));
    return _Panel(
      rows: [
        for (final (index, item) in items.indexed)
          AnimatedBuilder(
            key: _rows.putIfAbsent(item.key, () => GlobalKey()),
            animation: _swap,
            builder: (_, child) {
              final moving = item.key == _moving;
              final neighbor = item.key == _neighbor;
              final offset = moving ? _travel : (neighbor ? _opposite : 0.0);
              final t = Curves.easeInOutCubic.transform(_swap.value);
              // Keep the moving label legible as the other row passes behind.
              final visibility = Curves.easeIn.transform((2 * t - 1).abs());
              return Transform.translate(
                offset: Offset(0, offset * (1 - t)),
                child: Opacity(
                  opacity: neighbor ? visibility : 1,
                  child: child,
                ),
              );
            },
            child: _RitualRow(
              item: item,
              onChanged: (updated) =>
                  widget.onChanged([...items]..[index] = updated),
              remove: () => widget.onChanged([...items]..removeAt(index)),
              up: index == 0 ? null : () => _move(index, -1),
              down: index == items.length - 1 ? null : () => _move(index, 1),
            ),
          ),
      ],
    );
  }
}

class _RitualRow extends StatelessWidget {
  const _RitualRow({
    required this.item,
    required this.onChanged,
    required this.remove,
    required this.up,
    required this.down,
  });

  final StudyPreparationItemDraft item;
  final ValueChanged<StudyPreparationItemDraft> onChanged;
  final VoidCallback remove;
  final VoidCallback? up, down;

  @override
  Widget build(BuildContext context) {
    final input = Row(
      children: [
        Tooltip(
          message: 'Include in start ritual',
          child: Checkbox(
            key: ValueKey('study-ritual-active-${item.key}'),
            value: item.active,
            semanticLabel: 'Include ${item.label} in start ritual',
            onChanged: (v) => onChanged(item.copyWith(active: v!)),
          ),
        ),
        Expanded(
          child: TextFormField(
            key: ValueKey('study-ritual-${item.key}'),
            initialValue: item.label,
            maxLength: 120,
            maxLines: null,
            keyboardType: TextInputType.text,
            textInputAction: TextInputAction.done,
            decoration: const InputDecoration(
              hintText: 'Preparation item',
              isDense: true,
              filled: false,
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: UnderlineInputBorder(),
              contentPadding: EdgeInsets.symmetric(vertical: 12, horizontal: 4),
              counterText: '',
            ),
            onChanged: (label) => onChanged(item.copyWith(label: label)),
          ),
        ),
      ],
    );
    final actions = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final (name, icon, action) in [
          ('Remove preparation item', AppIcons.deleteOutline, remove),
          ('Move up', AppIcons.expandLess, up),
          ('Move down', AppIcons.expandMore, down),
        ])
          SizedBox.square(
            dimension: 44,
            child: IconButton(
              key: ValueKey('study-ritual-$name-${item.key}'),
              tooltip: name,
              onPressed: action,
              color: _SetupColors.muted(context),
              icon: Icon(icon, size: 18, semanticLabel: item.label),
            ),
          ),
      ],
    );
    return LayoutBuilder(
      builder: (_, constraints) {
        if (constraints.maxWidth < 254 ||
            MediaQuery.textScalerOf(context).scale(16) > 21) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [input, actions],
          );
        }
        return Row(
          children: [
            Expanded(child: input),
            actions,
          ],
        );
      },
    );
  }
}

class _StudySemesterEditor extends StatelessWidget {
  const _StudySemesterEditor({
    required this.planning,
    required this.showCourses,
    required this.onChanged,
  });

  final StudySemesterPlanningDraft? planning;
  final bool showCourses;
  final ValueChanged<StudySemesterPlanningDraft?> onChanged;

  @override
  Widget build(BuildContext context) {
    final value = planning;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _Panel(
          rows: [
            SwitchListTile.adaptive(
              key: const ValueKey('study-semester-enabled'),
              contentPadding: EdgeInsets.zero,
              secondary: Icon(
                AppIcons.schoolOutlined,
                color: Theme.of(context).colorScheme.primary,
              ),
              title: const Text('Track semester dates'),
              subtitle: Text(
                'Planner only. No automatic tasks, calendar changes or notifications.',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: _SetupColors.muted(context),
                ),
              ),
              value: value != null,
              onChanged: (enabled) {
                onChanged(enabled ? StudySemesterPlanningDraft.empty() : null);
              },
            ),
          ],
        ),
        if (value != null) ...[
          const SizedBox(height: AppSpacing.md),
          _SemesterSections(
            value: value,
            onChanged: onChanged,
            showCourses: showCourses,
          ),
        ],
      ],
    );
  }
}

class _SemesterSections extends StatefulWidget {
  const _SemesterSections({
    required this.value,
    required this.onChanged,
    required this.showCourses,
  });

  final StudySemesterPlanningDraft value;
  final ValueChanged<StudySemesterPlanningDraft> onChanged;
  final bool showCourses;

  @override
  State<_SemesterSections> createState() => _SemesterSectionsState();
}

class _SemesterSectionsState extends State<_SemesterSections> {
  final current = ExpansibleController();
  final next = ExpansibleController();
  final courses = ExpansibleController();

  @override
  void initState() {
    super.initState();
    (widget.showCourses ? courses : current).expand();
  }

  @override
  void dispose() {
    current.dispose();
    next.dispose();
    courses.dispose();
    super.dispose();
  }

  Widget _section({
    required ExpansibleController controller,
    required IconData icon,
    required String title,
    required String summary,
    required List<Widget> children,
  }) => ListenableBuilder(
    listenable: controller,
    builder: (_, _) => _SetupDisclosure(
      controller: controller,
      title: title,
      icon: icon,
      summary: controller.isExpanded ? null : summary,
      onExpansionChanged: (expanded) {
        if (!expanded) return;
        for (final other in [current, next, courses]) {
          if (other != controller) other.collapse();
        }
      },
      children: children,
    ),
  );

  String _summary(DateTime? start, DateTime? end, {String? name}) {
    return [
      if (name != null && name.trim().isNotEmpty) name.trim(),
      if (start != null || end != null)
        '${start == null ? 'Not set' : _dateLabel(start)} – ${end == null ? 'Not set' : _dateLabel(end)}'
      else if (name != null && name.trim().isEmpty)
        'Add name and dates'
      else
        'Add dates',
    ].join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    final value = widget.value;
    final onChanged = widget.onChanged;
    return _Panel(
      rows: [
        _section(
          controller: current,
          title: 'Current semester',
          icon: AppIcons.calendarTodayOutlined,
          summary: _summary(
            value.currentSemester.startsOn,
            value.currentSemester.endsOn,
            name: value.currentSemester.name,
          ),
          children: [
            TextFormField(
              key: const ValueKey('study-current-semester-name'),
              initialValue: value.currentSemester.name,
              maxLength: 120,
              decoration: _plain('Name'),
              onChanged: (name) {
                onChanged(
                  value.copyWith(
                    currentSemester: value.currentSemester.copyWith(name: name),
                  ),
                );
              },
            ),
            _StudyDateButtons(
              startKey: const ValueKey('study-current-semester-start'),
              endKey: const ValueKey('study-current-semester-end'),
              startLabel: 'Starts',
              endLabel: 'Ends',
              start: value.currentSemester.startsOn,
              end: value.currentSemester.endsOn,
              onStartChanged: (date) {
                onChanged(
                  value.copyWith(
                    currentSemester: value.currentSemester.copyWith(
                      startsOn: date,
                    ),
                  ),
                );
              },
              onEndChanged: (date) {
                onChanged(
                  value.copyWith(
                    currentSemester: value.currentSemester.copyWith(
                      endsOn: date,
                    ),
                  ),
                );
              },
            ),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Text(
                'Dates apply to new commitments only.',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: _SetupColors.muted(context),
                ),
              ),
            ),
          ],
        ),
        _section(
          controller: next,
          title: 'Next semester',
          icon: AppIcons.calendarMonthOutlined,
          summary: _summary(
            value.nextSemester.startsOn,
            value.nextSemester.endsOn,
            name: value.nextSemester.name,
          ),
          children: [
            TextFormField(
              key: const ValueKey('study-next-semester-name'),
              initialValue: value.nextSemester.name,
              maxLength: 120,
              decoration: _plain('Name'),
              onChanged: (name) {
                onChanged(
                  value.copyWith(
                    nextSemester: value.nextSemester.copyWith(name: name),
                  ),
                );
              },
            ),
            _StudyDateButtons(
              startKey: const ValueKey('study-next-semester-start'),
              endKey: const ValueKey('study-next-semester-end'),
              startLabel: 'Starts',
              endLabel: 'Ends',
              start: value.nextSemester.startsOn,
              end: value.nextSemester.endsOn,
              onStartChanged: (date) {
                onChanged(
                  value.copyWith(
                    nextSemester: value.nextSemester.copyWith(startsOn: date),
                  ),
                );
              },
              onEndChanged: (date) {
                onChanged(
                  value.copyWith(
                    nextSemester: value.nextSemester.copyWith(endsOn: date),
                  ),
                );
              },
            ),
          ],
        ),
        _section(
          controller: courses,
          title: 'Course selection window',
          icon: AppIcons.schoolOutlined,
          summary: [
            _summary(
              value.nextSemester.courseSelectionStartsOn,
              value.nextSemester.courseSelectionEndsOn,
            ),
            if (value.nextSemester.courseSelectionCompleted) 'Completed',
          ].join(' · '),
          children: [
            _StudyDateButtons(
              startKey: const ValueKey('study-course-selection-start'),
              endKey: const ValueKey('study-course-selection-end'),
              startLabel: 'Opens',
              endLabel: 'Closes',
              start: value.nextSemester.courseSelectionStartsOn,
              end: value.nextSemester.courseSelectionEndsOn,
              onStartChanged: (date) {
                onChanged(
                  value.copyWith(
                    nextSemester: value.nextSemester.copyWith(
                      courseSelectionStartsOn: date,
                    ),
                  ),
                );
              },
              onEndChanged: (date) {
                onChanged(
                  value.copyWith(
                    nextSemester: value.nextSemester.copyWith(
                      courseSelectionEndsOn: date,
                    ),
                  ),
                );
              },
            ),
            TextFormField(
              key: const ValueKey('study-course-names'),
              initialValue: value.nextSemester.courseNames.join('\n'),
              minLines: 2,
              maxLines: 12,
              decoration: _plain(
                'Courses optional',
                hint: 'One per line, up to 12',
              ),
              onChanged: (text) {
                onChanged(
                  value.copyWith(
                    nextSemester: value.nextSemester.copyWith(
                      courseNames: _listFromText(text),
                    ),
                  ),
                );
              },
            ),
            SwitchListTile.adaptive(
              key: const ValueKey('study-course-selection-completed'),
              contentPadding: EdgeInsets.zero,
              title: const Text('Course selection completed'),
              value: value.nextSemester.courseSelectionCompleted,
              onChanged: (completed) {
                onChanged(
                  value.copyWith(
                    nextSemester: value.nextSemester.copyWith(
                      courseSelectionCompleted: completed,
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ],
    );
  }
}

class _SetupDisclosure extends StatelessWidget {
  const _SetupDisclosure({
    super.key,
    required this.icon,
    required this.title,
    this.summary,
    required this.children,
    this.controller,
    this.onExpansionChanged,
    this.initiallyExpanded = false,
  });

  final IconData icon;
  final String title;
  final String? summary;
  final List<Widget> children;
  final ExpansibleController? controller;
  final ValueChanged<bool>? onExpansionChanged;
  final bool initiallyExpanded;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ExpansionTile(
      controller: controller,
      initiallyExpanded: initiallyExpanded,
      onExpansionChanged: onExpansionChanged,
      expansionAnimationStyle: MediaQuery.disableAnimationsOf(context)
          ? AnimationStyle.noAnimation
          : null,
      tilePadding: EdgeInsets.zero,
      shape: const Border(),
      collapsedShape: const Border(),
      leading: MediaQuery.textScalerOf(context).scale(16) > 22
          ? null
          : Icon(icon, size: 19, color: theme.colorScheme.primary),
      title: Text(title, style: theme.textTheme.titleSmall),
      subtitle: summary == null
          ? null
          : Text(
              summary!,
              style: theme.textTheme.bodySmall?.copyWith(
                color: _SetupColors.muted(context),
              ),
            ),
      expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    );
  }
}

class _StudyDateButtons extends StatelessWidget {
  const _StudyDateButtons({
    required this.startKey,
    required this.endKey,
    required this.startLabel,
    required this.endLabel,
    required this.start,
    required this.end,
    required this.onStartChanged,
    required this.onEndChanged,
  });

  final Key startKey;
  final Key endKey;
  final String startLabel;
  final String endLabel;
  final DateTime? start;
  final DateTime? end;
  final ValueChanged<DateTime> onStartChanged;
  final ValueChanged<DateTime> onEndChanged;

  @override
  Widget build(BuildContext context) => _Pair(
    _DateAction(
      key: startKey,
      label: startLabel,
      value: start,
      onTap: () => _pick(context, start ?? end, onStartChanged),
    ),
    _DateAction(
      key: endKey,
      label: endLabel,
      value: end,
      onTap: () => _pick(context, end ?? start, onEndChanged),
    ),
  );
  Future<void> _pick(
    BuildContext context,
    DateTime? current,
    ValueChanged<DateTime> onSelected,
  ) async {
    final now = DateTime.now();
    final initial = current ?? DateTime(now.year, now.month, now.day);
    final selected = await showAppDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100, 12, 31),
    );
    if (selected != null) {
      onSelected(DateTime.utc(selected.year, selected.month, selected.day));
    }
  }
}

class _CommitmentEditors extends StatelessWidget {
  const _CommitmentEditors({
    required this.commitments,
    required this.currentSemester,
    required this.onChanged,
  });

  final List<IntakeCommitmentDraft> commitments;
  final StudySemesterDraft? currentSemester;
  final ValueChanged<List<IntakeCommitmentDraft>> onChanged;

  static const days = {
    1: 'Monday',
    2: 'Tuesday',
    3: 'Wednesday',
    4: 'Thursday',
    5: 'Friday',
    6: 'Saturday',
    7: 'Sunday',
  };
  @override
  Widget build(BuildContext context) => _EntryList(
    ids: [for (final c in commitments) c.key],
    label: 'Add fixed commitment',
    note: 'Set dates to limit weekly repeats.',
    add: commitments.length >= 10
        ? null
        : () => onChanged([
            ...commitments,
            IntakeCommitmentDraft(
              key: generateSetupUuid(),
              title: '',
              location: null,
              weekday: null,
              startsAt: '',
              endsAt: '',
              validFrom: currentSemester?.startsOn,
              validUntil: currentSemester?.endsOn,
            ),
          ]),
    summary: (index) {
      final c = commitments[index];
      final when = [
        days[c.weekday] ?? 'Choose a day',
        if (c.startsAt.isNotEmpty || c.endsAt.isNotEmpty)
          '${c.startsAt}\u2013${c.endsAt}',
        if (c.status == IntakeCommitmentStatus.archived) 'Archived',
      ];
      return (
        c.title.trim().isEmpty ? 'Commitment ${index + 1}' : c.title,
        when.join(' \u00b7 '),
      );
    },
    editor: (index) {
      final c = commitments[index];
      Widget time(bool start) => TextFormField(
        key: ValueKey('commitment-${start ? 'start' : 'end'}-${c.key}'),
        initialValue: start ? c.startsAt : c.endsAt,
        keyboardType: TextInputType.datetime,
        decoration: _plain(
          start ? 'Starts' : 'Ends',
          hint: 'HH:mm',
          icon: AppIcons.schedule,
        ),
        onChanged: (v) => _replace(
          index,
          start ? c.copyWith(startsAt: v) : c.copyWith(endsAt: v),
        ),
      );
      Widget date(bool start) => _DateAction(
        key: ValueKey('commitment-valid-${start ? 'from' : 'until'}-${c.key}'),
        label: start ? 'Valid from' : 'Valid until',
        value: start ? c.validFrom : c.validUntil,
        onTap: () => _pickValidityDate(context, index, pickStart: start),
      );
      return _Panel(
        rows: [
          _EntryTitle(
            TextFormField(
              key: ValueKey('commitment-title-${c.key}'),
              initialValue: c.title,
              maxLines: null,
              keyboardType: TextInputType.text,
              textInputAction: TextInputAction.done,
              decoration: _plain('Title', icon: AppIcons.eventNoteOutlined),
              onChanged: (v) => _replace(index, c.copyWith(title: v)),
            ),
            remove: () => onChanged([...commitments]..removeAt(index)),
            duplicate: IconButton(
              key: ValueKey('commitment-duplicate-${c.key}'),
              tooltip: 'Duplicate for another day',
              icon: const Icon(AppIcons.copyOutlined, size: 19),
              onPressed: commitments.length >= 10
                  ? null
                  : () => onChanged(
                      [...commitments]..insert(
                        index + 1,
                        c.copyWith(key: generateSetupUuid(), weekday: null),
                      ),
                    ),
            ),
          ),
          _ChoiceRow<int?>(
            label: 'Weekday',
            icon: AppIcons.calendarTodayOutlined,
            value: c.weekday,
            items: const {null: 'Choose day', ...days},
            select: (v) => _replace(index, c.copyWith(weekday: v)),
          ),
          _Pair(time(true), time(false)),
          _SetupDisclosure(
            title: 'Location, dates & status',
            icon: AppIcons.tuneOutlined,
            summary: c.status == IntakeCommitmentStatus.archived
                ? 'Archived'
                : null,
            initiallyExpanded:
                c.validFrom != null ||
                c.validUntil != null ||
                (c.location?.trim().isNotEmpty ?? false) ||
                c.status == IntakeCommitmentStatus.archived,
            children: [
              TextFormField(
                key: ValueKey('commitment-location-${c.key}'),
                initialValue: c.location,
                maxLines: null,
                keyboardType: TextInputType.text,
                textInputAction: TextInputAction.done,
                decoration: _plain('Location optional'),
                onChanged: (v) => _replace(index, c.copyWith(location: v)),
              ),
              const Divider(height: 1),
              _Pair(date(true), date(false)),
              if (c.validFrom != null || c.validUntil != null)
                TextButton(
                  key: ValueKey('commitment-clear-validity-${c.key}'),
                  onPressed: () => _replace(
                    index,
                    c.copyWith(validFrom: null, validUntil: null),
                  ),
                  child: const Text('Clear dates'),
                ),
              const Divider(height: 1),
              _ChoiceRow(
                label: 'Commitment status',
                icon: AppIcons.checkCircleOutline,
                value: c.status,
                items: {
                  for (final s in IntakeCommitmentStatus.values)
                    s: _statusLabel(s.name),
                },
                select: (v) => _replace(index, c.copyWith(status: v)),
              ),
            ],
          ),
        ],
      );
    },
  );
  void _replace(int index, IntakeCommitmentDraft value) {
    final updated = [...commitments];
    updated[index] = value;
    onChanged(updated);
  }

  Future<void> _pickValidityDate(
    BuildContext context,
    int index, {
    required bool pickStart,
  }) async {
    final commitment = commitments[index];
    final lowerBound = pickStart
        ? DateTime(2000)
        : commitment.validFrom ?? DateTime(2000);
    final upperBound = pickStart
        ? commitment.validUntil ?? DateTime(2100, 12, 31)
        : DateTime(2100, 12, 31);
    final initialDate =
        (pickStart
            ? commitment.validFrom ?? commitment.validUntil
            : commitment.validUntil ?? commitment.validFrom) ??
        DateTime.now();
    final selected = await showAppDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: lowerBound,
      lastDate: upperBound,
      helpText: pickStart ? 'SELECT FIRST WEEK' : 'SELECT LAST WEEK',
    );
    if (selected == null) return;
    final normalized = DateTime.utc(
      selected.year,
      selected.month,
      selected.day,
    );
    _replace(
      index,
      pickStart
          ? commitment.copyWith(validFrom: normalized)
          : commitment.copyWith(validUntil: normalized),
    );
  }
}

class _NullableSelectField<T> extends StatelessWidget {
  const _NullableSelectField({
    required this.label,
    required this.icon,
    required this.value,
    required this.values,
    required this.onChanged,
  });
  final String label;
  final IconData icon;
  final T? value;
  final Map<T, String> values;
  final ValueChanged<T?> onChanged;
  @override
  Widget build(BuildContext context) => _ChoiceRow<T?>(
    label: label,
    icon: icon,
    value: value,
    items: {null: 'None', ...values},
    select: onChanged,
  );
}

// Flat rows share a single glass surface. Long labels stack on small displays.
InputDecoration _plain(String label, {String? hint, IconData? icon}) =>
    InputDecoration(
      labelText: label,
      hintText: hint,
      counterText: '',
      filled: false,
      isDense: true,
      prefixIcon: icon == null ? null : Icon(icon, size: 19),
      prefixIconConstraints: const BoxConstraints(minWidth: 32),
      floatingLabelBehavior: hint == null
          ? FloatingLabelBehavior.auto
          : FloatingLabelBehavior.always,
      contentPadding: const EdgeInsets.symmetric(vertical: 13, horizontal: 2),
      border: InputBorder.none,
      enabledBorder: InputBorder.none,
      disabledBorder: InputBorder.none,
      focusedBorder: InputBorder.none,
    );

class _Panel extends StatelessWidget {
  const _Panel({required this.rows});
  final List<Widget> rows;
  @override
  Widget build(BuildContext context) => AppSurface(
    radius: AppRadii.xl,
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, row) in rows.indexed) ...[
          if (i > 0) const Divider(height: 1),
          row,
        ],
      ],
    ),
  );
}

class _Pair extends StatelessWidget {
  const _Pair(this.first, this.second);
  final Widget first, second;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (_, c) {
      if (c.maxWidth < 258 || MediaQuery.textScalerOf(context).scale(16) > 20) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [first, const Divider(height: 1), second],
        );
      }
      return Row(
        children: [
          Expanded(child: first),
          const SizedBox(width: 16),
          Expanded(child: second),
        ],
      );
    },
  );
}

class _ChoiceRow<T> extends StatefulWidget {
  const _ChoiceRow({
    super.key,
    required this.label,
    required this.icon,
    required this.value,
    required this.items,
    required this.select,
  });
  final String label;
  final IconData icon;
  final T value;
  final Map<T, String> items;
  final ValueChanged<T> select;

  @override
  State<_ChoiceRow<T>> createState() => _ChoiceRowState<T>();
}

class _ChoiceRowState<T> extends State<_ChoiceRow<T>> {
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final label = widget.label;
    final entries = widget.items.entries.toList();
    final index = entries.indexWhere((e) => e.key == widget.value);
    final name = widget.items[widget.value] ?? widget.value.toString();
    Future<void> openMenu() async {
      final row = context.findRenderObject()! as RenderBox;
      final overlay =
          Navigator.of(context).overlay!.context.findRenderObject()!
              as RenderBox;
      final rtl = Directionality.of(context) == TextDirection.rtl;
      // Anchor the popup to the chevron, even when the row spans the
      // center of the screen. The whole row remains a single tap target.
      RelativeRect anchor() {
        final edge = Offset(rtl ? 0 : row.size.width, row.size.height + 3);
        final point = row.localToGlobal(edge, ancestor: overlay);
        return RelativeRect.fromSize(point & Size.zero, overlay.size);
      }

      var position = anchor();
      final viewport = MediaQuery.sizeOf(context);
      final below =
          overlay.size.height -
          position.top -
          MediaQuery.paddingOf(context).bottom -
          10;
      final limit = below >= 200 ? below : viewport.height * .55;
      final selected = await showMenu<int>(
        context: context,
        semanticLabel: label,
        positionBuilder: (_, _) {
          if (row.attached && overlay.attached && row.hasSize) {
            position = anchor();
          }
          return position;
        },
        clipBehavior: Clip.antiAlias,
        initialValue: index < 0 ? null : index,
        constraints: BoxConstraints(
          minWidth: 156,
          maxWidth: 280,
          maxHeight: limit.clamp(144.0, 400.0),
        ),
        popUpAnimationStyle: MediaQuery.disableAnimationsOf(context)
            ? AnimationStyle.noAnimation
            : AnimationStyle(duration: context.motionTokens.state),
        menuPadding: const EdgeInsets.symmetric(vertical: 4),
        elevation: 2,
        color: context.visualTokens.surfaceRaised,
        shadowColor: context.visualTokens.shadow,
        shape: RoundedRectangleBorder(
          side: BorderSide(color: colors.onSurface.withValues(alpha: .12)),
          borderRadius: BorderRadius.circular(AppRadii.lg),
        ),
        items: [
          for (final (i, e) in entries.indexed)
            PopupMenuItem<int>(
              value: i,
              height: 48,
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      e.value,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ),
                  const SizedBox(width: 8),
                  if (i == index)
                    Icon(AppIcons.check, size: 17, color: colors.primary)
                  else
                    const SizedBox(width: 17),
                ],
              ),
            ),
        ],
      );
      if (!mounted || selected == null) return;
      // Text edits may rebuild the draft while the menu is open. Apply
      // the selected key through the latest callback, never a stale draft.
      final key = entries[selected].key;
      if (key != widget.value && widget.items.containsKey(key)) {
        widget.select(key);
      }
    }

    return Semantics(
      button: true,
      child: InkWell(
        onTap: openMenu,
        borderRadius: BorderRadius.circular(AppRadii.md),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 52),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Row(
              children: [
                Icon(widget.icon, size: 19, color: colors.primary),
                const SizedBox(width: 11),
                Expanded(
                  child: Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    spacing: 10,
                    runSpacing: 3,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        label,
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                      Text(
                        name,
                        style: Theme.of(
                          context,
                        ).textTheme.titleSmall?.copyWith(color: colors.primary),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                Icon(
                  AppIcons.expandMore,
                  size: 16,
                  color: colors.onSurfaceVariant,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AddRow extends StatelessWidget {
  const _AddRow(this.label, this.action, {super.key});
  final String label;
  final VoidCallback? action;
  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.centerLeft,
    child: TextButton.icon(
      onPressed: action,
      icon: const Icon(AppIcons.add, size: 19),
      label: Text(label),
    ),
  );
}

/// Only the expanded item's controls are mounted. Stable draft ids keep edits
/// attached to the correct item across insertion, deletion and duplication.
class _EntryList extends StatefulWidget {
  const _EntryList({
    required this.ids,
    required this.summary,
    required this.editor,
    required this.add,
    required this.label,
    required this.note,
  });
  final List<String> ids;
  final (String, String) Function(int) summary;
  final Widget Function(int) editor;
  final VoidCallback? add;
  final String label, note;
  @override
  State<_EntryList> createState() => _EntryListState();
}

class _EntryListState extends State<_EntryList> {
  String? active;
  final anchor = GlobalKey();
  @override
  void initState() {
    super.initState();
    active = widget.ids.firstOrNull;
  }

  @override
  void didUpdateWidget(_EntryList oldWidget) {
    super.didUpdateWidget(oldWidget);
    final added = widget.ids
        .where((id) => !oldWidget.ids.contains(id))
        .firstOrNull;
    if (added != null) {
      active = added;
      _reveal();
    } else if (active != null && !widget.ids.contains(active)) {
      active = widget.ids.lastOrNull;
    }
  }

  void _reveal() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final target = anchor.currentContext;
      if (target != null) Scrollable.ensureVisible(target, alignment: .12);
    });
  }

  @override
  Widget build(BuildContext context) {
    final ids = widget.ids;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          widget.note,
          style: Theme.of(
            context,
          ).textTheme.bodyMedium?.copyWith(color: _SetupColors.muted(context)),
        ),
        const SizedBox(height: 12),
        for (final (i, id) in ids.indexed) ...[
          if (id == active)
            KeyedSubtree(
              key: ValueKey(id),
              child: Column(
                children: [
                  SizedBox(key: anchor, height: 1),
                  widget.editor(i),
                ],
              ),
            )
          else
            _summary(i, id),
          const SizedBox(height: 6),
        ],
        _AddRow(widget.label, widget.add),
      ],
    );
  }

  Widget _summary(int i, String id) {
    final (title, details) = widget.summary(i);
    return Material(
      key: ValueKey('summary-$id'),
      color: Theme.of(context).colorScheme.onSurface.withValues(alpha: .045),
      borderRadius: BorderRadius.circular(AppRadii.lg),
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.lg),
        ),

        title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
        subtitle: Text(
          details,
          style: Theme.of(
            context,
          ).textTheme.bodySmall?.copyWith(color: _SetupColors.muted(context)),
        ),
        trailing: const Icon(AppIcons.editOutlined, size: 18),
        onTap: () {
          setState(() => active = id);
          _reveal();
        },
      ),
    );
  }
}

class _EntryTitle extends StatelessWidget {
  const _EntryTitle(this.field, {required this.remove, this.duplicate});
  final Widget field;
  final VoidCallback remove;
  final Widget? duplicate;
  @override
  Widget build(BuildContext context) {
    final actions = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        ?duplicate,
        IconButton(
          onPressed: remove,
          tooltip: 'Remove from setup',
          icon: const Icon(AppIcons.deleteOutline, size: 19),
        ),
      ],
    );
    return LayoutBuilder(
      builder: (_, c) =>
          (c.maxWidth < 278 && duplicate != null ||
              MediaQuery.textScalerOf(context).scale(16) > 22)
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [field, actions],
            )
          : Row(
              children: [
                Expanded(child: field),
                actions,
              ],
            ),
    );
  }
}

class _DateAction extends StatelessWidget {
  const _DateAction({
    super.key,
    required this.label,
    required this.value,
    required this.onTap,
  });
  final String label;
  final DateTime? value;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => TextButton(
    style: TextButton.styleFrom(
      alignment: Alignment.centerLeft,
      padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.sm),
      ),
    ),
    onPressed: onTap,
    child: Row(
      children: [
        const Icon(AppIcons.calendarTodayOutlined, size: 18),
        const SizedBox(width: 9),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: Theme.of(context).textTheme.labelSmall),
              Text(value == null ? 'Not set' : _dateLabel(value!)),
            ],
          ),
        ),
      ],
    ),
  );
}

class _EditorHeading extends StatelessWidget {
  const _EditorHeading(this.icon, this.title);
  final IconData icon;
  final String title;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(
      children: [
        Icon(icon, size: 20, color: Theme.of(context).colorScheme.primary),
        const SizedBox(width: 10),
        Expanded(
          child: Text(title, style: Theme.of(context).textTheme.titleMedium),
        ),
      ],
    ),
  );
}

class _SetupSurface extends StatelessWidget {
  const _SetupSurface({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border.all(color: context.visualTokens.outlineSoft),
        borderRadius: BorderRadius.circular(AppRadii.xl),
      ),
      position: DecorationPosition.foreground,
      child: AppSurface(
        variant: AppSurfaceVariant.subtle,
        radius: AppRadii.xl,
        child: child,
      ),
    );
  }
}

class _LoadingSetupPage extends StatelessWidget {
  const _LoadingSetupPage({required this.editing});

  final bool editing;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: editing
          ? AppBar(title: const Text('Setup and commitments'))
          : null,
      body: const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: AppSpacing.md),
            Text('Loading saved setup...'),
          ],
        ),
      ),
    );
  }
}

class _SetupLoadErrorPage extends StatelessWidget {
  const _SetupLoadErrorPage({
    required this.editing,
    required this.error,
    required this.onRetry,
  });

  final bool editing;
  final Object? error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: editing
          ? AppBar(
              title: const Text('Setup and commitments'),
              leading: IconButton(
                onPressed: () => context.go(AppRoutes.settings),
                icon: const Icon(AppIcons.arrowBack),
              ),
            )
          : null,
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: _SetupSurface(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(AppIcons.cloudOffOutlined, size: 40),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    'Could not load setup',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    setupUserMessage(
                      error,
                      operation: SetupFailureOperation.load,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  FilledButton.icon(
                    onPressed: onRetry,
                    icon: const Icon(AppIcons.refresh),
                    label: const Text('Retry setup load'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PendingSetupNotice extends StatelessWidget {
  const _PendingSetupNotice({
    required this.requestId,
    required this.retryLocked,
  });

  final String? requestId;
  final bool retryLocked;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            retryLocked
                ? 'Setup save could not be confirmed'
                : 'Finish saving Setup',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: AppSpacing.xs),
          JourneyNotice(
            isError: false,
            message: retryLocked
                ? 'Your answers are still here and locked for a safe retry. Retry unchanged or load the latest saved Setup.'
                : 'Your previous save may have worked. These answers stay locked until the app can confirm the result safely.',
          ),
          if (requestId != null)
            Material(
              type: MaterialType.transparency,
              child: ExpansionTile(
                tilePadding: EdgeInsets.zero,
                title: const Text('Technical details'),
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Save reference ${requestId!.length > 8 ? requestId!.substring(0, 8) : requestId}…',
                      style: Theme.of(context).textTheme.labelSmall,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

List<String> _listFromText(String value) {
  return value
      .split(RegExp(r'[\n,]'))
      .map((item) => item.trim())
      .where((item) => item.isNotEmpty)
      .toList(growable: false);
}

String _statusLabel(String value) {
  if (value.isEmpty) {
    return value;
  }
  return '${value[0].toUpperCase()}${value.substring(1)}';
}

String _dateLabel(DateTime value) => DateFormat.yMMMd().format(value);

class _SetupColors {
  const _SetupColors._();

  static Color muted(BuildContext context) =>
      context.visualTokens.textSecondary;
}
