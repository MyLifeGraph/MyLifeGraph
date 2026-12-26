import 'package:flutter/material.dart';

import '../../../../core/constants/app_radii.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_visual_tokens.dart';
import '../../../../core/widgets/app_editor.dart';
import '../../domain/focus_session.dart';

enum FocusReflectionSheetOutcome { saved, deleted, skipped }

Future<FocusReflectionSheetOutcome?> showFocusReflectionSheet({
  required BuildContext context,
  required FocusSession session,
  required FocusReflection? existing,
  bool recoveryRunning = false,
  required Future<FocusReflection> Function(FocusReflectionDraft draft) onSave,
  required Future<void> Function(FocusReflection reflection) onDelete,
}) {
  if (session.isActive) {
    throw const FocusCommandException(
      'Only a finished Focus session can be rated.',
    );
  }
  return showModalBottomSheet<FocusReflectionSheetOutcome>(
    context: context,
    isScrollControlled: true,
    showDragHandle: false,
    backgroundColor: Theme.of(context).colorScheme.surface.withAlpha(255),
    builder: (context) => _FocusReflectionSheet(
      session: session,
      existing: existing,
      recoveryRunning: recoveryRunning,
      onSave: onSave,
      onDelete: onDelete,
    ),
  );
}

class _FocusReflectionSheet extends StatefulWidget {
  const _FocusReflectionSheet({
    required this.session,
    required this.existing,
    required this.recoveryRunning,
    required this.onSave,
    required this.onDelete,
  });

  final FocusSession session;
  final FocusReflection? existing;
  final bool recoveryRunning;
  final Future<FocusReflection> Function(FocusReflectionDraft draft) onSave;
  final Future<void> Function(FocusReflection reflection) onDelete;

  @override
  State<_FocusReflectionSheet> createState() => _FocusReflectionSheetState();
}

class _FocusReflectionSheetState extends State<_FocusReflectionSheet> {
  int? _focusQuality;
  int? _usefulProgress;
  late final Set<FocusObstacle> _obstacles;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _focusQuality = widget.existing?.focusQuality;
    _usefulProgress = widget.existing?.usefulProgress;
    _obstacles = {...?widget.existing?.obstacles};
  }

  bool get _showObstacles =>
      widget.session.status == FocusSessionStatus.abandoned ||
      (_focusQuality ?? 5) <= 2 ||
      (_usefulProgress ?? 5) <= 2;

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final inset = MediaQuery.sizeOf(context).width < 400
        ? AppSpacing.md
        : AppSpacing.lg;
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          inset,
          AppSpacing.md,
          inset,
          AppSpacing.md + bottomInset,
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: SingleChildScrollView(
            child: Column(
              key: const ValueKey('focus-reflection-sheet'),
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.existing == null
                      ? 'Focus reflection'
                      : 'Edit Focus reflection',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  widget.session.status == FocusSessionStatus.abandoned
                      ? 'Saved as abandoned. Your ratings only add context.'
                      : widget.recoveryRunning
                      ? 'Session saved. Recovery continues while you reflect.'
                      : 'Session saved. Ratings are optional.',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: context.visualTokens.textSecondary,
                  ),
                ),
                const Divider(height: AppSpacing.xl),
                _RatingQuestion(
                  question: 'How focused did the session feel?',
                  lowAnchor: 'Scattered',
                  middleAnchor: 'Mixed',
                  highAnchor: 'Deeply focused',
                  value: _focusQuality,
                  semanticsPrefix: 'Focus quality',
                  onChanged: _saving
                      ? null
                      : (value) => setState(() {
                          _focusQuality = value;
                          _error = null;
                          if (!_showObstacles) _obstacles.clear();
                        }),
                ),
                const SizedBox(height: AppSpacing.md),
                _RatingQuestion(
                  question: 'How much useful progress did you make?',
                  lowAnchor: 'Very little',
                  middleAnchor: 'Some',
                  highAnchor: 'A lot',
                  value: _usefulProgress,
                  semanticsPrefix: 'Useful progress',
                  onChanged: _saving
                      ? null
                      : (value) => setState(() {
                          _usefulProgress = value;
                          _error = null;
                          if (!_showObstacles) _obstacles.clear();
                        }),
                ),
                if (_showObstacles) ...[
                  const Divider(height: AppSpacing.md),
                  ExpansionTile(
                    key: const ValueKey('focus-reflection-obstacles'),
                    initiallyExpanded:
                        widget.session.status == FocusSessionStatus.abandoned ||
                        _obstacles.isNotEmpty,
                    tilePadding: EdgeInsets.zero,
                    shape: const Border(),
                    collapsedShape: const Border(),
                    expandedAlignment: AlignmentDirectional.centerStart,
                    title: Text(
                      'What got in the way?',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    subtitle: Text(
                      _obstacles.isEmpty
                          ? 'Optional · up to two'
                          : _obstacles.map((item) => item.label).join(' · '),
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: context.visualTokens.textSecondary,
                      ),
                    ),
                    children: [
                      Wrap(
                        spacing: AppSpacing.sm,
                        runSpacing: AppSpacing.xs,
                        children: [
                          for (final obstacle in FocusObstacle.values)
                            FilterChip(
                              key: ValueKey('focus-obstacle-${obstacle.code}'),
                              label: Text(obstacle.label),
                              showCheckmark: false,
                              selected: _obstacles.contains(obstacle),
                              onSelected: _saving
                                  ? null
                                  : (selected) {
                                      setState(() {
                                        _error = null;
                                        if (selected) {
                                          if (_obstacles.length < 2) {
                                            _obstacles.add(obstacle);
                                          }
                                        } else {
                                          _obstacles.remove(obstacle);
                                        }
                                      });
                                    },
                            ),
                        ],
                      ),
                    ],
                  ),
                ],
                if (_error != null) ...[
                  const SizedBox(height: AppSpacing.md),
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      _error!,
                      key: const ValueKey('focus-reflection-error'),
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.lg),
                AppEditorActions(
                  secondary: TextButton(
                    key: const ValueKey('skip-focus-reflection'),
                    onPressed: _saving
                        ? null
                        : () => Navigator.of(
                            context,
                          ).pop(FocusReflectionSheetOutcome.skipped),
                    child: const Text('Not now'),
                  ),
                  primary: FilledButton(
                    key: const ValueKey('save-focus-reflection'),
                    onPressed:
                        _saving ||
                            _focusQuality == null ||
                            _usefulProgress == null
                        ? null
                        : _save,
                    child: _saving
                        ? const SizedBox.square(
                            dimension: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Save reflection'),
                  ),
                ),
                if (widget.existing != null)
                  Center(
                    child: TextButton(
                      key: const ValueKey('delete-focus-reflection'),
                      onPressed: _saving ? null : _delete,
                      style: TextButton.styleFrom(
                        foregroundColor: Theme.of(context).colorScheme.error,
                      ),
                      child: const Text('Delete reflection'),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _save() async {
    final focusQuality = _focusQuality;
    final usefulProgress = _usefulProgress;
    if (focusQuality == null || usefulProgress == null || _saving) return;
    final obstacles = _showObstacles
        ? _obstacles.toList(growable: false)
        : const <FocusObstacle>[];
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.onSave(
        FocusReflectionDraft(
          focusQuality: focusQuality,
          usefulProgress: usefulProgress,
          obstacles: obstacles,
        ),
      );
      if (mounted) {
        Navigator.of(context).pop(FocusReflectionSheetOutcome.saved);
      }
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = error is FocusCommandException
            ? error.message
            : 'Could not save the reflection. Your choices are still here; try again.';
      });
    }
  }

  Future<void> _delete() async {
    final reflection = widget.existing;
    if (reflection == null || _saving) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AppConfirmationDialog(
        title: 'Delete this reflection?',
        icon: AppIcons.deleteOutline,
        message:
            'The finished Focus session stays in your history. Only its reflection is deleted.',
        confirmLabel: 'Delete reflection',
        destructive: true,
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.onDelete(reflection);
      if (mounted) {
        Navigator.of(context).pop(FocusReflectionSheetOutcome.deleted);
      }
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = error is FocusCommandException
            ? error.message
            : 'Could not delete the reflection. Try again.';
      });
    }
  }
}

class _RatingQuestion extends StatelessWidget {
  const _RatingQuestion({
    required this.question,
    required this.lowAnchor,
    required this.middleAnchor,
    required this.highAnchor,
    required this.value,
    required this.semanticsPrefix,
    required this.onChanged,
  });

  final String question;
  final String lowAnchor;
  final String middleAnchor;
  final String highAnchor;
  final int? value;
  final String semanticsPrefix;
  final ValueChanged<int>? onChanged;

  @override
  Widget build(BuildContext context) {
    final track = Color.alphaBlend(
      context.visualTokens.textPrimary.withValues(alpha: .05),
      Theme.of(context).colorScheme.surface,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(question, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: AppSpacing.sm),
        DecoratedBox(
          decoration: BoxDecoration(
            color: track,
            borderRadius: BorderRadius.circular(AppRadii.lg),
          ),
          child: Row(
            children: [
              for (var rating = 1; rating <= 5; rating++)
                Expanded(
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.xs,
                      ),
                      child: Semantics(
                        button: true,
                        selected: value == rating,
                        label: '$semanticsPrefix $rating of 5',
                        child: ChoiceChip(
                          key: ValueKey(
                            '${semanticsPrefix.toLowerCase().replaceAll(' ', '-')}-rating-$rating',
                          ),
                          label: SizedBox(
                            width: double.infinity,
                            child: Text('$rating', textAlign: TextAlign.center),
                          ),
                          showCheckmark: false,
                          side: MediaQuery.highContrastOf(context)
                              ? null
                              : BorderSide.none,
                          backgroundColor: track,
                          selectedColor: Theme.of(context).colorScheme.primary,
                          labelStyle: Theme.of(context).textTheme.labelLarge
                              ?.copyWith(
                                color: value == rating
                                    ? Theme.of(context).colorScheme.onPrimary
                                    : context.visualTokens.textPrimary,
                              ),
                          padding: EdgeInsets.zero,
                          labelPadding: EdgeInsets.zero,
                          selected: value == rating,
                          onSelected: onChanged == null
                              ? null
                              : (_) => onChanged!(rating),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        DefaultTextStyle.merge(
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: context.visualTokens.textSecondary,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  lowAnchor,
                  key: ValueKey(
                    '${semanticsPrefix.toLowerCase().replaceAll(' ', '-')}-anchor-1',
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
              const Spacer(),
              Expanded(
                child: Text(
                  middleAnchor,
                  key: ValueKey(
                    '${semanticsPrefix.toLowerCase().replaceAll(' ', '-')}-anchor-3',
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
              const Spacer(),
              Expanded(
                child: Text(
                  highAnchor,
                  key: ValueKey(
                    '${semanticsPrefix.toLowerCase().replaceAll(' ', '-')}-anchor-5',
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
