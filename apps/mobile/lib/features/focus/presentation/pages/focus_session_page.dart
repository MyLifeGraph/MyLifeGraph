import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:my_life_graph/core/constants/app_radii.dart';
import 'package:my_life_graph/core/theme/app_icons.dart';

import '../../../../composition/focus_session_providers.dart';
import '../../../../composition/profile_local_date_providers.dart';
import '../../../../core/time/profile_timezone.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/navigation/app_routes.dart';
import '../../../../core/network/api_failure.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_page.dart';
import '../../../../core/widgets/app_surface.dart';
import '../../application/focus_session_controller.dart';
import '../../application/focus_timer_gateway.dart';
import '../../domain/focus_session.dart';
import '../../../focus_protection/domain/focus_protection.dart';
import '../../../focus_protection/domain/phone_lock.dart';
import '../../../focus_protection/application/phone_lock_gateway.dart';
import '../../../focus_protection/application/focus_protection_gateway.dart';
import '../widgets/focus_reflection_sheet.dart';
import '../widgets/focus_time_sheet.dart';

export '../../../../composition/focus_session_providers.dart'
    show
        focusSessionPageDataSourceProvider,
        focusStudySettingsDataSourceProvider;

class FocusSessionPage extends ConsumerStatefulWidget {
  const FocusSessionPage({
    super.key,
    this.initialTargetKind,
    this.initialTargetId,
    this.initialPlannedMinutes,
    this.initialRecoveryMinutes,
    this.initialSourceKind,
    this.initialSourceBlockId,
    this.initialSessionId,
  });

  final FocusTargetKind? initialTargetKind;
  final String? initialTargetId;
  final int? initialPlannedMinutes;
  final int? initialRecoveryMinutes;
  final FocusScheduleSourceKind? initialSourceKind;
  final String? initialSourceBlockId;
  final String? initialSessionId;

  @override
  ConsumerState<FocusSessionPage> createState() => _FocusSessionPageState();
}

class _FocusSessionPageState extends ConsumerState<FocusSessionPage>
    with WidgetsBindingObserver {
  bool _wasBackgrounded = false;
  PhoneLockOptions? _phoneLockOptions;
  bool _startingPhoneFocus = false;
  String? _phoneLockError, _pendingPhoneSessionId;
  FocusSessionLaunch get _launch => FocusSessionLaunch(
    initialTargetKind: widget.initialTargetKind,
    initialTargetId: widget.initialTargetId,
    initialPlannedMinutes: widget.initialPlannedMinutes,
    initialRecoveryMinutes: widget.initialRecoveryMinutes,
    initialSourceKind: widget.initialSourceKind,
    initialSourceBlockId: widget.initialSourceBlockId,
    initialSessionId: widget.initialSessionId,
  );

  FocusSessionController get _controller =>
      ref.read(focusSessionControllerProvider(_launch).notifier);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    Future.microtask(_load);
  }

  @override
  void didUpdateWidget(covariant FocusSessionPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialTargetKind == widget.initialTargetKind &&
        oldWidget.initialTargetId == widget.initialTargetId &&
        oldWidget.initialPlannedMinutes == widget.initialPlannedMinutes &&
        oldWidget.initialRecoveryMinutes == widget.initialRecoveryMinutes &&
        oldWidget.initialSourceKind == widget.initialSourceKind &&
        oldWidget.initialSourceBlockId == widget.initialSourceBlockId &&
        oldWidget.initialSessionId == widget.initialSessionId) {
      return;
    }
    Future.microtask(_load);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused || state == AppLifecycleState.hidden) {
      _wasBackgrounded = true;
    } else if (state == AppLifecycleState.resumed) {
      _controller.tick();
      final revalidate = _wasBackgrounded;
      _wasBackgrounded = false;
      if (revalidate && !ref.read(focusSessionControllerProvider(_launch)).isSaving) {
        unawaited(_load());
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = focusSessionControllerProvider(_launch);
    ref.watch(provider.select((state) => state.contentIdentity));
    final state = ref.read(provider);
    return AppPage(
      title: 'Focus session',
      compactHeader: true,
      backFallback: AppRoutes.quickAction,
      onRefresh: () async {
        if (!state.isLoading && !state.isSaving && !_startingPhoneFocus) {
          await _load();
        }
      },
      children: [
        if (state.isLoading && state.active == null)
          const AppCard(
            child: Center(
              child: Padding(
                padding: EdgeInsets.all(AppSpacing.lg),
                child: CircularProgressIndicator(),
              ),
            ),
          )
        else if (state.loadError != null)
          _FocusLoadErrorCard(message: state.loadError!, onRetry: _load)
        else if (state.active != null) ...[
          _ActiveFocusCard(
            session: state.active!,
            target: state.targetFor(state.active!),
            launch: _launch,
            isSaving: state.isSaving || state.isLoading,
            onFinish: _finish,
            onAbandon: _abandon,
          ),
          if (state.protectionStatus?.platformSupported == true)
            _ActiveFocusProtectionCard(
              status: state.protectionStatus!,
              sessionId: state.active!.id,
              isBusy: state.isChangingProtection || state.isLoading,
              onEmergencyRelease: _emergencyRelease,
            ),
          if (ref.watch(focusProtectionPlatformSupportedProvider))
            AppCard(
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(AppIcons.deviceMobile),
                    title: const Text('Phone lock'),
                    subtitle: const Text('Review device lock'),
                    trailing: const Icon(AppIcons.chevronRight),
                    onTap: () => context.push(AppRoutes.phoneLock),
                  ),
                  if (_phoneLockError != null) ...[
                    Text(_phoneLockError!),
                    TextButton(
                      onPressed: _startingPhoneFocus || state.isLoading
                          ? null
                          : _retryPhoneLock,
                      child: const Text('Retry Phone lock'),
                    ),
                  ],
                ],
              ),
            ),
        ] else if (state.recoveryEndsAt?.isAfter(state.clockNow) == true)
          _RecoveryCard(
            endsAt: state.recoveryEndsAt!,
            launch: _launch,
            onSkip: _controller.skipRecovery,
          )
        else ...[
          if (state.scheduledContext == null &&
              state.studySetupStatus == StudySetupLoadStatus.unavailable &&
              !state.continueWithoutStudySetup)
            _StudySetupUnavailableCard(
              onRetry: _controller.retryStudySettings,
              onContinue: _controller.continueWithoutSavedStudySetup,
            ),
          _StartFocusCard(
            openEnded: state.openEnded,
            onOpenEnd: _controller.selectOpenEnd,
            plannedMinutes: state.plannedMinutes,
            recoveryMinutes: state.recoveryMinutes,
            suggestion: FocusPreferenceSuggestion.fromSessions(state.recent),
            targets: state.targets,
            selectedTargetValue: state.selectedTargetValue,
            isSaving: state.isSaving,
            startEnabled: state.canStart && !_startingPhoneFocus,
            scheduledContext: state.scheduledContext,
            inlineError:
                state.startConflictMessage ??
                (state.scheduledContext?.canStart == false
                    ? _focusStartBlockingText(
                        state.scheduledContext!.blockingReason,
                      )
                    : null),
            onDurationChanged: _controller.setPlannedMinutes,
            onCustomDuration: _chooseCustomDuration,
            onTargetChanged: _controller.selectTarget,
            onStart: _start,
            phoneLockControl:
                !ref.watch(focusProtectionPlatformSupportedProvider)
                ? null
                : AppSurface(
                    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
                    child: ListTile(
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                      leading: const Icon(AppIcons.deviceMobile),
                      title: const Text('Phone lock'),
                      subtitle: Text(
                        _phoneLockOptions == null
                            ? 'Off'
                            : _phoneLockOptions!.mode == 'nfc'
                            ? 'NFC chip'
                            : state.openEnded
                            ? '${_phoneLockOptions!.minutes} min · Separate timer'
                            : '${state.plannedMinutes} min · Session timer',
                      ),
                      trailing: const Icon(AppIcons.chevronRight),
                      onTap: state.isSaving || _startingPhoneFocus
                          ? null
                          : () => _configurePhoneLock(state.openEnded ? null : state.plannedMinutes),
                    ),
                  ),
          ),
        ],
        if (!state.isLoading && state.loadError == null)
          _FocusHistoryCard(
            sessions: state.recent,
            reflections: state.reflections,
            reflectionDataAvailable: state.reflectionDataAvailable,
            onRate: _openReflection,
            onCorrectTime: (session) => showDialog<void>(
              context: context,
              barrierDismissible: false,
              builder: (_) => FocusTimeSheet(
                minutes: session.actualMinutes ?? 0,
                onSave: (minutes, requestId) => _controller.correctTime(
                  session: session,
                  minutes: minutes,
                  requestId: requestId,
                ),
              ),
            ),
          ),
      ],
    );
  }

  Future<void> _load() async {
    final result = await _controller.load();
    final reflection = result.initialReflection;
    if (reflection == null || !mounted) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_openReflection(reflection));
    });
  }

  Future<void> _chooseCustomDuration() async {
    final state = ref.read(focusSessionControllerProvider(_launch));
    final maximum = state.scheduledContext?.remainingMinutes ?? 240;
    if (maximum < 5) return;
    final initialMinutes =
        state.plannedMinutes >= 5 && state.plannedMinutes <= maximum
        ? state.plannedMinutes
        : (maximum < 25 ? maximum : 25);
    final textController = TextEditingController(text: '$initialMinutes');
    final selected = await showDialog<int>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Custom focus duration'),
        content: TextField(
          key: const ValueKey('custom-focus-duration'),
          controller: textController,
          autofocus: true,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(
            labelText: 'Minutes',
            helperText: 'Between 5 and $maximum minutes',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final value = int.tryParse(textController.text.trim());
              if (value != null && value >= 5 && value <= maximum) {
                Navigator.of(context).pop(value);
              }
            },
            child: const Text('Use duration'),
          ),
        ],
      ),
    );
    textController.dispose();
    if (selected != null && mounted) {
      _controller.setPlannedMinutes(selected);
    }
  }

  Future<void> _start() async {
    final state = ref.read(focusSessionControllerProvider(_launch));
    if (state.isSaving || !state.canStart || _startingPhoneFocus) return;
    setState(() => _startingPhoneFocus = true);
    var didStart = false;
    try {
      if (_phoneLockOptions != null) {
        try {
          final phone = await ref.read(phoneLockGatewayProvider).status();
          if (!phone.ready ||
              phone.active ||
              (_phoneLockOptions!.mode == 'nfc' &&
                  (!phone.nfcAvailable || !phone.nfcEnrolled))) {
            if (mounted) {
              _showMessage(
                'Review Phone lock permissions, chips and any active lock before starting.',
              );
            }
            return;
          }
        } catch (e) {
          if (mounted) _showMessage(phoneLockError(e));
          return;
        }
      }
      final prepared = await _confirmPreparation();
      if (prepared != true || !mounted) return;
      final result = await _controller.start();
      if (!mounted) return;
      switch (result.outcome) {
        case FocusStartOutcome.started:
          didStart = true;
          if (_phoneLockOptions != null) {
            _pendingPhoneSessionId = ref
                .read(focusSessionControllerProvider(_launch))
                .active
                ?.id;
            await _activatePhoneLock();
            if (!mounted) return;
          }
          _showMessage(
            _phoneLockError == null
                ? 'Focus session started.'
                : 'Focus started, but Phone lock did not start. Review it below.',
          );
          break;
        case FocusStartOutcome.failed:
          final conflictMessage = _focusStartErrorText(result.error!);
          final current = ref.read(focusSessionControllerProvider(_launch));
          if (current.scheduledContext != null && conflictMessage != null) {
            _controller.setStartConflictMessage(conflictMessage);
          } else {
            _showMessage(
              result.error is FocusCommandException
                  ? (result.error! as FocusCommandException).message
                  : 'Could not start focus session.',
            );
          }
          break;
        case FocusStartOutcome.ignored:
        case FocusStartOutcome.anotherSessionActive:
          break;
      }
    } finally {
      if (mounted) {
        setState(() => _startingPhoneFocus = false);
        if (didStart) {
          unawaited(ref.read(focusTimerGatewayProvider).requestPermission());
        }
      }
    }
  }

  Future<void> _configurePhoneLock(int? minutes) async {
    final result = await context.push<Object?>(
      AppRoutes.phoneLock,
      extra: PhoneLockLaunch(
        focusMinutes: minutes,
        options: _phoneLockOptions?.copyWith(minutes: minutes),
      ),
    );
    if (!mounted) return;
    if (result is PhoneLockOptions) setState(() => _phoneLockOptions = result);
    if (result == false) setState(() => _phoneLockOptions = null);
  }

  Future<void> _activatePhoneLock() async {
    final active = ref.read(focusSessionControllerProvider(_launch)).active;
    final options = _phoneLockOptions;
    if (active == null ||
        active.id != _pendingPhoneSessionId ||
        options == null) {
      return;
    }
    try {
      final phone = await ref
          .read(phoneLockGatewayProvider)
          .start(
            active.plannedMinutes == null ? options : options.copyWith(minutes: active.plannedMinutes),
            'focus-${active.id}',
            focusEndsAt: active.plannedMinutes == null ? null : active.startedAt.add(
              Duration(minutes: active.plannedMinutes!),
            ),
          );
      if (!phone.active) {
        throw const FormatException('Phone lock did not start.');
      }
      if (mounted) {
        setState(() {
          _phoneLockError = null;
          _phoneLockOptions = null;
          _pendingPhoneSessionId = null;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(
          () => _phoneLockError =
              'Focus is running; Phone lock did not start. ${phoneLockError(e)}',
        );
      }
    }
  }

  Future<void> _retryPhoneLock() async {
    if (_startingPhoneFocus) return;
    setState(() => _startingPhoneFocus = true);
    try {
      await _activatePhoneLock();
    } finally {
      if (mounted) setState(() => _startingPhoneFocus = false);
    }
  }

  Future<void> _finish() async {
    final result = await _controller.finish(
      onCommitted: (finished, protectionConfirmed) async {
        if (!mounted) return;
        final focusMessage = finished.recoveryMinutes > 0
            ? 'Focus session finished. Recovery started; linked actions were not completed automatically.'
            : 'Focus session finished. Linked tasks and habits were not completed automatically.';
        _showMessage(
          protectionConfirmed
              ? focusMessage
              : '$focusMessage Android cleanup could not be confirmed; local expiry and the next device reconciliation will retry it.',
        );
        await _maybePromptForReflection(finished);
      },
    );
    if (mounted && result.error != null) {
      _showMessage(
        result.error is FocusCommandException
            ? (result.error! as FocusCommandException).message
            : 'Could not finish focus session.',
      );
    }
  }

  Future<bool?> _confirmPreparation() {
    final items =
        ref
            .read(focusSessionControllerProvider(_launch))
            .studySettings
            ?.preparationItems
            .where((item) => item.active)
            .toList(growable: false) ??
        const <FocusPreparationItem>[];
    if (items.isEmpty) {
      return Future.value(true);
    }
    return showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Prepare to focus'),
        content: SizedBox(
          width: 520,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final item in items)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: AppSpacing.xs,
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('•'),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(child: Text(item.label)),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
        actions: [
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: const Text('Cancel'),
              ),
              const SizedBox(width: AppSpacing.sm),
              Flexible(
                child: FilledButton(
                  key: const ValueKey('focus-preparation-start'),
                  onPressed: () => Navigator.of(dialogContext).pop(true),
                  child: const Text('Ready & start'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _abandon() async {
    final state = ref.read(focusSessionControllerProvider(_launch));
    if (state.active == null || state.isSaving) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Abandon focus session?'),
        content: const Text(
          'Elapsed time will be kept, but this block will be marked abandoned.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Keep focusing'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Abandon session'),
          ),
        ],
      ),
    );
    if (confirmed != true ||
        !mounted ||
        !_canConfirmActiveSession(state.active!.id)) {
      return;
    }
    final result = await _controller.abandon(
      onCommitted: (abandoned, protectionConfirmed) async {
        if (!mounted) return;
        _showMessage(
          protectionConfirmed
              ? 'Focus session abandoned.'
              : 'Focus session abandoned. Android cleanup could not be confirmed; local expiry and the next device reconciliation will retry it.',
        );
        await _maybePromptForReflection(abandoned);
      },
    );
    if (mounted && result.error != null) {
      _showMessage(
        result.error is FocusCommandException
            ? (result.error! as FocusCommandException).message
            : 'Could not abandon focus session.',
      );
    }
  }

  Future<void> _emergencyRelease() async {
    final state = ref.read(focusSessionControllerProvider(_launch));
    if (state.active == null || state.isChangingProtection) return;
    final confirmed =
        await showDialog<bool>(
          context: context,
          barrierDismissible: false,
          builder: (_) => const _EmergencyReleaseDialog(),
        ) ??
        false;
    if (!confirmed || !mounted || !_canConfirmActiveSession(state.active!.id)) {
      return;
    }
    final result = await _controller.emergencyRelease();
    if (!mounted || !result.accepted) return;
    _showMessage(
      result.released
          ? 'Device protection released. This Focus session remains active and will not be protected again.'
          : 'Could not release Android protection. Try again.',
    );
  }

  bool _canConfirmActiveSession(String sessionId) {
    final current = ref.read(focusSessionControllerProvider(_launch));
    if (current.active?.id != sessionId ||
        current.isLoading ||
        current.loadError != null ||
        current.isSaving ||
        current.isChangingProtection) {
      _showMessage('Focus changed or is refreshing. Review it and try again.');
      return false;
    }
    return true;
  }

  Future<void> _maybePromptForReflection(FocusSession session) async {
    final state = ref.read(focusSessionControllerProvider(_launch));
    if (!state.reflectionPromptEnabled ||
        !state.reflectionDataAvailable ||
        !mounted) {
      return;
    }
    await _openReflection(session);
  }

  Future<void> _openReflection(FocusSession session) async {
    if (session.isActive || !mounted) return;
    final existing = ref
        .read(focusSessionControllerProvider(_launch))
        .reflections[session.id];
    final outcome = await showFocusReflectionSheet(
      context: context,
      session: session,
      existing: existing,
      onSave: (draft) async {
        return _controller.saveReflection(
          session: session,
          draft: draft,
          existing: existing,
        );
      },
      onDelete: (reflection) async {
        await _controller.deleteReflection(
          session: session,
          reflection: reflection,
        );
      },
    );
    if (!mounted) return;
    switch (outcome) {
      case FocusReflectionSheetOutcome.saved:
        _showMessage('Focus reflection saved.');
        break;
      case FocusReflectionSheetOutcome.deleted:
        _showMessage('Focus reflection deleted.');
        break;
      case FocusReflectionSheetOutcome.skipped:
      case null:
        break;
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
  }
}

class _FocusLoadErrorCard extends StatelessWidget {
  const _FocusLoadErrorCard({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(message, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: AppSpacing.sm),
          const Text(
            'Your saved Focus state was not changed. Check your connection '
            'and try again.',
          ),
          const SizedBox(height: AppSpacing.md),
          OutlinedButton.icon(
            onPressed: onRetry,
            icon: const Icon(AppIcons.refresh),
            label: const Text('Retry'),
          ),
        ],
      ),
    );
  }
}

class _StartFocusCard extends ConsumerWidget {
  const _StartFocusCard({
    required this.plannedMinutes,
    this.openEnded = false,
    this.onOpenEnd,
    required this.recoveryMinutes,
    required this.suggestion,
    required this.targets,
    required this.selectedTargetValue,
    required this.isSaving,
    required this.startEnabled,
    required this.scheduledContext,
    required this.inlineError,
    required this.onDurationChanged,
    required this.onCustomDuration,
    required this.onTargetChanged,
    required this.onStart,
    this.phoneLockControl,
  });

  final int plannedMinutes;
  final bool openEnded;
  final VoidCallback? onOpenEnd;
  final int recoveryMinutes;
  final FocusPreferenceSuggestion? suggestion;
  final List<FocusTargetOption> targets;
  final String? selectedTargetValue;
  final bool isSaving;
  final bool startEnabled;
  final FocusStartContext? scheduledContext;
  final String? inlineError;
  final ValueChanged<int> onDurationChanged;
  final VoidCallback onCustomDuration;
  final ValueChanged<String?> onTargetChanged;
  final VoidCallback onStart;
  final Widget? phoneLockControl;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final maximum = scheduledContext?.remainingMinutes ?? 240;
    final durations = <int>{
      25,
      50,
      90,
      plannedMinutes,
      if (suggestion != null) suggestion!.durationMinutes,
    }.where((minutes) => minutes >= 5 && minutes <= maximum).toList()..sort();
    final hasSelectedDuration = durations.contains(plannedMinutes);
    final selectedTargetExists =
        selectedTargetValue == null ||
        targets.any((target) => target.value == selectedTargetValue);
    final visibleSelectedTarget = selectedTargetExists
        ? selectedTargetValue
        : null;
    final canStartNow =
        startEnabled &&
        inlineError == null &&
        (openEnded || hasSelectedDuration) &&
        selectedTargetExists;
    return LayoutBuilder(
      builder: (context, constraints) {
        final isMobile = constraints.maxWidth < 620;
        return AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Start a focus block',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              if (scheduledContext != null) ...[
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Planned '
                  '${_focusClock(ref, scheduledContext!.originalStartsAt, includeDate: true)}–'
                  '${_focusClock(ref, scheduledContext!.originalEndsAt)} · '
                  '${scheduledContext!.remainingMinutes} min remaining',
                  key: const ValueKey('focus-scheduled-origin'),
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: AppSpacing.xs),
                if (canStartNow)
                  const Text(
                    'This session starts now. Its actual timestamps are used for progress and reflection.',
                  ),
              ],
              if (openEnded || hasSelectedDuration) ...[
                const SizedBox(height: AppSpacing.sm),
                Text(
                  openEnded ? 'No time limit' :
                    '$plannedMinutes min focus${recoveryMinutes > 0 ? ' + $recoveryMinutes min recovery' : ''}',
                  key: const ValueKey('focus-rhythm-summary'),
                  style: Theme.of(context).textTheme.titleSmall,
                ),
              ],
              if (durations.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.md),
                if (isMobile || scheduledContext == null)
                  _MobileDurationGrid(
                    openEnded: openEnded,
                    onOpenEnd: scheduledContext == null ? onOpenEnd : null,
                    presets: const [25, 45, 50, 90]
                        .where((minutes) => minutes >= 5 && minutes <= maximum)
                        .toList(),
                    plannedMinutes: plannedMinutes,
                    isSaving: isSaving,
                    onDurationChanged: onDurationChanged,
                    onCustomDuration: onCustomDuration,
                  )
                else ...[
                  SegmentedButton<int>(
                    emptySelectionAllowed: !hasSelectedDuration,
                    segments: [
                      for (final minutes in durations)
                        ButtonSegment(
                          value: minutes,
                          label: Text('$minutes min'),
                        ),
                    ],
                    selected: hasSelectedDuration
                        ? {plannedMinutes}
                        : const <int>{},
                    onSelectionChanged: isSaving
                        ? null
                        : (values) {
                            if (values.isNotEmpty) {
                              onDurationChanged(values.single);
                            }
                          },
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      onPressed: isSaving ? null : onCustomDuration,
                      icon: const Icon(AppIcons.tune),
                      label: const Text('Custom duration'),
                    ),
                  ),
                ],
              ],
              if (suggestion != null && scheduledContext == null) ...[
                const SizedBox(height: AppSpacing.sm),
                Container(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: BoxDecoration(
                    color: Theme.of(
                      context,
                    ).colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(AppRadii.sm),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(AppIcons.insightsOutlined, size: 20),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text(
                          'Your ${suggestion!.evidenceSessions} recent completed sessions cluster around '
                          '${suggestion!.durationMinutes} minutes. '
                          'This is a suggestion, not an automatic setting.',
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.md),
              DropdownButtonFormField<String?>(
                key: ValueKey('focus-target-selector-$visibleSelectedTarget'),
                initialValue: visibleSelectedTarget,
                isExpanded: true,
                // Keep the popup inside the usable viewport, including system bars
                // and the keyboard; all options remain reachable by scrolling.
                menuMaxHeight:
                    (MediaQuery.sizeOf(context).height -
                            MediaQuery.paddingOf(context).vertical -
                            MediaQuery.viewInsetsOf(context).bottom -
                            96)
                        .clamp(48.0, 320.0),
                decoration: InputDecoration(
                  labelText: scheduledContext == null
                      ? 'Link task or habit (optional)'
                      : 'Linked planned task',
                ),
                items: [
                  const DropdownMenuItem<String?>(
                    value: null,
                    child: Text(
                      'Focus block (normal)',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  ...targets.map(
                    (target) => DropdownMenuItem<String?>(
                      value: target.value,
                      child: Text(
                        _focusTargetDisplayLabel(target),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ],
                onChanged: isSaving || scheduledContext != null
                    ? null
                    : onTargetChanged,
              ),
              if (scheduledContext != null) ...[
                const SizedBox(height: AppSpacing.sm),
                Text(
                  recoveryMinutes == 0
                      ? 'No recovery is reserved for this block.'
                      : '$recoveryMinutes min recovery is fixed by the plan.',
                  key: const ValueKey('focus-scheduled-recovery'),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
              if (inlineError != null) ...[
                const SizedBox(height: AppSpacing.md),
                Semantics(
                  liveRegion: true,
                  child: Container(
                    key: const ValueKey('focus-start-inline-conflict'),
                    width: double.infinity,
                    padding: const EdgeInsets.all(AppSpacing.md),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.errorContainer,
                      borderRadius: BorderRadius.circular(AppRadii.sm),
                    ),
                    child: Text(
                      inlineError!,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Theme.of(context).colorScheme.onErrorContainer,
                      ),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.md),
              if (phoneLockControl != null) ...[
                phoneLockControl!,
                const SizedBox(height: AppSpacing.md),
              ],
              Align(
                alignment: isMobile ? Alignment.center : Alignment.centerRight,
                child: SizedBox(
                  width: isMobile ? double.infinity : null,
                  child: FilledButton.icon(
                    onPressed: isSaving || !canStartNow ? null : onStart,
                    icon: isSaving
                        ? const SizedBox.square(
                            dimension: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(AppIcons.playArrow),
                    label: const Text('Start focus session'),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _MobileDurationGrid extends StatelessWidget {
  const _MobileDurationGrid({
    required this.presets,
    required this.plannedMinutes,
    required this.isSaving,
    required this.onDurationChanged,
    required this.onCustomDuration,
    this.openEnded = false,
    this.onOpenEnd,
  });

  final List<int> presets;
  final int plannedMinutes;
  final bool isSaving;
  final ValueChanged<int> onDurationChanged;
  final VoidCallback onCustomDuration;
  final bool openEnded;
  final VoidCallback? onOpenEnd;

  @override
  Widget build(BuildContext context) {
    final presetSelected = !openEnded && presets.contains(plannedMinutes);
    return LayoutBuilder(builder: (context, constraints) {
      final minWidth = 78 * MediaQuery.textScalerOf(context).scale(14) / 14;
      final columns = ((constraints.maxWidth + AppSpacing.sm) / (minWidth + AppSpacing.sm)).floor().clamp(1, 3);
      final width = (constraints.maxWidth - (columns - 1) * AppSpacing.sm) / columns;
      final colors = Theme.of(context).colorScheme;
      Widget choice(Widget child) => ChipTheme(
        data: ChipTheme.of(context).copyWith(
          selectedColor: colors.primary,
          secondaryLabelStyle: Theme.of(context).textTheme.labelMedium?.copyWith(color: colors.onPrimary),
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
        ),
        child: SizedBox(width: width, child: child),
      );
      return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      children: [
        for (final minutes in presets)
          choice(ChoiceChip(
            key: ValueKey('focus-duration-$minutes'),
            showCheckmark: false,
            selected: presetSelected && plannedMinutes == minutes,
            label: Center(child: Text('$minutes min')),
            onSelected: isSaving
                ? null
                : (selected) {
                    if (selected) onDurationChanged(minutes);
                  },
          )),
        if (onOpenEnd != null)
          choice(ChoiceChip(
            key: const ValueKey('focus-duration-open-end'),
            showCheckmark: false,
            selected: openEnded,
            label: const Center(child: Text('No limit')),
            onSelected: isSaving ? null : (_) => onOpenEnd!(),
          )),
        choice(ChoiceChip(
          showCheckmark: false,
          selected: !openEnded && !presetSelected,
          label: const Center(child: Text('Custom')),
          onSelected: isSaving ? null : (_) => onCustomDuration(),
        )),
      ],
    );
    });
  }
}

class _StudySetupUnavailableCard extends StatelessWidget {
  const _StudySetupUnavailableCard({
    required this.onRetry,
    required this.onContinue,
  });

  final VoidCallback onRetry;
  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                AppIcons.warningAmberOutlined,
                color: Theme.of(context).colorScheme.error,
              ),
              const SizedBox(width: AppSpacing.sm),
              const Expanded(
                child: Text(
                  'Saved Study Setup could not be loaded. Starting a new session is blocked until you retry or explicitly continue without it.',
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              FilledButton.icon(
                onPressed: onRetry,
                icon: const Icon(AppIcons.refresh),
                label: const Text('Retry Study Setup'),
              ),
              TextButton(
                onPressed: onContinue,
                child: const Text('Continue without saved Study Setup'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ActiveFocusCard extends ConsumerWidget {
  const _ActiveFocusCard({
    required this.session,
    required this.target,
    required this.launch,
    required this.isSaving,
    required this.onFinish,
    required this.onAbandon,
  });

  final FocusSession session;
  final FocusTargetOption? target;
  final FocusSessionLaunch launch;
  final bool isSaving;
  final VoidCallback onFinish;
  final VoidCallback onAbandon;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final plannedEnd = session.plannedMinutes == null ? null : session.startedAt.add(
      Duration(minutes: session.plannedMinutes!),
    );
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LayoutBuilder(builder: (context, constraints) {
            final heading = <Widget>[
              Icon(
                AppIcons.timerOutlined,
                color: Theme.of(context).colorScheme.primary,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  'Focus active',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
            ];
            const badge = Chip(
              label: Text('No limit'),
              visualDensity: VisualDensity.compact,
            );
            final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
            if (session.isOpenEnded && constraints.maxWidth < 240 * scale) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: heading),
                  const SizedBox(height: AppSpacing.sm),
                  const Align(alignment: Alignment.centerRight, child: badge),
                ],
              );
            }
            return Row(children: [...heading, if (session.isOpenEnded) badge]);
          }),
          const SizedBox(height: AppSpacing.md),
          Text(_focusBlockDisplayLabel(session.label ?? target?.title)),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Started ${_focusClock(ref, session.startedAt)} · '
            '${session.isOpenEnded ? 'No limit' : '${session.plannedMinutes} planned minutes'}'
            '${session.recoveryMinutes > 0 ? ' · ${session.recoveryMinutes} min recovery after completion' : ''}',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: AppSpacing.lg),
          _FocusTimerDisplay(
            launch: launch,
            startedAt: session.startedAt,
            plannedEnd: plannedEnd,
            endLabel: plannedEnd == null ? null : 'Ends at ${_focusClock(ref, plannedEnd)}',
          ),
          const SizedBox(height: AppSpacing.lg),
          Wrap(
            key: const ValueKey('active-focus-actions'),
            alignment: WrapAlignment.end,
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              TextButton(
                onPressed: isSaving ? null : onAbandon,
                child: const Text('Abandon'),
              ),
              FilledButton(
                onPressed: isSaving ? null : onFinish,
                child: const Text(
                  'Finish focus session',
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _FocusTimerDisplay extends ConsumerWidget {
  const _FocusTimerDisplay({
    required this.launch,
    required this.startedAt,
    required this.plannedEnd,
    required this.endLabel,
  });

  final FocusSessionLaunch launch;
  final DateTime startedAt;
  final DateTime? plannedEnd;
  final String? endLabel;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = ref.watch(
      focusSessionControllerProvider(launch).select((s) => s.clockNow),
    );
    final end = plannedEnd;
    final elapsed = now.isAfter(startedAt) ? now.difference(startedAt) : Duration.zero;
    final reached = end != null && !end.isAfter(now);
    final time = end == null
        ? _focusTimerText(elapsed)
        : reached
        ? '+${_focusTimerText(now.difference(end))}'
        : _focusTimerText(end.difference(now));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          liveRegion: reached,
          label: end == null
              ? '$time focused'
              : reached
              ? 'Planned focus time reached'
              : '$time remaining',
          child: Text(
            time,
            key: const ValueKey('focus-countdown'),
            style: Theme.of(context).textTheme.displaySmall?.copyWith(
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          reached ? 'Planned time reached' : endLabel ?? 'Time focused',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        const SizedBox(height: AppSpacing.sm),
        if (end != null)
          LinearProgressIndicator(
            value: (elapsed.inMilliseconds / end.difference(startedAt).inMilliseconds)
                .clamp(0, 1),
          ),
      ],
    );
  }
}

class _ActiveFocusProtectionCard extends StatelessWidget {
  const _ActiveFocusProtectionCard({
    required this.status,
    required this.sessionId,
    required this.isBusy,
    required this.onEmergencyRelease,
  });

  final FocusProtectionStatus status;
  final String sessionId;
  final bool isBusy;
  final VoidCallback onEmergencyRelease;

  @override
  Widget build(BuildContext context) {
    final lease = status.lease;
    final matchesSession = lease?.sessionId == sessionId;
    final leaseActive = matchesSession && lease?.isActive == true;
    final released =
        matchesSession &&
        lease?.state == FocusProtectionLeaseState.emergencyReleased;
    final mechanisms = <String>[
      if (matchesSession && status.activeMechanisms.contains('app_blocking'))
        'App / website blocking',
      if (matchesSession &&
          status.activeMechanisms.contains('silence_notifications'))
        'Normal notifications',
    ];
    final hasActiveMechanism = mechanisms.isNotEmpty;
    final title = !status.configurationKnown
        ? 'Device protection status unavailable'
        : !status.configuration.enabled
        ? 'Device protection is off'
        : released
        ? 'Device protection released'
        : leaseActive && hasActiveMechanism
        ? 'Device protection active'
        : 'Focus continues with partial protection';
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                hasActiveMechanism
                    ? AppIcons.lockOutline
                    : AppIcons.warningAmberOutlined,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      mechanisms.isEmpty
                          ? released
                                ? 'The synced Focus session is still active. Reloading will not restart protection for this session.'
                                : 'No Android protection mechanism is currently active.'
                          : 'Active: ${mechanisms.join(' and ')}.',
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (status.warnings.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.md),
            for (final warning in status.warnings)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                child: Text('• ${_focusProtectionWarningText(warning)}'),
              ),
          ],
          if (leaseActive) ...[
            const SizedBox(height: AppSpacing.md),
            OutlinedButton.icon(
              key: const ValueKey('focus-protection-emergency-release'),
              onPressed: isBusy ? null : onEmergencyRelease,
              icon: const Icon(AppIcons.lockResetOutlined),
              label: const Text('Emergency release'),
            ),
          ],
        ],
      ),
    );
  }
}

class _EmergencyReleaseDialog extends StatefulWidget {
  const _EmergencyReleaseDialog();

  @override
  State<_EmergencyReleaseDialog> createState() =>
      _EmergencyReleaseDialogState();
}

class _EmergencyReleaseDialogState extends State<_EmergencyReleaseDialog> {
  static const _seconds = 5;
  int _remaining = _seconds;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      setState(() => _remaining--);
      if (_remaining <= 0) timer.cancel();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Release device protection?'),
      content: Text(
        _remaining > 0
            ? 'Wait $_remaining seconds, then confirm. The synced Focus session will keep running.'
            : 'Confirm to stop only this device’s protection. This session will not be protected again after reload.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Keep protection'),
        ),
        FilledButton(
          key: const ValueKey('confirm-focus-protection-emergency-release'),
          onPressed: _remaining <= 0
              ? () => Navigator.of(context).pop(true)
              : null,
          child: Text(
            _remaining > 0 ? 'Confirm in $_remaining' : 'Confirm release',
          ),
        ),
      ],
    );
  }
}

String _focusProtectionWarningText(FocusProtectionWarning warning) {
  return switch (warning) {
    FocusProtectionWarning.accessibilityDisabled =>
      'Selected apps cannot be blocked without Accessibility access.',
    FocusProtectionWarning.notificationPolicyMissing =>
      'Notifications cannot be silenced without Do Not Disturb access.',
    FocusProtectionWarning.dndUnsupported =>
      'Notification silencing requires Android 10 or newer.',
    FocusProtectionWarning.noAppsSelected =>
      'No apps are selected for blocking.',
    FocusProtectionWarning.zenRuleMissingOrOverridden =>
      'Android could not confirm the Focus rule, or the rule was disabled, removed, or overridden.',
    FocusProtectionWarning.nativeFailure =>
      'Android protection status could not be confirmed; the Focus session continues.',
  };
}

String? _focusStartErrorText(Object error) {
  final failure = apiFailureFrom(error);
  if (failure?.isConflict != true) return null;
  final data = failure?.responseData;
  final detail = data is Map ? data['detail'] : null;
  return _focusStartBlockingText(detail is String ? detail : null);
}

String _focusStartBlockingText(String? reason) {
  return switch (reason) {
    'source_fully_credited' =>
      'This planned block has already received all of its focus credit.',
    'source_remaining_too_short' =>
      'Fewer than five planned minutes remain, so another session cannot be started.',
    'active_focus_session' =>
      'Another focus session is already active. Open its timer first.',
    'deadline_plan_block' =>
      'Another preparation block overlaps this focus and recovery time.',
    'planner_task_block' =>
      'Another planned task overlaps this focus and recovery time.',
    'fixed_commitment' =>
      'A fixed commitment overlaps this focus and recovery time.',
    'recurring_commitment' =>
      'A recurring commitment overlaps this focus and recovery time.',
    'calendar_availability_unavailable' =>
      'Calendar busy time is enabled, but the latest availability could not be loaded.',
    'calendar_busy' =>
      'Imported calendar busy time overlaps this focus and recovery time.',
    'availability_unavailable' =>
      'Saved availability could not be resolved safely for this time.',
    'Scheduled Focus duration exceeds remaining minutes.' =>
      'Choose a duration no longer than the remaining planned time.',
    'focus_request_conflict' =>
      'This start request was already used with different details. Try again.',
    _ => 'This planned session cannot start at the selected duration now.',
  };
}

String _focusClock(
  WidgetRef ref,
  DateTime instant, {
  bool includeDate = false,
}) {
  final zone = ref.watch(profileLocalDateSourceProvider).timezoneName;
  try {
    final local = zone == null
        ? instant.toUtc().toLocal()
        : profileDateTimeAt(instant: instant, timezoneName: zone);
    return (includeDate ? DateFormat.MMMd().add_Hm() : DateFormat.Hm()).format(
      local,
    );
  } on ProfileTimezoneException {
    return 'Time unavailable';
  }
}

class _RecoveryCard extends ConsumerWidget {
  const _RecoveryCard({
    required this.endsAt,
    required this.launch,
    required this.onSkip,
  });

  final DateTime endsAt;
  final FocusSessionLaunch launch;
  final VoidCallback onSkip;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                AppIcons.selfImprovementOutlined,
                color: Theme.of(context).colorScheme.primary,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  'Recovery break',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          const Text(
            'This local countdown is not a focus session and does not add progress or preparation time.',
          ),
          const SizedBox(height: AppSpacing.lg),
          Consumer(
            builder: (context, ref, _) {
              final now = ref.watch(
                focusSessionControllerProvider(launch).select((s) => s.clockNow),
              );
              final label = _focusTimerText(endsAt.difference(now));
              return Semantics(
                liveRegion: true,
                label: '$label recovery remaining',
                child: Text(
                  label,
                  key: const ValueKey('recovery-countdown'),
                  style: Theme.of(context).textTheme.displaySmall?.copyWith(
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: AppSpacing.xs),
          Text('Reserved recovery ends at ${_focusClock(ref, endsAt)}'),
          const SizedBox(height: AppSpacing.lg),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              key: const ValueKey('skip-recovery'),
              onPressed: onSkip,
              child: const Text('Skip recovery'),
            ),
          ),
        ],
      ),
    );
  }
}

String _focusTargetDisplayLabel(FocusTargetOption target) {
  final kind = target.kind == FocusTargetKind.task ? 'task' : 'habit';
  return '${target.title} ($kind)';
}

String _focusBlockDisplayLabel(String? stored) {
  if (stored == null || stored == 'Independent focus block') {
    return 'Focus block (normal)';
  }
  return stored;
}

String _focusTimerText(Duration duration) {
  final safeSeconds = duration.inSeconds < 0 ? 0 : duration.inSeconds;
  final hours = safeSeconds ~/ 3600;
  final minutes = safeSeconds.remainder(3600) ~/ 60;
  final seconds = safeSeconds.remainder(60);
  final minuteText = minutes.toString().padLeft(2, '0');
  final secondText = seconds.toString().padLeft(2, '0');
  return hours > 0
      ? '${hours.toString().padLeft(2, '0')}:$minuteText:$secondText'
      : '$minuteText:$secondText';
}

class _FocusHistoryCard extends StatelessWidget {
  const _FocusHistoryCard({
    required this.sessions,
    required this.reflections,
    required this.reflectionDataAvailable,
    required this.onRate,
    required this.onCorrectTime,
  });

  final List<FocusSession> sessions;
  final Map<String, FocusReflection> reflections;
  final bool reflectionDataAvailable;
  final ValueChanged<FocusSession> onRate;
  final ValueChanged<FocusSession> onCorrectTime;

  @override
  Widget build(BuildContext context) {
    final terminal = sessions
        .where((session) => !session.isActive)
        .take(5)
        .toList();
    return AppCard(
      padding: EdgeInsets.zero,
      child: ExpansionTile(
        initiallyExpanded: false,
        title: const Text('Recent focus history'),
        subtitle: Text(
          terminal.isEmpty
              ? 'No finished sessions yet.'
              : '${terminal.length} finished session${terminal.length == 1 ? '' : 's'}',
        ),
        childrenPadding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          0,
          AppSpacing.md,
          AppSpacing.md,
        ),
        children: [
          if (terminal.isEmpty)
            const SizedBox.shrink()
          else
            ...terminal.map(
              (session) => ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(
                  session.status == FocusSessionStatus.completed
                      ? AppIcons.checkCircleOutline
                      : AppIcons.cancelOutlined,
                ),
                title: Text(session.label ?? 'Focus session'),
                subtitle: Text(
                  '${session.actualMinutes ?? 0} min · ${session.status.code}',
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (session.status == FocusSessionStatus.completed)
                      IconButton(
                        tooltip: 'Correct time',
                        icon: const Icon(AppIcons.timerOutlined),
                        onPressed: () => onCorrectTime(session),
                      ),
                    reflectionDataAvailable
                        ? TextButton(
                            key: ValueKey('focus-reflection-${session.id}'),
                            onPressed: () => onRate(session),
                            child: Text(
                              reflections.containsKey(session.id)
                                  ? 'Edit'
                                  : 'Rate',
                            ),
                          )
                        : const Tooltip(
                            message: 'Reflection history could not be loaded.',
                            child: Icon(AppIcons.syncProblemOutlined),
                          ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
