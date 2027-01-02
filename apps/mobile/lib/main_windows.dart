import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/bootstrap/app_bootstrap.dart';
import 'core/config/app_config.dart';
import 'core/theme/app_icons.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/app_theme_selection_provider.dart';
import 'core/widgets/app_backdrop.dart';
import 'features/focus_protection/application/windows_blocking.dart';
import 'features/focus_protection/presentation/pages/windows_blocking_page.dart';
import 'main.dart' show applicationScope;

enum DesktopTab {
  account('Account', AppIcons.personOutlineRounded),
  guest('Guest', AppIcons.cloudOffOutlined),
  blocking('App blocking', AppIcons.shieldOutlined);

  const DesktopTab(this.label, this.icon);
  final String label;
  final IconData icon;
}

const _guest = AppConfig(
  environment: 'development',
  supabaseUrl: '',
  aiServiceBaseUrl: 'http://localhost:8000',
  useMockData: true,
  coachSurfaceEnabled: true,
);

// This file is part of the signed bundle. There is no client-selectable host
// or remote bundle of executable Dart code.
AppConfig windowsAccountConfig(Map<String, dynamic> data) {
  if (data['APP_ENV'] != 'pilot' ||
      data['USE_MOCK_DATA'] != 'false' ||
      data['COACH_SURFACE_ENABLED'] != 'true' ||
      data['APP_PUBLIC_ORIGIN'] != 'https://my-life-graph.vercel.app' ||
      data['AI_SERVICE_BASE_URL'] != 'https://mylifegraph.duckdns.org' ||
      data['SUPABASE_URL'] != 'https://oscrunlndfrecjilojja.supabase.co' ||
      !const {'true', 'false'}.contains(data['PILOT_PARTICIPATION_REQUIRED']) ||
      !RegExp(
        r'^windows-v[0-9]+\.[0-9]+\.[0-9]+$',
      ).hasMatch(data['APP_RELEASE_TAG'] as String)) {
    throw const FormatException('Invalid Windows client configuration');
  }
  return AppConfig(
    environment: 'pilot',
    useMockData: false,
    coachSurfaceEnabled: true,
    pilotParticipationRequired: data['PILOT_PARTICIPATION_REQUIRED'] == 'true',
    supabaseUrl: data['SUPABASE_URL'] as String,
    supabasePublishableKey: data['SUPABASE_PUBLISHABLE_KEY'] as String,
    stagingSupabaseProjectRef: data['STAGING_SUPABASE_PROJECT_REF'] as String,
    pilotSupabaseProjectRef: data['PILOT_SUPABASE_PROJECT_REF'] as String,
    pilotContactEmail: data['PILOT_CONTACT_EMAIL'] as String,
    appPublicOrigin: data['APP_PUBLIC_ORIGIN'] as String,
    turnstileSiteKey: data['TURNSTILE_SITE_KEY'] as String,
    aiServiceBaseUrl: data['AI_SERVICE_BASE_URL'] as String,
    appBuildSha: data['APP_BUILD_SHA'] as String,
    appReleaseTag: data['APP_RELEASE_TAG'] as String,
  );
}

Future<void> main(List<String> args) async {
  WidgetsFlutterBinding.ensureInitialized();
  final testTab = switch (args) {
    ['--smoke'] => DesktopTab.guest,
    ['--smoke-account'] => DesktopTab.account,
    ['--smoke-blocking'] => DesktopTab.blocking,
    _ => null,
  };
  final isolated = testTab != null;
  if (isolated) {
    // The packaged smoke test must never open the user's preferences.
    // ignore: invalid_use_of_visible_for_testing_member
    SharedPreferences.setMockInitialValues({});
  }
  unawaited(initializeWindowsBlocking(smoke: isolated));
  final shell = WindowsShell(
    initial: testTab ?? DesktopTab.account,
    buildPane: (tab) => switch (tab) {
      DesktopTab.account => _Account(isolated: isolated),
      DesktopTab.guest => _profile(_guest),
      DesktopTab.blocking => ProviderScope(
        child: MaterialApp(
          title: 'MyLifeGraph',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.liquidGlass,
          home: const Scaffold(
            body: AppBackdrop(child: WindowsBlockingPage(standalone: true)),
          ),
        ),
      ),
    },
  );
  if (testTab == null) {
    runApp(shell);
    return;
  }
  final key = GlobalKey();
  runApp(RepaintBoundary(key: key, child: shell));
  await _verifyFrame(testTab, key);
}

Widget _profile(AppConfig config) => applicationScope(
  config,
  StartupTheme(const SharedPreferencesAppThemeSelectionStore()),
);

class _Account extends StatefulWidget {
  const _Account({required this.isolated});
  final bool isolated;
  @override
  State<_Account> createState() => _AccountState();
}

class _AccountState extends State<_Account> {
  late Future<Widget> _load = _initialize();

  Future<Widget> _initialize() async {
    final path = File(
      Platform.resolvedExecutable,
    ).parent.uri.resolve('data/windows-client.json');
    final json = await File.fromUri(path).readAsString();
    final config = windowsAccountConfig(
      jsonDecode(json) as Map<String, dynamic>,
    );
    await AppBootstrap.initialize(
      config,
      isolatedWindowsProfile: widget.isolated,
    );
    return _profile(config);
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<Widget>(
    future: _load,
    builder: (context, result) {
      if (result.connectionState == ConnectionState.waiting) {
        return const Center(child: CircularProgressIndicator.adaptive());
      }
      return result.data ??
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('Could not open your account.'),
                TextButton(
                  onPressed: () => setState(() => _load = _initialize()),
                  child: const Text('Try again'),
                ),
              ],
            ),
          );
    },
  );
}

// Keep the two routers independent. Visiting the device tab cannot reset a
// form, discard a pending OAuth callback or unload the active blocker.
class WindowsShell extends StatefulWidget {
  const WindowsShell({
    super.key,
    required this.initial,
    required this.buildPane,
  });
  final DesktopTab initial;
  final Widget Function(DesktopTab) buildPane;
  @override
  State<WindowsShell> createState() => _WindowsShellState();
}

class _WindowsShellState extends State<WindowsShell> {
  late DesktopTab _tab = widget.initial;
  final _panes = <DesktopTab, Widget>{};

  void _select(DesktopTab next) {
    if (next == _tab) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _tab = next);
  }

  @override
  Widget build(BuildContext context) {
    _panes.putIfAbsent(_tab, () => widget.buildPane(_tab));
    return MaterialApp(
      title: 'MyLifeGraph',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.liquidGlass,
      home: Builder(
        builder: (context) {
          final colors = Theme.of(context).colorScheme;
          final compact =
              MediaQuery.sizeOf(context).width < 460 ||
              MediaQuery.textScalerOf(context).scale(14) > 18;
          return Material(
            color: colors.surface,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: 4,
                    horizontal: 8,
                  ),
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (final item in DesktopTab.values)
                          Semantics(
                            selected: item == _tab,
                            child: TextButton(
                              onPressed: () => _select(item),
                              style: TextButton.styleFrom(
                                minimumSize: const Size(44, 40),
                                padding: EdgeInsets.symmetric(
                                  horizontal: compact ? 12 : 16,
                                ),
                                backgroundColor: item == _tab
                                    ? colors.secondaryContainer
                                    : Colors.transparent,
                                foregroundColor: item == _tab
                                    ? colors.onSecondaryContainer
                                    : colors.onSurfaceVariant,
                                shape: const StadiumBorder(),
                              ),
                              child: compact
                                  ? Tooltip(
                                      message: item.label,
                                      child: Icon(item.icon, size: 19),
                                    )
                                  : Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(item.icon, size: 17),
                                        const SizedBox(width: 8),
                                        Text(item.label),
                                      ],
                                    ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                Divider(height: 1, color: colors.outlineVariant),
                Expanded(
                  child: IndexedStack(
                    index: _tab.index,
                    sizing: StackFit.expand,
                    children: [
                      for (final item in DesktopTab.values)
                        ExcludeFocus(
                          excluding: item != _tab,
                          child: TickerMode(
                            enabled: item == _tab,
                            child: _panes[item] ?? const SizedBox.shrink(),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

// Smoke profiles are empty, isolated and never perform a real login or edit.
// Wait for meaningful content, not just the native window or loading screen.
Future<void> _verifyFrame(DesktopTab tab, GlobalKey key) async {
  final expected = switch (tab) {
    DesktopTab.account => 'Continue with Google',
    DesktopTab.guest => 'Continue as guest',
    DesktopTab.blocking => 'Block on this PC',
  };
  var found = false;
  void visit(Element e) {
    final widget = e.widget;
    if (widget is Text && widget.data == expected) found = true;
    if (!found) e.visitChildren(visit);
  }

  for (var i = 0; i < 120; i++) {
    await WidgetsBinding.instance.endOfFrame;
    key.currentContext!.visitChildElements(visit);
    if (found) break;
    await Future<void>.delayed(const Duration(milliseconds: 75));
  }
  if (found) await File('ready.txt').writeAsString(expected);
  await Future<void>.delayed(const Duration(milliseconds: 450));
  await WidgetsBinding.instance.endOfFrame;
  final boundary =
      key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  final image = await boundary.toImage();
  final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
  await File('windows-smoke.png').writeAsBytes(bytes!.buffer.asUint8List());
  image.dispose();
  await File(
    'smoke-result.txt',
  ).writeAsString(found ? 'OK' : 'Missing $expected');
  exit(found ? 0 : 1);
}
