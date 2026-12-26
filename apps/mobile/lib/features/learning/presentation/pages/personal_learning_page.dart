import 'package:flutter/material.dart';

import 'package:my_life_graph/core/theme/app_icons.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/widgets/app_editor.dart';
import '../../../../core/navigation/app_routes.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_info_disclosure.dart';
import '../../../../core/widgets/app_menu_icon.dart';
import '../../../../core/widgets/app_page.dart';
import '../../../../core/widgets/app_settings_group.dart';
import '../../../../composition/projection_refresh_providers.dart';
import '../providers/learning_providers.dart';

class PersonalLearningPage extends ConsumerStatefulWidget {
  const PersonalLearningPage({super.key});

  @override
  ConsumerState<PersonalLearningPage> createState() =>
      _PersonalLearningPageState();
}

class _PersonalLearningPageState extends ConsumerState<PersonalLearningPage> {
  int? _draftRevision;
  bool _reflectionPrompt = true;
  bool _analysis = true;
  bool _learnedPlanning = false;
  bool _dirty = false;

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(learningSettingsProvider);
    final controller = ref.read(learningSettingsProvider.notifier);
    final preferences = state.preferences;
    final pilotEnabled = ref
        .watch(appConfigProvider)
        .learnedFocusPlanningPilotEnabled;
    if (preferences != null &&
        _draftRevision != preferences.revision &&
        !state.isSaving) {
      _draftRevision = preferences.revision;
      _reflectionPrompt = preferences.focusReflectionPromptEnabled;
      _analysis = preferences.personalPatternAnalysisEnabled;
      _learnedPlanning = preferences.learnedFocusPlanningEnabled;
      _dirty = false;
    }
    if (state.isLoading && preferences == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (preferences == null) {
      return AppPage(
        title: 'Personal learning',
        maxWidth: 720,
        compactHeader: true,
        backFallback: AppRoutes.settings,
        children: [
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Personal learning settings could not be loaded.'),
                const SizedBox(height: AppSpacing.md),
                OutlinedButton.icon(
                  onPressed: state.isLoading ? null : controller.load,
                  icon: const Icon(AppIcons.refresh),
                  label: const Text('Retry'),
                ),
              ],
            ),
          ),
        ],
      );
    }
    final enabled =
        !state.isLoading &&
        !state.isSaving &&
        !state.isClearing &&
        !state.requiresExactRetry &&
        !state.reloadRequired;
    final compact = MediaQuery.textScalerOf(context).scale(16) > 20;
    return AppPage(
      title: 'Personal learning',
      maxWidth: 720,
      compactHeader: true,
      backFallback: AppRoutes.settings,
      children: [
        AppInfoDisclosure(
          topic: 'How it works',
          keyPrefix: 'learning-info',
          useDialog: true,
          description:
              'You can edit ratings in Recent focus history. Analysis compares up to 90 days of Focus reflections and sleep check-ins. Only established Focus times can guide new plans. Sleep insights never change targets, capacity or plans.',
          headerBuilder: (context, info) => Row(
            children: [
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Study patterns',
                  style: Theme.of(context).textTheme.labelLarge,
                ),
              ),
              info,
            ],
          ),
        ),
        AppSettingsGroup('', [
          SwitchListTile(
            key: const ValueKey('focus-reflection-prompt-setting'),
            secondary: compact
                ? null
                : const AppMenuIcon(AppIcons.chatCentered),
            value: _reflectionPrompt,
            onChanged: enabled
                ? (value) => _setDraft(() => _reflectionPrompt = value)
                : null,
            title: const Text('Ask after Focus sessions'),
          ),
          SwitchListTile(
            key: const ValueKey('personal-pattern-analysis-setting'),
            secondary: compact
                ? null
                : const AppMenuIcon(AppIcons.tuneOutlined),
            value: _analysis,
            onChanged: enabled
                ? (value) => _setDraft(() {
                    _analysis = value;
                    if (!value) _learnedPlanning = false;
                  })
                : null,
            title: const Text('Analyze my study patterns'),
            subtitle: const Text('Uses saved study activity.'),
          ),
          SwitchListTile(
            key: const ValueKey('learned-focus-planning-setting'),
            secondary: compact
                ? null
                : const AppMenuIcon(AppIcons.timerOutlined),
            value: _learnedPlanning,
            onChanged: enabled && _analysis && pilotEnabled
                ? (value) => _setDraft(() => _learnedPlanning = value)
                : null,
            title: const Text('Use learned Focus times'),
            subtitle: Text(
              !pilotEnabled
                  ? 'Unavailable in this build.'
                  : !_analysis
                  ? 'Enable pattern analysis first.'
                  : 'Preference for new plans only.',
            ),
          ),
        ]),
        if (state.error != null)
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  state.requiresExactRetry
                      ? 'The result could not be confirmed. Retry the exact same request or reload.'
                      : 'Personal learning settings changed or could not be saved. Reload before trying again.',
                  key: const ValueKey('personal-learning-error'),
                ),
                const SizedBox(height: AppSpacing.md),
                OutlinedButton.icon(
                  onPressed: state.isSaving || state.isClearing
                      ? null
                      : state.requiresExactRetry
                      ? _retryExact
                      : controller.load,
                  icon: Icon(
                    state.requiresExactRetry
                        ? AppIcons.replayOutlined
                        : AppIcons.refresh,
                  ),
                  label: Text(
                    state.requiresExactRetry
                        ? 'Retry unchanged'
                        : 'Reload settings',
                  ),
                ),
              ],
            ),
          ),
        AppEditorActions(
          primary: FilledButton.icon(
            key: const ValueKey('personal-learning-save'),
            onPressed: enabled && _dirty ? _save : null,
            icon: state.isSaving
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(AppIcons.saveOutlined),
            label: const Text('Save'),
          ),
          secondary: TextButton.icon(
            style: TextButton.styleFrom(
              foregroundColor: Theme.of(context).colorScheme.error,
            ),
            key: const ValueKey('clear-focus-reflection-history'),
            onPressed: enabled ? _confirmClear : null,
            icon: state.isClearing
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(AppIcons.deleteSweepOutlined),
            label: const Text('Clear Focus reflections'),
          ),
        ),
        if (state.lastClearedCount != null) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(
            '${state.lastClearedCount} reflections cleared.',
            key: const ValueKey('focus-reflections-cleared-result'),
          ),
        ],
      ],
    );
  }

  void _setDraft(VoidCallback callback) {
    setState(() {
      callback();
      _dirty = true;
    });
  }

  Future<void> _save() async {
    final saved = await ref
        .read(learningSettingsProvider.notifier)
        .save(
          focusReflectionPromptEnabled: _reflectionPrompt,
          personalPatternAnalysisEnabled: _analysis,
          learnedFocusPlanningEnabled: _learnedPlanning,
        );
    if (mounted && saved) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Personal learning settings saved.')),
      );
    }
  }

  Future<void> _confirmClear() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AppConfirmationDialog(
        title: 'Clear Focus reflection history?',
        icon: AppIcons.deleteSweepOutlined,
        message:
            'This permanently deletes all ratings and obstacles but keeps finished Focus sessions. This cannot be undone.',
        confirmLabel: 'Clear reflections',
        destructive: true,
        confirmKey: const ValueKey('confirm-clear-focus-reflections'),
      ),
    );
    if (confirmed != true || !mounted) return;
    final cleared = await ref
        .read(learningSettingsProvider.notifier)
        .clearFocusReflections();
    if (!mounted || !cleared) return;
    await _afterFocusReflectionsCleared();
  }

  Future<void> _retryExact() async {
    final retryingClear =
        ref.read(learningSettingsProvider).exactClearRetry != null;
    final retried = await ref
        .read(learningSettingsProvider.notifier)
        .retryExact();
    if (!mounted || !retried || !retryingClear) return;
    await _afterFocusReflectionsCleared();
  }

  Future<void> _afterFocusReflectionsCleared() async {
    await ref
        .read(projectionRefreshCoordinatorProvider)
        .focusReflectionChanged();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Focus reflection history cleared.')),
    );
  }
}
