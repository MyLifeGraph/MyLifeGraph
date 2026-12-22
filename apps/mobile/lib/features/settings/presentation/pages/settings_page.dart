import 'package:flutter/material.dart';

import 'package:my_life_graph/core/theme/app_icons.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../composition/projection_refresh_providers.dart';
import '../../../../composition/widgets/preparation_budget_control.dart';
import '../../../../composition/widgets/health_connect_settings_entry.dart';
import '../../../../composition/widgets/push_settings_entry.dart';
import '../../../../composition/widgets/app_updates_entry.dart';
import '../../../../core/capabilities/app_surface_capabilities.dart';
import '../../../../core/constants/app_radii.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/feedback/app_haptics.dart';
import '../../../../core/navigation/app_routes.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/app_liquid_glass.dart';
import '../../../../core/theme/app_theme_selection_provider.dart';
import '../../../../core/theme/app_visual_tokens.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_page.dart';
import '../../../../core/widgets/app_surface.dart';
import '../../../focus_protection/application/focus_protection_gateway.dart';
import 'package:my_life_graph/composition/auth_providers.dart';
import 'package:my_life_graph/composition/widgets/app_header_actions.dart';
import '../../domain/account_settings.dart';
import '../providers/account_settings_providers.dart';

class _SettingsGroup extends StatelessWidget {
  const _SettingsGroup({required this.label, required this.children});

  final String label;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    label: label,
    child: AppCard(
      padding: const EdgeInsets.all(AppSpacing.xs),
      child: Column(
        children: [
          for (var index = 0; index < children.length; index++) ...[
            if (index > 0)
              const Divider(height: 1, indent: 56, endIndent: AppSpacing.md),
            children[index],
          ],
        ],
      ),
    ),
  );
}

class SettingsPage extends ConsumerStatefulWidget {
  const SettingsPage({super.key});

  @override
  ConsumerState<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends ConsumerState<SettingsPage> {
  bool _isSigningOut = false;
  bool _isSavingTimezone = false;
  bool _isExporting = false;
  bool _isDeleting = false;
  bool _isSavingHaptics = false;
  bool _profileExpanded = false;

  @override
  Widget build(BuildContext context) {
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

    final glassName =
        AppLiquidGlass.violetOf(context) &&
        profile?.name.trim().isNotEmpty == true;
    final primary = <Widget>[
      AppCard(
        padding: EdgeInsets.zero,
        child: ExpansionTile(
          key: const ValueKey('settings-profile-expansion'),
          initiallyExpanded: _profileExpanded,
          onExpansionChanged: (expanded) =>
              setState(() => _profileExpanded = expanded),
          leading: const Icon(AppIcons.personOutlineRounded),
          title: Text(glassName ? profile!.name : 'Profile'),
          subtitle: glassName
              ? const Text('Profile')
              : profile?.name == null
              ? null
              : Text(profile!.name),
          shape: const Border(),
          collapsedShape: const Border(),
          childrenPadding: const EdgeInsets.all(AppSpacing.md),
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _ProfileValue(label: 'Name', value: profile?.name),
                _ProfileValue(label: 'Email', value: profile?.email),
                _ProfileValue(label: 'Timezone', value: profileTimezone),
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
                        : const Icon(AppIcons.publicOutlined),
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
            ),
          ],
        ),
      ),
      _SettingsGroup(
        label: 'Planning and learning',
        children: [
          ListTile(
            leading: const Icon(AppIcons.tuneOutlined),
            title: const Text('Setup and commitments'),
            trailing: const Icon(AppIcons.chevronRight),
            onTap: () => context.push('${AppRoutes.onboarding}?edit=1'),
          ),
          if (syncedAccount && androidFocusProtection)
            ListTile(
              key: const ValueKey('focus-protection-setting-entry'),
              leading: const Icon(AppIcons.lockOutline),
              title: const Text('App blocking'),
              trailing: const Icon(AppIcons.chevronRight),
              onTap: () => context.push(AppRoutes.focusProtection),
            ),
          ListTile(
            key: const ValueKey('personal-learning-setting-entry'),
            enabled: syncedAccount,
            leading: const Icon(AppIcons.psychologyAltOutlined),
            title: const Text('Personal learning'),
            trailing: Icon(
              syncedAccount ? AppIcons.chevronRight : AppIcons.lockOutline,
            ),
            onTap: syncedAccount
                ? () => context.push(AppRoutes.personalLearning)
                : null,
          ),
          const PreparationBudgetControl(compact: false),
        ],
      ),
      if (syncedAccount) const HealthConnectSettingsEntry(),
      if (syncedAccount) const PushSettingsEntry(),
      _SettingsGroup(
        label: 'Tools and connections',
        children: [
          ListTile(
            enabled: syncedAccount,
            leading: const Icon(AppIcons.notificationsActiveOutlined),
            title: const Text('In-app reminders'),
            subtitle: syncedAccount
                ? const Text('Banners while the app is open')
                : null,
            trailing: Icon(
              syncedAccount ? AppIcons.chevronRight : AppIcons.lockOutline,
            ),
            onTap: syncedAccount
                ? () => context.push(AppRoutes.notificationSettings)
                : null,
          ),
          ListTile(
            leading: const Icon(AppIcons.calendarMonthOutlined),
            title: const Text('Calendar import (optional)'),
            subtitle: const Text('Read-only .ics file · local copy'),
            trailing: const Icon(AppIcons.chevronRight),
            onTap: () => context.push(AppRoutes.calendarIntegration),
          ),
          ListTile(
            key: const ValueKey('product-website-setting-entry'),
            leading: const Icon(AppIcons.publicOutlined),
            title: const Text('Website'),
            trailing: const Icon(AppIcons.openInNew),
            onTap: _openWebsite,
          ),
        ],
      ),
      if (!syncedAccount)
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: AppSpacing.sm),
          child: Text('Locked options need a synced account.'),
        ),
    ];
    final account = <Widget>[
      _SettingsGroup(
        label: 'Appearance and feedback',
        children: [
          ListTile(
            key: const ValueKey('appearance-setting-entry'),
            leading: Icon(_appearanceIcon(themeSelection)),
            title: const Text('Appearance'),
            subtitle: Text(_appearanceLabel(themeSelection)),
            trailing: const Icon(AppIcons.chevronRight),
            onTap: _chooseAppearance,
          ),
          SwitchListTile.adaptive(
            key: const ValueKey('haptic-feedback-setting'),
            title: const Text('Haptic feedback'),
            subtitle: Text(
              haptics.hasError
                  ? 'Could not load setting'
                  : 'Subtle taps · This device',
            ),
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
          ),
        ],
      ),
      const AppUpdatesEntry(),
      if (config?.isHostedEnvironment == true)
        AppCard(
          padding: EdgeInsets.zero,
          child: ListTile(
            key: const ValueKey('pilot-privacy-notice-setting-entry'),
            leading: const Icon(AppIcons.lockOutline),
            title: const Text('Pilot privacy notice'),
            subtitle: const Text(
              'Review adult participation, data processing, export, and deletion information.',
            ),
            trailing: const Icon(AppIcons.chevronRight),
            onTap: () => context.push(AppRoutes.pilotPrivacyNotice),
          ),
        ),
      if (config?.isHostedEnvironment == true &&
          config?.requiresPilotParticipation == false &&
          syncedAccount &&
          profile?.hasCurrentPilotParticipation == false)
        AppCard(
          padding: EdgeInsets.zero,
          child: ListTile(
            key: const ValueKey('pilot-participation-setting-entry'),
            leading: const Icon(AppIcons.check),
            title: const Text('Pilot confirmation (optional)'),
            subtitle: const Text(
              'Review the notice and confirm you are 18 or older.',
            ),
            trailing: const Icon(AppIcons.chevronRight),
            onTap: () => context.push(AppRoutes.pilotParticipation),
          ),
        ),
      if (config != null)
        AppCard(
          padding: EdgeInsets.zero,
          child: ListTile(
            key: const ValueKey('build-identity-setting'),
            leading: const Icon(AppIcons.infoOutline),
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
      _SettingsGroup(
        label: 'Account and appearance',
        children: [
          ListTile(
            enabled: syncedAccount && !_isExporting && !_isDeleting,
            leading: _isExporting
                ? const SizedBox.square(
                    dimension: 24,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(AppIcons.downloadOutlined),
            title: const Text('Export data'),
            subtitle: syncedAccount
                ? const Text('Save or share a JSON copy')
                : null,
            trailing: Icon(
              syncedAccount ? AppIcons.chevronRight : AppIcons.lockOutline,
            ),
            onTap: syncedAccount && !_isExporting && !_isDeleting
                ? _exportData
                : null,
          ),
          ListTile(
            enabled: syncedAccount && !_isDeleting && !_isExporting,
            leading: _isDeleting
                ? const SizedBox.square(
                    dimension: 24,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Icon(
                    AppIcons.deleteForeverOutlined,
                    color: syncedAccount
                        ? Theme.of(context).colorScheme.error
                        : null,
                  ),
            title: const Text('Delete account'),
            subtitle: syncedAccount
                ? const Text('Permanent · requires a sign-in within 15 minutes')
                : null,
            trailing: Icon(
              syncedAccount ? AppIcons.chevronRight : AppIcons.lockOutline,
            ),
            onTap: syncedAccount && !_isDeleting && !_isExporting
                ? _confirmDeleteAccount
                : null,
          ),
        ],
      ),
      SizedBox(
        width: double.infinity,
        child: OutlinedButton.icon(
          onPressed: _isSigningOut ? null : _signOut,
          icon: _isSigningOut
              ? const SizedBox.square(
                  dimension: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(AppIcons.logoutOutlined),
          label: const Text('Sign out'),
        ),
      ),
    ];
    final wide =
        MediaQuery.sizeOf(context).width >= 1100 &&
        MediaQuery.textScalerOf(context).scale(16) < 24;
    Widget stack(List<Widget> items) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final child in items) ...[
          if (child != items.first) const SizedBox(height: AppSpacing.md),
          child,
        ],
      ],
    );
    return AppPage(
      title: 'Settings',
      compactHeader: true,
      actions: const [AppHeaderActions(settingsSelected: true)],
      children: [
        if (wide)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: stack(primary)),
              const SizedBox(width: AppSpacing.lg),
              Expanded(child: stack(account)),
            ],
          )
        else ...[
          ...primary,
          ...account,
        ],
      ],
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

  Future<void> _chooseAppearance() async {
    final current = ref.read(appThemeSelectionProvider);
    final selected = await showDialog<AppThemeId>(
      context: context,
      builder: (_) => _AppearanceDialog(current: current),
    );
    if (!mounted || selected == null || selected == current) return;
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

class _AppearanceDialog extends StatelessWidget {
  const _AppearanceDialog({required this.current});

  final AppThemeId current;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      scrollable: true,
      title: const Text('Choose appearance'),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final id in AppThemeId.values) ...[
              _AppearanceOption(
                id: id,
                selected: current == id,
                onTap: () => Navigator.of(context).pop(id),
              ),
              if (id != AppThemeId.values.last)
                const SizedBox(height: AppSpacing.sm),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
      ],
    );
  }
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
    final swatches = [
      previewTokens.background,
      previewTokens.surfaceInteractive,
      previewTokens.brand,
    ];
    final label = _appearanceLabel(id);
    final description = _appearanceDescription(id);
    return AppSurface(
      key: ValueKey('appearance-option-${id.name}'),
      variant: AppSurfaceVariant.interactive,
      selected: selected,
      semanticLabel: '$label, $description',
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppIconBadge(icon: _appearanceIcon(id)),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      description,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
              if (selected) ...[
                const SizedBox(width: AppSpacing.xs),
                const Icon(AppIcons.check, size: 20),
              ],
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          ExcludeSemantics(
            child: Wrap(
              spacing: AppSpacing.xs,
              children: [
                for (final swatch in swatches)
                  Container(
                    width: 32,
                    height: 20,
                    decoration: BoxDecoration(
                      color: swatch,
                      borderRadius: BorderRadius.circular(AppRadii.sm),
                      border: Border.all(color: context.visualTokens.focus),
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
