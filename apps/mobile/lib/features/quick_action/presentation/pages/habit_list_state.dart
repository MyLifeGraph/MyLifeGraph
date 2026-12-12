import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../composition/habit_action_providers.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/widgets/app_card.dart';
import '../../domain/habit_v1.dart';

enum HabitListKind { today, management }

/// Shared read lifecycle only. Each page owns its writes and refresh scope.
abstract class HabitListState<T extends ConsumerStatefulWidget>
    extends ConsumerState<T> {
  HabitListState(this._kind);

  final HabitListKind _kind;
  int _loadGeneration = 0;
  List<HabitV1> habits = const [];
  bool isLoading = true;
  String? _loadError;

  bool get hasLoadError => _loadError != null;

  @override
  void initState() {
    super.initState();
    Future.microtask(loadHabits);
  }

  Future<void> loadHabits() async {
    if (!mounted) return;
    final generation = ++_loadGeneration;
    final config = ref.read(appConfigProvider);
    final today = _kind == HabitListKind.today;
    final source = ref.read(
      today
          ? habitCompletionPageDataSourceProvider
          : habitManagementPageDataSourceProvider,
    );

    void finish({List<HabitV1>? rows, String? error}) {
      // Two different habits may finish saving in the opposite order.
      if (!mounted || generation != _loadGeneration) return;
      setState(() {
        if (rows != null) habits = rows;
        _loadError = error;
        isLoading = false;
      });
    }

    if (config.useMockData) return finish(rows: const []);
    if (source == null) {
      return finish(
        error: today
            ? 'Synced habits are unavailable.'
            : 'Synced habit management is unavailable.',
      );
    }
    setState(() {
      _loadError = null;
      isLoading = true;
    });
    try {
      final rows = today
          ? await source.fetchActiveHabits()
          : await source.fetchHabits(excludeSetupManaged: true);
      finish(rows: rows);
    } catch (_) {
      finish(
        error: today
            ? "Could not load today's habits."
            : 'Could not load habits.',
      );
    }
  }

  Widget buildLoadStatus({required bool saving}) => isLoading
      ? const AppCard(
          child: Center(
            child: Padding(
              padding: EdgeInsets.all(AppSpacing.lg),
              child: CircularProgressIndicator(),
            ),
          ),
        )
      : _HabitLoadErrorCard(
          message: _loadError!,
          onRetry: saving ? null : loadHabits,
        );

  void showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
  }
}

class _HabitLoadErrorCard extends StatelessWidget {
  const _HabitLoadErrorCard({required this.message, required this.onRetry});

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(message, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: AppSpacing.sm),
          const Text(
            'Your saved habits were not changed. Check your connection and '
            'try again.',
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
