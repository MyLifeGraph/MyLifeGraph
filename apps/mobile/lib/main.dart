import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'composition/planner_view_preferences.dart';
import 'composition/skillset_providers.dart';
import 'core/bootstrap/app_bootstrap.dart';
import 'core/config/app_config.dart';
import 'core/theme/app_theme_selection_provider.dart';

final List<SemanticsHandle> _e2eSemanticsHandles = <SemanticsHandle>[];

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final config = AppConfig.fromEnvironment();
  final theme = StartupTheme(const SharedPreferencesAppThemeSelectionStore());
  await AppBootstrap.initialize(config);

  if (const bool.fromEnvironment('E2E_ENABLE_SEMANTICS')) {
    _e2eSemanticsHandles.add(SemanticsBinding.instance.ensureSemantics());
  }

  runApp(applicationScope(config, theme));
}

Widget applicationScope(AppConfig config, StartupTheme theme) => ProviderScope(
  overrides: [
    appConfigProvider.overrideWithValue(config),
    plannerOwnerProvider.overrideWith(
      (ref) => ref.watch(skillsetPreferenceScopeProvider),
    ),
    appThemeSelectionProvider.overrideWith(
      () => AppThemeSelectionController(startup: theme),
    ),
  ],
  child: const PersonalOptimizationApp(),
);
