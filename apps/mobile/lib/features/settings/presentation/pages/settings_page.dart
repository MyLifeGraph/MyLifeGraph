import 'package:my_life_graph/core/widgets/app_menu_icon.dart';
import 'package:flutter/cupertino.dart' show CupertinoPage;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:my_life_graph/composition/auth_providers.dart';
import 'package:my_life_graph/composition/widgets/app_header_actions.dart';
import 'package:my_life_graph/core/theme/app_icons.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../composition/projection_refresh_providers.dart';
import '../../../../composition/widgets/app_updates_entry.dart';
import '../../../../composition/widgets/health_connect_settings_entry.dart';
import '../../../../composition/widgets/preparation_budget_control.dart';
import '../../../../composition/widgets/push_settings_entry.dart';
import '../../../../core/capabilities/app_surface_capabilities.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/constants/app_radii.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/feedback/app_haptics.dart';
import '../../../../core/navigation/app_routes.dart';
import '../../../../core/theme/app_liquid_glass.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/app_theme_selection_provider.dart';
import '../../../../core/theme/app_visual_tokens.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_page.dart';
import '../../../../core/widgets/app_surface.dart';
import '../../../../core/widgets/settings_target.dart';
import '../../../app_updates/application/app_updates.dart';
import '../../../focus_protection/application/focus_protection_gateway.dart';
import '../../domain/account_settings.dart';
import '../providers/account_settings_providers.dart';

part 'settings_search.dart';

class _SettingsGroup extends StatelessWidget {
  const _SettingsGroup(this.label, this.children, {this.color});
  final String label;
  final List<Widget> children;
  final Color? color;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (label.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(left: 12, bottom: 6),
            child: Semantics(
              header: true,
              child: Text(
                label,
                style: theme.textTheme.labelLarge?.copyWith(
                  color: context.visualTokens.textSecondary,
                ),
              ),
            ),
          ),
        AppCard(
          padding: EdgeInsets.zero,
          child: ListTileTheme(
            data: theme.listTileTheme.copyWith(
              iconColor: color ?? context.visualTokens.brand,
              contentPadding: const EdgeInsets.symmetric(horizontal: 14),
              minLeadingWidth: 22,
              horizontalTitleGap: 12,
              minTileHeight: 51,
              titleTextStyle: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w600,
                color: context.visualTokens.textPrimary,
              ),
              minVerticalPadding: 8,
            ),
            child: Column(
              children: [
                for (final (index, child) in children.indexed) ...[
                  if (index > 0)
                    const Divider(height: 1, indent: 48, endIndent: 14),
                  child,
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class SettingsPage extends ConsumerStatefulWidget {
  const SettingsPage({this.detail, this.target, super.key});

  final String? detail;
  final String? target;

  @override
  ConsumerState<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends ConsumerState<SettingsPage> {
  bool _isSigningOut = false;
  bool _isSavingTimezone = false;
  bool _isExporting = false;
  bool _isDeleting = false;
  bool _isSavingHaptics = false;
  final _query = TextEditingController();
  final _searchFocus = FocusNode();
  final _editorKey = GlobalKey();
  final _detailScroll = ScrollController();
  _Item? _selected;
  String? _target;
  final _navigator = GlobalKey<NavigatorState>();

  @override
  void dispose() {
    _searchFocus.dispose();
    _query.dispose();
    _detailScroll.dispose();
    super.dispose();
  }

  void _select(_Item? item, [String? target]) {
    _searchFocus.unfocus();
    if (_detailScroll.hasClients && (target == null || _target != target)) {
      _detailScroll.jumpTo(0);
    }
    setState(() {
      _selected = item;
      _target = target;
    });
  }

  @override
  Widget build(BuildContext context) => ScrollConfiguration(
    behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
    child: _settings(context),
  );

  Widget _settings(BuildContext context) {
    final session = ref.watch(authControllerProvider).valueOrNull;
    AppConfig? config;
    try {
      config = ref.watch(appConfigProvider);
    } on StateError {
      // Standalone widget tests and embedded previews may intentionally omit
      // global bootstrap. A real app always supplies AppConfig; diagnostics
      // stay secondary and fail closed when that owner is absent.
      config = null;
    }
    final profile = session?.profile;
    final capabilities = ref.watch(appSurfaceCapabilitiesProvider);
    final themeSelection = ref.watch(appThemeSelectionProvider);
    final haptics = ref.watch(appHapticsProvider);
    final androidFocusProtection = ref.watch(
      focusProtectionPlatformSupportedProvider,
    );
    final syncedAccount =
        session?.isAuthenticated == true && capabilities.canUseSyncedExecution;
    final profileTimezone = capabilities.isLocalDemo && profile != null
        ? 'Device local (${DateTime.now().timeZoneName})'
        : profile?.timezone;

    final tokens = context.visualTokens;
    final theme = Theme.of(context);
    final wide =
        MediaQuery.sizeOf(context).width >= 1100 &&
        MediaQuery.textScalerOf(context).scale(16) < 24;
    final hosted = config?.isHostedEnvironment == true;
    final participation =
        hosted &&
        config?.requiresPilotParticipation == false &&
        syncedAccount &&
        profile?.hasCurrentPilotParticipation == false;
    final updates = ref.watch(appUpdatesSupportedProvider);
    final reminders = [if (syncedAccount) _Item.push, _Item.banners];
    final routed = [
      _Item.profile,
      _Item.privacy,
      _Item.about,
      _Item.appearance,
      if (syncedAccount) ...reminders,
    ].where((item) => item.name == widget.detail).firstOrNull;
    final selection = _selected ?? routed;
    final selected =
        !syncedAccount &&
            (selection == _Item.push || selection == _Item.banners)
        ? null
        : selection;
    final target = _selected == null ? widget.target : _target;
    final query = _query.text.trim();
    final planning = [
      _Item.setup,
      if (syncedAccount &&
          capabilities.canUseDeviceFocusProtection &&
          androidFocusProtection)
        _Item.block,
      _Item.budget,
      _Item.learn,
    ];
    final connections = [if (syncedAccount) _Item.health, _Item.calendar];
    const device = [_Item.appearance, _Item.haptic];
    const accountItems = [_Item.privacy, _Item.about];
    final visible = {
      _Item.profile,
      ...planning,
      ...reminders,
      ...connections,
      ...device,
      ...accountItems,
      _Item.signOut,
    };
    final profileContent = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _ProfileValue(label: 'Name', value: profile?.name),
        _ProfileValue(label: 'Email', value: profile?.email),
        SettingsTarget(
          active: target == 'timezone',
          child: _ProfileValue(label: 'Timezone', value: profileTimezone),
        ),
        _ProfileValue(
          label: 'Account',
          value: session == null
              ? null
              : session.isGuestSession
              ? 'Local guest'
              : 'Synced account',
          isLast: true,
        ),
        const SizedBox(height: AppSpacing.md),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: syncedAccount && !_isSavingTimezone
                ? _chooseTimezone
                : null,
            icon: _isSavingTimezone
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const AppMenuIcon(AppIcons.publicOutlined),
            label: Text(
              syncedAccount
                  ? 'Change timezone'
                  : 'Local dates follow this device',
            ),
          ),
        ),
        if (!syncedAccount) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(
            capabilities.isLocalDemo
                ? 'Guest/demo capture dates use this device clock; no account timezone is stored.'
                : 'Timezone changes are available only for a synced account.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ],
    );
    final profileView = AppCard(child: profileContent);
    final privacyView = <Widget>[
      if (hosted)
        SettingsTarget(
          active: target == 'notice',
          child: AppCard(
            padding: EdgeInsets.zero,
            child: ListTile(
              key: const ValueKey('pilot-privacy-notice-setting-entry'),
              leading: const AppMenuIcon(AppIcons.lockOutline),
              title: const Text('Pilot privacy notice'),
              subtitle: const Text(
                'Review adult participation, data processing, export, and deletion information.',
              ),
              trailing: const AppMenuIcon.end(),
              onTap: () => context.push(AppRoutes.pilotPrivacyNotice),
            ),
          ),
        ),
      if (participation)
        SettingsTarget(
          active: target == 'participation',
          child: AppCard(
            padding: EdgeInsets.zero,
            child: ListTile(
              key: const ValueKey('pilot-participation-setting-entry'),
              leading: const AppMenuIcon(AppIcons.check),
              title: const Text('Pilot confirmation (optional)'),
              subtitle: const Text(
                'Review the notice and confirm you are 18 or older.',
              ),
              trailing: const AppMenuIcon.end(),
              onTap: () => context.push(AppRoutes.pilotParticipation),
            ),
          ),
        ),

      _SettingsGroup('', [
        SettingsTarget(
          active: target == 'export',
          child: ListTile(
            enabled: syncedAccount && !_isExporting && !_isDeleting,
            leading: _isExporting
                ? const SizedBox.square(
                    dimension: 24,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const AppMenuIcon(AppIcons.downloadOutlined),
            title: const Text('Export data'),
            subtitle: syncedAccount
                ? const Text('Save or share a JSON copy')
                : null,
            trailing: AppMenuIcon.end(
              icon: syncedAccount
                  ? AppIcons.chevronRight
                  : AppIcons.lockOutline,
            ),
            onTap: syncedAccount && !_isExporting && !_isDeleting
                ? _exportData
                : null,
          ),
        ),
        SettingsTarget(
          active: target == 'delete',
          child: ListTile(
            enabled: syncedAccount && !_isDeleting && !_isExporting,
            leading: _isDeleting
                ? const SizedBox.square(
                    dimension: 24,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : AppMenuIcon(
                    AppIcons.deleteForeverOutlined,
                    color: syncedAccount
                        ? Theme.of(context).colorScheme.error
                        : null,
                  ),
            title: const Text('Delete account'),
            subtitle: syncedAccount
                ? const Text('Permanent · requires a sign-in within 15 minutes')
                : null,
            trailing: AppMenuIcon.end(
              icon: syncedAccount
                  ? AppIcons.chevronRight
                  : AppIcons.lockOutline,
            ),
            onTap: syncedAccount && !_isDeleting && !_isExporting
                ? _confirmDeleteAccount
                : null,
          ),
        ),
      ]),
    ];
    final aboutView = <Widget>[
      if (updates)
        SettingsTarget(
          active: target == 'updates',
          child: const AppUpdatesEntry(),
        ),
      if (config != null)
        SettingsTarget(
          active: target == 'build',
          child: AppCard(
            padding: EdgeInsets.zero,
            child: ListTile(
              key: const ValueKey('build-identity-setting'),
              leading: const AppMenuIcon(AppIcons.infoOutline),
              title: const Text('Build identity'),
              subtitle: Text(
                '${config.environment} · '
                '${config.appReleaseTag.isEmpty ? 'development' : config.appReleaseTag} · '
                '${config.appBuildSha.isEmpty
                    ? 'development'
                    : config.appBuildSha.length <= 12
                    ? config.appBuildSha
                    : config.appBuildSha.substring(0, 12)}',
              ),
            ),
          ),
        ),

      SettingsTarget(
        active: target == 'website',
        child: AppCard(
          padding: EdgeInsets.zero,
          child: ListTile(
            key: const ValueKey('product-website-setting-entry'),
            leading: const AppMenuIcon(AppIcons.publicOutlined),
            title: const Text('Website'),
            trailing: const AppMenuIcon.end(icon: AppIcons.openInNew),
            onTap: _openWebsite,
          ),
        ),
      ),
    ];
    final appearance = _AppearanceChoices(
      current: themeSelection,
      onTap: _saveAppearance,
    );

    void open(_Item item, [String? anchor]) {
      _searchFocus.unfocus();
      switch (item) {
        case _Item.calendar:
          context.push(AppRoutes.calendarIntegration);
        case _Item.setup:
          context.push('${AppRoutes.onboarding}?edit=1');
        case _Item.block:
          context.push(AppRoutes.focusProtection);
        case _Item.learn:
          context.push(AppRoutes.personalLearning);
        case _Item.push:
        case _Item.banners:
        case _Item.profile:
        case _Item.appearance:
        case _Item.privacy:
        case _Item.about:
          if (reminders.contains(item) && !syncedAccount) return;
          final router = GoRouter.maybeOf(context);
          if (wide || router == null) {
            _select(item, anchor);
          } else {
            router.push(
              Uri(
                path: AppRoutes.settings,
                queryParameters: {'detail': item.name},
              ).toString(),
              extra: anchor,
            );
          }
        case _Item.signOut:
        case _Item.haptic:
        case _Item.health:
        case _Item.budget:
          break;
      }
    }

    Widget tile(_Item item, {String? title, String? anchor}) {
      if (item == _Item.budget) {
        return const PreparationBudgetControl(compact: false);
      }
      if (item == _Item.haptic) {
        return SwitchListTile.adaptive(
          key: const ValueKey('haptic-feedback-setting'),
          secondary: const AppMenuIcon(AppIcons.vibrate),
          title: const Text('Haptic feedback'),
          subtitle: haptics.hasError
              ? const Text('Could not load setting')
              : null,
          value: haptics.valueOrNull ?? true,
          onChanged: _isSavingHaptics || !haptics.hasValue
              ? null
              : (enabled) async {
                  setState(() => _isSavingHaptics = true);
                  final controller = ref.read(appHapticsProvider.notifier);
                  final saved = await controller.select(enabled);
                  if (!mounted || !context.mounted) return;
                  setState(() => _isSavingHaptics = false);
                  if (!saved) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Could not save setting. Try again.'),
                      ),
                    );
                  } else if (enabled) {
                    controller.selection();
                  }
                },
        );
      }
      if (item == _Item.health) {
        return HealthConnectSettingsEntry(
          result: query.isNotEmpty
              ? 'Garmin via Android · Steps and sleep'
              : null,
        );
      }
      if (item == _Item.signOut) {
        return SizedBox(
          width: double.infinity,
          child: TextButton.icon(
            onPressed: _isSigningOut ? null : _signOut,
            icon: _isSigningOut
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(AppIcons.logoutOutlined),
            label: const Text('Sign out'),
          ),
        );
      }
      final locked =
          !syncedAccount && (item == _Item.learn || item == _Item.banners);
      final isProfile = item == _Item.profile;
      final name = profile?.name.trim() ?? '';
      final value = switch (item) {
        _Item.push => 'Android',
        _Item.banners => locked ? null : 'Banners',
        _Item.calendar => '.ics',
        _Item.appearance => _appearanceLabel(themeSelection),
        _Item.about =>
          updates &&
                  ref.watch(appUpdatesProvider).check == UpdateCheck.available
              ? 'Update available'
              : null,
        _ => null,
      };
      final stacked =
          MediaQuery.textScalerOf(context).scale(16) > 18 ||
          MediaQuery.sizeOf(context).width < 360 ||
          value == 'Liquid Glass Legacy';
      final subtitle = title != null
          ? item.label
          : item == _Item.calendar && query.isNotEmpty
          ? 'Read-only .ics file \u00b7 local copy'
          : isProfile && name.isNotEmpty
          ? 'Profile'
          : stacked
          ? value
          : null;
      final trailing = title == null && !stacked ? value : null;
      final key = switch (item) {
        _Item.profile => 'settings-profile-expansion',
        _Item.block => 'focus-protection-setting-entry',
        _Item.learn => 'personal-learning-setting-entry',
        _Item.appearance => 'appearance-setting-entry',
        _ => 'settings-${item.name}',
      };
      final chosen =
          wide &&
          item == (selected ?? _Item.appearance) &&
          (anchor == null || anchor == target);
      final row = ListTile(
        key: ValueKey(
          anchor == null ? key : 'settings-hit-${item.name}-$anchor',
        ),
        enabled: !locked,
        selected: chosen,
        selectedColor: tokens.textPrimary,
        selectedTileColor: tokens.brand.withValues(alpha: .14),
        leading: isProfile && name.isNotEmpty
            ? Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: tokens.outlineSoft),
                  color: tokens.surfaceInteractive,
                  gradient: theme.extension<AppLiquidGlass>() == null
                      ? null
                      : AppLiquidGlass.selection,
                ),
                child: Text(
                  name.characters.first.toUpperCase(),
                  style: theme.textTheme.titleMedium,
                ),
              )
            : AppMenuIcon(item.icon),
        title: Text(
          title ?? (isProfile && name.isNotEmpty ? name : item.label),
        ),
        subtitle: subtitle == null
            ? null
            : Text(
                isProfile && title == null && syncedAccount
                    ? 'Profile \u00b7 Synced account'
                    : subtitle,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: tokens.textSecondary,
                ),
              ),
        trailing: locked
            ? const AppMenuIcon.end(icon: AppIcons.lockOutline)
            : Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (trailing != null) ...[
                    Text(
                      trailing,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: tokens.textSecondary,
                      ),
                    ),
                    const SizedBox(width: 6),
                  ],
                  const AppMenuIcon.end(),
                ],
              ),
        onTap: locked ? null : () => open(item, anchor),
      );
      return row;
    }

    Widget group(String label, List<_Item> items, Color tone) =>
        _SettingsGroup(label, items.map((e) => tile(e)).toList(), color: tone);
    final hits = _search(
      query,
      visible,
      hosted: hosted,
      participation: participation,
      updates: updates,
      build: config != null,
      synced: syncedAccount,
    );
    final search = TextField(
      key: const ValueKey('settings-search'),
      controller: _query,
      focusNode: _searchFocus,
      autocorrect: false,
      enableSuggestions: false,
      textInputAction: TextInputAction.search,
      onChanged: (_) => setState(() {}),
      onSubmitted: (_) => _searchFocus.unfocus(),
      decoration: InputDecoration(
        hintText: 'Search settings',
        prefixIcon: const Icon(AppIcons.search, size: 20),
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(
          vertical: 12,
          horizontal: 12,
        ),
        fillColor: tokens.background.withValues(alpha: .46),
        filled: true,
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.lg),
          borderSide: BorderSide(color: tokens.outlineSoft),
        ),
        suffixIcon: _query.text.isEmpty
            ? null
            : IconButton(
                tooltip: 'Clear search',
                onPressed: () => setState(() {
                  _searchFocus.unfocus();
                  _query.clear();
                }),
                icon: const Icon(AppIcons.close, size: 18),
              ),
      ),
    );
    final menu = <Widget>[
      search,
      if (query.isEmpty) ...[
        _SettingsGroup('', [tile(_Item.profile)]),
        group('Planning & focus', planning, tokens.brand),
        group('Reminders', reminders, tokens.dataViolet),
        group('Connections', connections, tokens.success),
        if (!syncedAccount) const Text('Locked options need a synced account.'),
        group('This device', device, tokens.brand),
        group('Account & app', accountItems, tokens.textSecondary),
        tile(_Item.signOut),
      ] else if (hits.isEmpty)
        const Padding(
          padding: EdgeInsets.all(24),
          child: Center(child: Text('No results. Try “calendar” or “theme”.')),
        )
      else ...[
        _SettingsGroup('', [
          for (final h in hits) tile(h.item, title: h.title, anchor: h.target),
        ]),
        if (!syncedAccount) const Text('Locked options need a synced account.'),
      ],
    ];
    Widget stack(List<Widget> children) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (index, child) in children.indexed) ...[
          if (index > 0) const SizedBox(height: 16),
          child,
        ],
      ],
    );
    final detail = switch (selected) {
      _Item.profile => [profileView],
      _Item.privacy => privacyView,
      _Item.about => aboutView,
      _Item.banners || _Item.push when syncedAccount => [
        KeyedSubtree(
          key: _editorKey,
          child: reminderEditor(
            push: selected == _Item.push,
            target: target,
            embedded: true,
          ),
        ),
      ],
      _ => [appearance],
    };
    const actions = [AppHeaderActions(settingsSelected: true)];
    if (wide) {
      final label = selected == _Item.profile
          ? 'Account'
          : reminders.contains(selected)
          ? 'Reminders'
          : selected == _Item.appearance
          ? 'This device'
          : 'Account & app';
      return AppPage(
        title: 'Settings',
        compactHeader: true,
        actions: actions,
        viewportBody: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              flex: 38,
              child: SingleChildScrollView(primary: false, child: stack(menu)),
            ),
            const SizedBox(width: 28),
            Expanded(
              flex: 62,
              child: AppCard(
                padding: const EdgeInsets.all(22),
                child: SingleChildScrollView(
                  controller: _detailScroll,
                  child: stack([
                    Text(
                      label,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: tokens.textSecondary,
                      ),
                    ),
                    Text(
                      (selected ?? _Item.appearance).label,
                      style: theme.textTheme.headlineMedium,
                    ),
                    ...detail,
                  ]),
                ),
              ),
            ),
          ],
        ),
        children: const [],
      );
    }
    final list = AppPage(
      title: 'Settings',
      compactHeader: true,
      actions: actions,
      children: [stack(menu)],
    );
    final pane = selected == null
        ? null
        : AppPage(
            title: selected.label,
            compactHeader: true,
            backFallback: AppRoutes.settings,
            viewportBottomPadding: 0,
            viewportBody: Align(
              alignment: Alignment.topCenter,
              child: SingleChildScrollView(
                controller: _detailScroll,
                padding: const EdgeInsets.only(bottom: 120),
                child: stack(detail),
              ),
            ),
            children: const [],
          );
    if (routed != null) return pane!;
    if (GoRouter.maybeOf(context) != null && pane == null) return list;

    // Embedded Settings and a wide editor resized to phone width have
    // no pushed router entry. Keep their navigation local to Settings.
    return NavigatorPopHandler<void>(
      onPopWithResult: (_) => _navigator.currentState?.pop(),
      child: Navigator(
        key: _navigator,
        pages: [
          CupertinoPage<void>(child: list),
          if (pane != null)
            CupertinoPage<void>(key: ValueKey(selected), child: pane),
        ],
        onDidRemovePage: (page) {
          if (mounted && page.key == ValueKey(_selected)) _select(null);
        },
      ),
    );
  }

  Future<void> _openWebsite() async {
    try {
      if (await launchUrl(
        Uri.parse('https://mylifegraph-website.vercel.app/'),
        mode: LaunchMode.externalApplication,
        webOnlyWindowName: '_blank',
      )) {
        return;
      }
    } catch (_) {
      // Keep Settings intact if no browser is available on this device.
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Could not open website. Try again.')),
    );
  }

  Future<void> _chooseTimezone() async {
    final profile = ref.read(authControllerProvider).valueOrNull?.profile;
    if (profile == null) return;
    final timezone = await showDialog<String>(
      context: context,
      builder: (context) => _TimezoneDialog(current: profile.timezone),
    );
    if (!mounted || timezone == null || timezone == profile.timezone) return;
    final accountRepository = ref.read(accountSettingsRepositoryProvider);
    final authController = ref.read(authControllerProvider.notifier);
    setState(() => _isSavingTimezone = true);
    try {
      final saved = await accountRepository.updateTimezone(
        timezone,
        expectedRevision: profile.timezoneRevision,
      );
      authController.updateProfileTimezone(
        saved.timezone,
        revision: saved.revision,
      );
      await ref.read(projectionRefreshCoordinatorProvider).timezoneChanged();
      if (mounted) {
        _showMessage('Timezone updated to ${saved.timezone}.');
      }
    } on AccountTimezoneRejectedException {
      if (mounted) {
        _showMessage(
          'Timezone was not recognized. Choose another IANA timezone.',
        );
      }
    } on AccountProfileUpdateOutcomeUnknownException {
      if (mounted) {
        _showMessage(
          'Timezone update could not be confirmed. Select the same timezone again to retry safely, or sign in again to verify it before choosing another.',
        );
      }
    } on AccountSettingConflictException {
      if (mounted) {
        _showMessage(
          'Timezone changed elsewhere. Reload Settings and try again.',
        );
      }
    } catch (_) {
      if (mounted) {
        _showMessage('Could not update the timezone. Try again.');
      }
    } finally {
      if (mounted) setState(() => _isSavingTimezone = false);
    }
  }

  Future<void> _exportData() async {
    final accountRepository = ref.read(accountSettingsRepositoryProvider);
    final exportSaver = ref.read(accountExportSaverProvider);
    final sharePositionOrigin = _sharePositionOrigin();
    setState(() => _isExporting = true);
    try {
      final export = await accountRepository.exportAccount();
      if (!mounted) return;
      final result = await exportSaver.save(
        suggestedName: _exportFileName(DateTime.now().toUtc()),
        export: export,
        sharePositionOrigin: sharePositionOrigin,
      );
      if (!mounted) return;
      _showMessage(switch (result) {
        AccountExportSaveResult.saved => 'Account export saved.',
        AccountExportSaveResult.shared =>
          'Account export handoff opened on this device.',
        AccountExportSaveResult.cancelled =>
          'Export cancelled. No destination was selected.',
        AccountExportSaveResult.shareDismissed =>
          'Share dismissed. No destination was selected; the platform may retain a temporary protected cache copy until cleanup.',
      });
    } on AccountExportTooLargeException {
      if (mounted) {
        _showMessage(
          'The current export cannot include this much data. Nothing was exported; remove data only if you already intended to, then try again.',
        );
      }
    } catch (_) {
      if (mounted) {
        _showMessage('Could not export account data. Try again.');
      }
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }

  Rect? _sharePositionOrigin() {
    final renderObject = context.findRenderObject();
    if (renderObject is! RenderBox || !renderObject.hasSize) {
      return null;
    }
    return renderObject.localToGlobal(Offset.zero) & renderObject.size;
  }

  Future<void> _confirmDeleteAccount() async {
    final expectedUserId = ref
        .read(authControllerProvider)
        .valueOrNull
        ?.profile
        .id;
    if (expectedUserId == null) {
      _showMessage('Your account identity is unavailable. Sign in again.');
      return;
    }
    final confirmed =
        await showDialog<bool>(
          context: context,
          builder: (_) => const _DeleteAccountDialog(),
        ) ??
        false;
    if (!mounted || !confirmed) return;
    final accountRepository = ref.read(accountSettingsRepositoryProvider);
    final authController = ref.read(authControllerProvider.notifier);
    final authNotice = ref.read(authNoticeProvider.notifier);
    setState(() => _isDeleting = true);
    try {
      await authController.prepareAccountDeletion();
      if (ref.read(authControllerProvider).valueOrNull?.profile.id !=
          expectedUserId) {
        throw const AccountSettingsAccessException(
          'Your account changed before deletion could start.',
        );
      }
      final result = await accountRepository.deleteAccount(
        expectedUserId: expectedUserId,
      );
      if (!result.journalDurable) {
        authController.enterAccountDeletionRecovery(result);
        authNotice.state = const AuthNotice(
          'Deletion is paused before the recovery journal was confirmed. Retry from the deletion recovery screen; your account stays signed in for that retry.',
          isError: true,
        );
        if (mounted) setState(() => _isDeleting = false);
        return;
      }
      authNotice.state = AuthNotice(
        result.isCompleted
            ? 'Account and saved synced data deleted.'
            : 'Deletion was durably accepted and will finish in the background.',
      );
    } on AccountRecentAuthenticationRequiredException {
      if (mounted) {
        _showMessage(
          'For safety, sign out and sign in again, then return here to delete the account.',
        );
        setState(() => _isDeleting = false);
      }
      return;
    } on AccountDeletionOutcomeUnknownException {
      try {
        final recovery = await authController.retryAccountDeletion();
        authNotice.state = AuthNotice(
          recovery?.journalDurable == true
              ? 'Deletion was durably accepted. Finish sign-out from the recovery screen.'
              : 'Deletion could not yet be confirmed. Retry the same request from the recovery screen.',
          isError: recovery?.journalDurable != true,
        );
      } catch (_) {
        authNotice.state = const AuthNotice(
          'Deletion could not yet be confirmed. Reopen the app while signed in to retry the same request.',
          isError: true,
        );
      }
      if (mounted) setState(() => _isDeleting = false);
      return;
    } catch (_) {
      if (mounted) {
        _showMessage('Could not delete the account. You remain signed in.');
      }
      if (mounted) setState(() => _isDeleting = false);
      return;
    }
    try {
      await authController.finalizeDeletedAccount(
        coachCredentialsAlreadyCleared: true,
      );
    } catch (_) {
      if (mounted) {
        _showMessage(
          'The account was deleted and this device was signed out. Sign-out on another active device could not be confirmed.',
        );
      }
    } finally {
      if (mounted) setState(() => _isDeleting = false);
    }
  }

  Future<void> _saveAppearance(AppThemeId selected) async {
    if (selected == ref.read(appThemeSelectionProvider)) return;
    final controller = ref.read(appThemeSelectionProvider.notifier);
    final saved = await controller.select(selected);
    if (!saved && mounted) {
      _showMessage('Could not save the appearance setting. Try again.');
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
      );
  }

  Future<void> _signOut() async {
    final authController = ref.read(authControllerProvider.notifier);
    setState(() => _isSigningOut = true);
    try {
      await authController.signOut();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not sign out. Try again.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSigningOut = false);
      }
    }
  }
}

String _exportFileName(DateTime utcNow) {
  String two(int value) => value.toString().padLeft(2, '0');
  return 'mylifegraph-export-${utcNow.year}-${two(utcNow.month)}-'
      '${two(utcNow.day)}.json';
}

String _appearanceLabel(AppThemeId id) => switch (id) {
  AppThemeId.dark => 'Dark',
  AppThemeId.light => 'Light',
  AppThemeId.space => 'Space',
  AppThemeId.liquidGlass => 'Liquid Glass',
  AppThemeId.liquidGlassLegacy => 'Liquid Glass Legacy',
};

String _appearanceDescription(AppThemeId id) => switch (id) {
  AppThemeId.dark => 'Calm dark tones',
  AppThemeId.light => 'Bright neutral',
  AppThemeId.space => 'Animated violet and cyan',
  AppThemeId.liquidGlass => 'Dark glass · Default',
  AppThemeId.liquidGlassLegacy => 'Original graphite and silver',
};

IconData _appearanceIcon(AppThemeId id) => switch (id) {
  AppThemeId.dark => AppIcons.darkModeOutlined,
  AppThemeId.light => AppIcons.lightModeOutlined,
  AppThemeId.space => AppIcons.autoAwesomeRounded,
  AppThemeId.liquidGlass => AppIcons.autoAwesomeRounded,
  AppThemeId.liquidGlassLegacy => AppIcons.darkModeOutlined,
};

class _AppearanceChoices extends StatelessWidget {
  const _AppearanceChoices({required this.current, required this.onTap});
  final AppThemeId current;
  final ValueChanged<AppThemeId> onTap;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final single =
          box.maxWidth < 300 || MediaQuery.textScalerOf(context).scale(16) > 20;
      return Wrap(
        spacing: 10,
        runSpacing: 10,
        children: [
          for (final id in const [
            AppThemeId.liquidGlass,
            AppThemeId.liquidGlassLegacy,
            AppThemeId.dark,
            AppThemeId.light,
            AppThemeId.space,
          ])
            SizedBox(
              width: single ? box.maxWidth : (box.maxWidth - 10) / 2,
              child: _AppearanceOption(
                id: id,
                selected: current == id,
                onTap: () => onTap(id),
              ),
            ),
        ],
      );
    },
  );
}

class _AppearanceOption extends StatelessWidget {
  const _AppearanceOption({
    required this.id,
    required this.selected,
    required this.onTap,
  });

  final AppThemeId id;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final previewTokens = AppTheme.resolve(id).extension<AppVisualTokens>()!;
    final label = _appearanceLabel(id);
    final description = _appearanceDescription(id);
    return AppSurface(
      key: ValueKey('appearance-option-${id.name}'),
      variant: AppSurfaceVariant.interactive,
      selected: selected,
      semanticLabel: '$label, $description',
      onTap: onTap,
      padding: const EdgeInsets.all(10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ExcludeSemantics(
            child: Container(
              height: 78,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: previewTokens.background,
                gradient: AppTheme.resolve(
                  id,
                ).extension<AppLiquidGlass>()?.base,
                borderRadius: BorderRadius.circular(AppRadii.md),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    _appearanceIcon(id),
                    size: 18,
                    color: previewTokens.brand,
                  ),
                  const Spacer(),
                  Container(
                    height: 26,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    decoration: BoxDecoration(
                      color: previewTokens.surfaceInteractive,
                      borderRadius: BorderRadius.circular(AppRadii.sm),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Divider(
                            color: previewTokens.textSecondary,
                            thickness: 2,
                          ),
                        ),
                        const SizedBox(width: 18),
                        CircleAvatar(
                          radius: 6,
                          backgroundColor: previewTokens.brand,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: Theme.of(context).textTheme.titleSmall,
                ),
              ),
              if (selected) const Icon(AppIcons.checkCircle, size: 18),
            ],
          ),
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 34),
            child: Text(
              description,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        ],
      ),
    );
  }
}

class _TimezoneDialog extends StatefulWidget {
  const _TimezoneDialog({required this.current});

  final String current;

  @override
  State<_TimezoneDialog> createState() => _TimezoneDialogState();
}

class _TimezoneDialogState extends State<_TimezoneDialog> {
  static const _customValue = '__custom_iana_timezone__';
  String? _selected;
  late final TextEditingController _customController;

  @override
  void initState() {
    super.initState();
    final curated = isSupportedAccountTimezone(widget.current);
    _selected = curated ? widget.current : _customValue;
    _customController = TextEditingController(
      text: curated ? '' : widget.current,
    );
  }

  @override
  void dispose() {
    _customController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      scrollable: true,
      title: const Text('Account timezone'),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DropdownButtonFormField<String>(
              initialValue: _selected,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'IANA timezone',
                helperText:
                    'Used for local dates, briefings, reviews, and budgets.',
              ),
              items: [
                for (final timezone in supportedAccountTimezones)
                  DropdownMenuItem(value: timezone, child: Text(timezone)),
                const DropdownMenuItem(
                  value: _customValue,
                  child: Text('Enter another IANA timezone…'),
                ),
              ],
              onChanged: (value) => setState(() => _selected = value),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'New rule-based proposals and recurring commitments use this timezone. Existing preparation reservations keep their saved instants; imported calendar files do not refresh automatically.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            if (_selected == _customValue) ...[
              const SizedBox(height: AppSpacing.md),
              TextField(
                controller: _customController,
                autofocus: true,
                decoration: const InputDecoration(
                  labelText: 'Custom IANA timezone',
                  hintText: 'Africa/Johannesburg',
                ),
                onChanged: (_) => setState(() {}),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: !isValidAccountTimezone(_selectedTimezone)
              ? null
              : () => Navigator.of(context).pop(_selectedTimezone.trim()),
          child: const Text('Save timezone'),
        ),
      ],
    );
  }

  String get _selectedTimezone =>
      _selected == _customValue ? _customController.text : _selected ?? '';
}

class _DeleteAccountDialog extends StatefulWidget {
  const _DeleteAccountDialog();

  @override
  State<_DeleteAccountDialog> createState() => _DeleteAccountDialogState();
}

class _DeleteAccountDialogState extends State<_DeleteAccountDialog> {
  final _confirmationController = TextEditingController();

  @override
  void dispose() {
    _confirmationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final confirmed = _confirmationController.text == 'DELETE';
    return AlertDialog(
      scrollable: true,
      title: const Text('Delete account permanently?'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'This permanently deletes the synced account and owned data. This action cannot be undone. For safety, you must have signed in within the last 15 minutes.',
          ),
          const SizedBox(height: AppSpacing.md),
          TextField(
            controller: _confirmationController,
            autofocus: true,
            decoration: const InputDecoration(
              labelText: 'Type DELETE to confirm',
            ),
            onChanged: (_) => setState(() {}),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: confirmed ? () => Navigator.of(context).pop(true) : null,
          style: FilledButton.styleFrom(
            backgroundColor: Theme.of(context).colorScheme.error,
            foregroundColor: Theme.of(context).colorScheme.onError,
          ),
          child: const Text('Delete account'),
        ),
      ],
    );
  }
}

class _ProfileValue extends StatelessWidget {
  const _ProfileValue({
    required this.label,
    required this.value,
    this.isLast = false,
  });

  final String label;
  final String? value;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final displayValue = value?.trim();
    return Padding(
      padding: EdgeInsets.only(bottom: isLast ? 0 : AppSpacing.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 88,
            child: Text(label, style: Theme.of(context).textTheme.bodyMedium),
          ),
          Expanded(
            child: Text(
              displayValue == null || displayValue.isEmpty
                  ? 'Not available'
                  : displayValue,
              style: Theme.of(context).textTheme.bodyLarge,
            ),
          ),
        ],
      ),
    );
  }
}
