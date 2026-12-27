import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_spacing.dart';
import '../../../../core/constants/app_radii.dart';
import '../../../../core/navigation/app_routes.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/theme/app_visual_tokens.dart';
import '../../../../core/widgets/app_editor.dart';
import '../../../../core/widgets/app_menu_icon.dart';
import '../../../../core/widgets/app_page.dart';
import '../../../../core/widgets/app_settings_group.dart';
import '../../application/focus_protection_gateway.dart';
import '../../domain/focus_protection.dart';

class FocusProtectionSettingsPage extends ConsumerStatefulWidget {
  const FocusProtectionSettingsPage({this.permissionsOnly = false, super.key});
  final bool permissionsOnly;

  @override
  ConsumerState<FocusProtectionSettingsPage> createState() =>
      _FocusProtectionSettingsPageState();
}

class _FocusProtectionSettingsPageState
    extends ConsumerState<FocusProtectionSettingsPage>
    with WidgetsBindingObserver {
  FocusProtectionStatus? _status;
  List<InstalledLaunchableApp>? _apps;
  bool _appsExpanded = false;
  final _appsHeadingKey = GlobalKey();
  String _query = '';
  bool _busy = true;
  String? _error;
  int _operationGeneration = 0;
  static const _weekdays = ['Mo', 'Tu', 'We', 'Th', 'Fr', 'Sa', 'Su'];
  static const _dayNames = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];

  String _clock(int minute) =>
      TimeOfDay(hour: minute ~/ 60, minute: minute % 60).format(context);

  String _ruleSummary(AppBlockingRule rule) => [
    if (rule.focus) 'Focus', if (rule.always) 'Always',
    if (rule.weekly) '${(rule.weekdays.toList()..sort()).map((d) => _weekdays[d - 1]).join(' ')} · ${_clock(rule.startMinute)}–${_clock(rule.endMinute)}',
    if (rule.untilEpochMs > DateTime.now().millisecondsSinceEpoch) 'Timer active',
    if (!rule.focus && !rule.always && !rule.weekly && rule.untilEpochMs <= DateTime.now().millisecondsSinceEpoch) 'No active rules',
  ].join(' · ');

  Future<void> _editSchedule(FocusProtectionConfiguration configuration, {String? package, String? label}) async {
    final rule = configuration.ruleFor(package ?? configuration.selectedPackages.first);
    final days = rule.weekdays.toSet();
    var start = rule.startMinute;
    var end = rule.endMinute;
    var focus = rule.focus;
    var weekly = rule.weekly;
    var always = rule.always;
    var until = rule.untilEpochMs;
    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, update) {
          Future<void> pickTime(bool isStart) async {
            final current = isStart ? start : end;
            final picked = await showTimePicker(
              context: sheetContext,
              initialTime: TimeOfDay(hour: current ~/ 60, minute: current % 60),
            );
            if (picked != null && sheetContext.mounted) {
              update(() {
                final minute = picked.hour * 60 + picked.minute;
                if (isStart) {
                  start = minute;
                } else {
                  end = minute;
                }
              });
            }
          }

          return SafeArea(
            child: SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      label ?? 'Rules for selected apps',
                      style: Theme.of(sheetContext).textTheme.titleLarge,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text(package == null ? 'Applies to all selected apps. Rules can overlap.' : 'Block when any selected rule is active.'),
                    CheckboxListTile(contentPadding: EdgeInsets.zero, title: const Text('During Focus'), value: focus, onChanged: (v) => update(() => focus = v!)),
                    CheckboxListTile(contentPadding: EdgeInsets.zero, title: const Text('Always'), value: always, onChanged: (v) => update(() => always = v!)),
                    CheckboxListTile(contentPadding: EdgeInsets.zero, title: const Text('Weekly schedule'), value: weekly, onChanged: (v) => update(() => weekly = v!)),
                    if (weekly) ...[
                    LayoutBuilder(
                      builder: (context, constraints) => SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: SizedBox(
                          width: constraints.maxWidth < 322
                              ? 322
                              : constraints.maxWidth,
                          child: Row(
                            children: [
                              for (var day = 1; day <= 7; day++)
                                Expanded(
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 1,
                                    ),
                                    child: Semantics(
                                      selected: days.contains(day),
                                      button: true,
                                      label: _dayNames[day - 1],
                                      child: Tooltip(
                                        message: _dayNames[day - 1],
                                        child: InkWell(
                                          key: ValueKey(
                                            'blocking-weekday-$day',
                                          ),
                                          onTap: () => update(() {
                                            days.contains(day)
                                                ? days.remove(day)
                                                : days.add(day);
                                          }),
                                          child: AnimatedContainer(
                                            duration:
                                                MediaQuery.of(
                                                  sheetContext,
                                                ).disableAnimations
                                                ? Duration.zero
                                                : const Duration(
                                                    milliseconds: 160,
                                                  ),
                                            constraints: const BoxConstraints(
                                              minHeight: 44,
                                            ),
                                            alignment: Alignment.center,
                                            decoration: BoxDecoration(
                                              color: days.contains(day)
                                                  ? Theme.of(sheetContext)
                                                        .colorScheme
                                                        .primaryContainer
                                                  : Theme.of(sheetContext)
                                                        .colorScheme
                                                        .surfaceContainerHighest,
                                              borderRadius:
                                                  BorderRadius.circular(
                                                    AppRadii.sm,
                                                  ),
                                            ),
                                            child: Text(
                                              _weekdays[day - 1],
                                              textAlign: TextAlign.center,
                                              style: Theme.of(sheetContext)
                                                  .textTheme
                                                  .labelMedium
                                                  ?.copyWith(
                                                    color: days.contains(day)
                                                        ? Theme.of(sheetContext)
                                                              .colorScheme
                                                              .onPrimaryContainer
                                                        : Theme.of(sheetContext)
                                                              .colorScheme
                                                              .onSurface,
                                                  ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => pickTime(true),
                            child: Text('From ${_clock(start)}'),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => pickTime(false),
                            child: Text('Until ${_clock(end)}'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      days.isEmpty
                          ? 'Select at least one day.'
                          : start == end
                          ? 'Choose different start and end times.'
                          : end < start
                          ? 'Ends the next day · Device time'
                          : 'Device time',
                      style: Theme.of(sheetContext).textTheme.bodySmall,
                    ),
                    ],
                    const SizedBox(height: AppSpacing.sm),
                    Text('Block now', style: Theme.of(sheetContext).textTheme.titleSmall),
                    Wrap(spacing: AppSpacing.xs, children: [
                      for (final minutes in [15, 60, 120]) ActionChip(
                        label: Text(minutes < 60 ? '${minutes}m' : '${minutes ~/ 60}h'),
                        onPressed: () => update(() => until = DateTime.now().add(Duration(minutes: minutes)).millisecondsSinceEpoch)),
                      if (until > DateTime.now().millisecondsSinceEpoch) ActionChip(label: const Text('Clear timer'), onPressed: () => update(() => until = 0)),
                    ]),
                    if (until > DateTime.now().millisecondsSinceEpoch) Text('Until ${TimeOfDay.fromDateTime(DateTime.fromMillisecondsSinceEpoch(until)).format(sheetContext)}', style: Theme.of(sheetContext).textTheme.bodySmall),
                    const SizedBox(height: AppSpacing.md),
                    FilledButton(
                      onPressed: weekly && (days.isEmpty || start == end)
                          ? null
                          : () => Navigator.pop(sheetContext, true),
                      child: const Text('Save rules'),
                    ),
                    TextButton(
                      onPressed: () => Navigator.pop(sheetContext, false),
                      child: const Text('Cancel'),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
    if (mounted && confirmed == true && _status != null) {
      await _save(
        _status!.configuration.copyWith(
          appRules: {..._status!.configuration.appRules,
            for (final target in package == null ? configuration.selectedPackages : {package})
              target: AppBlockingRule(focus: focus, weekly: weekly, always: always, weekdays: days.isEmpty ? rule.weekdays : days,
                startMinute: start, endMinute: start == end ? (end + 1) % 1440 : end, untilEpochMs: until)},
        ),
      );
    }
  }

  bool get _configurationLocked => _status?.lease?.isActive == true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    Future.microtask(_load);
  }

  @override
  void dispose() {
    _operationGeneration++;
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && !_busy) {
      _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final status = _status;
    final configuration = status?.configuration;
    final enabled = configuration?.enabled == true;
    final controlsEnabled = !_busy && !_configurationLocked;
    final timerChannel = status?.blockingTimerChannel;
    final timerHint = switch (timerChannel) {
      BlockingTimerChannel.appOff => 'Allow notifications in Android first.',
      BlockingTimerChannel.channelOff => 'Enable this channel in Android.',
      BlockingTimerChannel.needsException => 'Check the Do Not Disturb exception.',
      _ => null,
    };
    final apps = (_apps ?? const <InstalledLaunchableApp>[])
        .where(
          (app) =>
              _query.isEmpty ||
              app.label.toLowerCase().contains(_query.toLowerCase()) ||
              app.packageName.toLowerCase().contains(_query.toLowerCase()),
        )
        .toList(growable: false);

    final largeText = MediaQuery.textScalerOf(context).scale(16) > 20;
    // The disabled permission row already explains its effect. Preserve
    // every other warning, including inconsistent or unknown native state.
    final limitations = status?.warnings.where((warning) {
      if (warning == FocusProtectionWarning.accessibilityDisabled) {
        return status.accessibilityEnabled;
      }
      if (warning == FocusProtectionWarning.notificationPolicyMissing) {
        return status.notificationPolicyGranted;
      }
      return true;
    }).toList() ?? const <FocusProtectionWarning>[];
    return AppPage(
      title: widget.permissionsOnly ? 'Permissions & limits' : 'Focus protection',
      maxWidth: 680,
      subtitle: 'App blocking · This device only',
      compactHeader: true,
      backFallback: AppRoutes.settings,
      actions: [
        IconButton(
          tooltip: 'Refresh protection status',
          onPressed: _busy ? null : _load,
          icon: const Icon(AppIcons.refresh),
        ),
      ],
      children: [
        if (_busy && status == null)
          const AppCard(
            child: Center(
              child: Padding(
                padding: EdgeInsets.all(AppSpacing.lg),
                child: CircularProgressIndicator(),
              ),
            ),
          )
        else if (_error != null && status == null)
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Protection status unavailable',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(_error!),
                const SizedBox(height: AppSpacing.md),
                OutlinedButton(onPressed: _load, child: const Text('Retry')),
              ],
            ),
          )
        else if (configuration != null) ...[
          if (_configurationLocked)
            const AppCard(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(AppIcons.lockOutline),
                  SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      'Focus is active. Finish, abandon, or use emergency release to edit. Settings unlock at its planned end.',
                    ),
                  ),
                ],
              ),
            ),
          AppSettingsGroup('', [
            SwitchListTile(
              key: const ValueKey('focus-protection-master-switch'),
              value: configuration.enabled,
              onChanged: controlsEnabled
                  ? (value) => _save(configuration.copyWith(enabled: value))
                  : null,
              secondary: largeText ? null : const AppMenuIcon(AppIcons.lockOutline),
              title: const Text('Enable protection'),
            ),
            SwitchListTile(
              secondary: largeText ? null : const AppMenuIcon(AppIcons.squaresFour),
              value: configuration.blockSelectedApps,
              onChanged: controlsEnabled && enabled
                  ? (value) => _save(configuration.copyWith(blockSelectedApps: value))
                  : null,
              title: const Text('Block selected apps'),
              subtitle: const Text('Includes browsers'),
            ),
            if (configuration.blockSelectedApps && !widget.permissionsOnly)
              Padding(
                padding: const EdgeInsets.all(AppSpacing.sm),
                child: OutlinedButton.icon(
                  icon: const Icon(AppIcons.tuneOutlined),
                  label: const Text('Rules for selected apps'),
                  onPressed: controlsEnabled && enabled && configuration.selectedPackages.isNotEmpty
                      ? () => _editSchedule(configuration) : null,
                ),
              ),
            SwitchListTile(
              key: const ValueKey('blocking-timers-in-dnd'),
              secondary: largeText ? null : const AppMenuIcon(AppIcons.timerOutlined),
              title: const Text('Show timers in Do Not Disturb'),
              subtitle: Text(
                !configuration.showBlockingTimersInDnd
                    ? 'Hidden during Do Not Disturb'
                    : switch (timerChannel) {
                        BlockingTimerChannel.focusRestricted => 'Focus silencing can hide timers.',
                        BlockingTimerChannel.system => 'Android may hide timers.',
                        _ => 'Silent · App blocking only',
                      },
              ),
              value: configuration.showBlockingTimersInDnd,
              onChanged: controlsEnabled && enabled && configuration.blockSelectedApps
                  ? (value) => _save(configuration.copyWith(showBlockingTimersInDnd: value))
                  : null,
            ),
            SwitchListTile(
              secondary: largeText ? null : const AppMenuIcon(AppIcons.notificationsNone),
              value: configuration.silenceNotifications,
              onChanged: controlsEnabled && enabled
                  ? (value) => _save(configuration.copyWith(silenceNotifications: value))
                  : null,
              title: const Text('Silence during Focus'),
              subtitle: const Text('Alarms, favorite/repeated callers and media stay allowed.'),
            ),
          ]),
          AppSettingsGroup('Android permissions', [
            if (enabled && configuration.blockSelectedApps &&
                configuration.showBlockingTimersInDnd && timerHint != null)
              _PermissionRow(
                title: 'Blocking timers',
                description: timerHint,
                granted: false,
                enabled: !_busy,
                onPressed: _openBlockingTimerSettings,
              ),
            _PermissionRow(
              title: 'Accessibility access',
              description: status!.accessibilityEnabled
                  ? 'Allowed. Website address bars need separate consent.'
                  : 'Off. App blocking needs this access.',
              granted: status.accessibilityEnabled,
              enabled: !_busy,
              onPressed: _openAccessibilitySettings,
            ),
            _PermissionRow(
              title: 'Do Not Disturb access',
              description: status.notificationPolicyGranted
                  ? 'Focus rule and blocking timers'
                  : 'Off · Needed for automatic exceptions',
              granted: status.notificationPolicyGranted,
              enabled: !_busy,
              onPressed: _openNotificationPolicySettings,
            ),
          ]),
          if (!widget.permissionsOnly) AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  key: _appsHeadingKey,
                  children: [
                    Expanded(
                      child: Text(
                        'Apps to block',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                    Text('${configuration.selectedPackages.length} selected'),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                const Text('Saved only on this device. Never uploaded.'),
                const SizedBox(height: AppSpacing.md),
                if (!_appsExpanded)
                  OutlinedButton(
                    key: const ValueKey('load-focus-protection-apps'),
                    onPressed: controlsEnabled && enabled
                        ? () {
                            if (_apps == null) {
                              _loadAppsWithDisclosure();
                            } else {
                              setState(() => _appsExpanded = true);
                            }
                          }
                        : null,
                    child: const Text('Choose apps'),
                  )
                else ...[
                  Wrap(
                    spacing: AppSpacing.sm,
                    children: [
                      TextButton.icon(
                        key: const ValueKey('collapse-focus-apps-top'),
                        onPressed: _collapseApps,
                        icon: const Icon(AppIcons.expandLess),
                        label: const Text('Hide apps'),
                      ),
                      TextButton(
                        onPressed:
                            controlsEnabled &&
                                enabled &&
                                configuration.selectedPackages.isNotEmpty
                            ? () => _save(
                                configuration.copyWith(selectedPackages: {}),
                              )
                            : null,
                        child: const Text('Deselect all'),
                      ),
                      TextButton(
                        onPressed: controlsEnabled && enabled
                            ? () => _selectSocialApps(configuration)
                            : null,
                        child: const Text('Block social media'),
                      ),
                    ],
                  ),
                  TextField(
                    enabled: controlsEnabled && enabled,
                    decoration: const InputDecoration(
                      labelText: 'Search installed apps',
                    ),
                    onChanged: (value) => setState(() => _query = value),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  if (apps.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: AppSpacing.md),
                      child: Text('No matching selectable apps.'),
                    )
                  else
                    for (final app in apps)
                      CheckboxListTile(
                        key: ValueKey('focus-app-${app.packageName}'),
                        contentPadding: EdgeInsets.zero,
                        value: configuration.selectedPackages.contains(
                          app.packageName,
                        ),
                        onChanged: controlsEnabled && enabled
                            ? (selected) => _toggleApp(
                                configuration,
                                app.packageName,
                                selected == true,
                              )
                            : null,
                        title: Tooltip(
                          message: app.packageName,
                          child: Text(app.label),
                        ),
                        subtitle: configuration.selectedPackages.contains(app.packageName)
                            ? Text(_ruleSummary(configuration.ruleFor(app.packageName))) : null,
                        secondary: configuration.selectedPackages.contains(app.packageName)
                            ? IconButton(tooltip: 'Rules for ${app.label}', icon: const Icon(AppIcons.tuneOutlined),
                                onPressed: controlsEnabled && enabled ? () => _editSchedule(configuration, package: app.packageName, label: app.label) : null) : null,
                        controlAffinity: ListTileControlAffinity.leading,
                      ),
                  TextButton.icon(
                    key: const ValueKey('collapse-focus-apps-bottom'),
                    onPressed: _collapseApps,
                    icon: const Icon(AppIcons.expandLess),
                    label: const Text('Hide apps'),
                  ),
                ],
              ],
            ),
          ),
          if (limitations.isNotEmpty)
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Current limitations',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  for (final warning in limitations)
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                      child: Text(focusProtectionWarningText(warning)),
                    ),
                ],
              ),
            ),
          AppCard(
            padding: EdgeInsets.zero,
            child: ExpansionTile(
              shape: const Border(),
              collapsedShape: const Border(),
              childrenPadding: const EdgeInsets.fromLTRB(
                AppSpacing.md, 0, AppSpacing.md, AppSpacing.md,
              ),
              leading: largeText ? null : const AppMenuIcon(AppIcons.shieldOutlined),
              title: const Text('Privacy & limits'),
              children: const [
                Text(
                  'MyLifeGraph tries to pause blocked apps and move them to the background. Some audio may continue. Website protection reads only supported address bars with separate consent. No messages or page content are read or uploaded. Settings, calls, alarms and uninstall remain available.',
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Future<void> _load() async {
    if (!mounted) return;
    final generation = ++_operationGeneration;
    bool isCurrent() => mounted && generation == _operationGeneration;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final status = await ref
          .read(focusProtectionGatewayProvider)
          .readStatus();
      if (!isCurrent()) return;
      setState(() => _status = status);
    } catch (_) {
      if (!isCurrent()) return;
      setState(() => _error = 'Could not read this device setting.');
    } finally {
      if (isCurrent()) setState(() => _busy = false);
    }
  }

  Future<bool> _save(FocusProtectionConfiguration configuration) async {
    if (_busy || _configurationLocked) return false;
    final generation = ++_operationGeneration;
    bool isCurrent() => mounted && generation == _operationGeneration;
    setState(() => _busy = true);
    try {
      final status = await ref
          .read(focusProtectionGatewayProvider)
          .saveConfiguration(configuration);
      if (!isCurrent()) return false;
      setState(() => _status = status);
      return true;
    } catch (_) {
      if (isCurrent()) {
        _showMessage('Could not save Focus protection on this device.');
      }
      return false;
    } finally {
      if (isCurrent()) setState(() => _busy = false);
    }
  }

  Future<void> _loadAppsWithDisclosure() async {
    var configuration = _status!.configuration;
    if (!configuration.hasConsent(focusProtectionAppCatalogConsent)) {
      final agreed = await _showDisclosure(
        title: 'Allow installed-app lookup?',
        body:
            'MyLifeGraph will ask Android only for launchable apps so you can choose which ones to block. It saves selected package names locally and uploads nothing.',
        agreeLabel: 'Agree and show apps',
      );
      if (agreed != true || !mounted) return;
      configuration = _withConsent(
        configuration,
        focusProtectionAppCatalogConsent,
      );
      final saved = await _save(configuration);
      if (!saved || !mounted || _status == null) return;
    }
    final generation = ++_operationGeneration;
    bool isCurrent() => mounted && generation == _operationGeneration;
    setState(() => _busy = true);
    try {
      final apps = await ref
          .read(focusProtectionGatewayProvider)
          .listLaunchableApps();
      if (!isCurrent()) return;
      setState(() {
        _apps = apps;
        _appsExpanded = true;
      });
    } catch (_) {
      if (isCurrent()) {
        _showMessage('Could not load launchable apps on this device.');
      }
    } finally {
      if (isCurrent()) setState(() => _busy = false);
    }
  }

  Future<void> _openAccessibilitySettings() async {
    var configuration = _status!.configuration;
    if (!configuration.hasConsent(focusProtectionAccessibilityConsent)) {
      final agreed = await _showDisclosure(
        title: 'Allow app blocking?',
        body:
            'MyLifeGraph detects blocked apps, shows a block screen and tries to pause playback by sending them to the background. Website address bars require separate consent. No messages or page contents are read or uploaded.',
        agreeLabel: 'Agree and open settings',
      );
      if (agreed != true || !mounted) return;
      configuration = _withConsent(
        configuration,
        focusProtectionAccessibilityConsent,
      );
      final saved = await _save(configuration);
      if (!saved || !mounted) return;
    }
    try {
      await ref
          .read(focusProtectionGatewayProvider)
          .openAccessibilitySettings();
    } catch (_) {
      _showMessage('Could not open Android Accessibility settings.');
    }
  }

  Future<void> _openBlockingTimerSettings() async {
    final gateway = ref.read(focusProtectionGatewayProvider);
    if (gateway is! BlockingTimerSettingsGateway) {
      _showMessage('Timer settings are unavailable on this device.');
      return;
    }
    try {
      await (gateway as BlockingTimerSettingsGateway).openBlockingTimerSettings();
    } catch (_) {
      if (mounted) _showMessage('Could not open Android timer settings.');
    }
  }

  Future<void> _openNotificationPolicySettings() async {
    var configuration = _status!.configuration;
    if (!configuration.hasConsent(focusProtectionNotificationPolicyConsent)) {
      final agreed = await _showDisclosure(
        title: 'Allow notification silencing?',
        body:
            'MyLifeGraph can use one rule to silence notifications during Focus and request an exception for silent blocking timers when enabled. It does not read or delete notifications or change other apps’ rules.',
        agreeLabel: 'Agree and open settings',
      );
      if (agreed != true || !mounted) return;
      configuration = _withConsent(
        configuration,
        focusProtectionNotificationPolicyConsent,
      );
      final saved = await _save(configuration);
      if (!saved || !mounted) return;
    }
    try {
      await ref
          .read(focusProtectionGatewayProvider)
          .openNotificationPolicySettings();
    } catch (_) {
      _showMessage('Could not open Android Do Not Disturb settings.');
    }
  }

  FocusProtectionConfiguration _withConsent(
    FocusProtectionConfiguration configuration,
    String kind,
  ) {
    return configuration.copyWith(
      consentVersions: {
        ...configuration.consentVersions,
        kind: focusProtectionConsentVersion,
      },
    );
  }

  Future<bool?> _showDisclosure({
    required String title,
    required String body,
    required String agreeLabel,
  }) {
    return showDialog<bool>(
      context: context,
      builder: (_) => AppConfirmationDialog(
        title: title,
        icon: AppIcons.shieldOutlined,
        cancelLabel: 'Not now',
        confirmLabel: agreeLabel,
        message: body,
      ),
    );
  }

  void _toggleApp(
    FocusProtectionConfiguration configuration,
    String packageName,
    bool selected,
  ) {
    final packages = configuration.selectedPackages.toSet();
    selected ? packages.add(packageName) : packages.remove(packageName);
    _save(configuration.copyWith(selectedPackages: packages));
  }

  void _collapseApps() {
    setState(() => _appsExpanded = false);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final headingContext = _appsHeadingKey.currentContext;
      if (mounted && headingContext != null) {
        Scrollable.ensureVisible(headingContext);
      }
    });
  }

  void _selectSocialApps(FocusProtectionConfiguration configuration) {
    // Exact package IDs, intersected with the native, essential-app-safe catalog.
    const socialPackages = {
      'com.instagram.android',
      'com.twitter.android',
      'com.facebook.katana',
      'com.facebook.lite',
      'com.instagram.barcelona',
      'com.zhiliaoapp.musically',
      'com.zhiliaoapp.musically.go',
      'com.ss.android.ugc.trill',
      'com.snapchat.android',
      'com.reddit.frontpage',
      'com.pinterest',
      'com.linkedin.android',
      'com.google.android.youtube',
    };
    final matches = (_apps ?? const <InstalledLaunchableApp>[])
        .map((app) => app.packageName)
        .where(socialPackages.contains)
        .toSet();
    if (matches.isEmpty) {
      _showMessage(
        'No matching social media apps installed. You can still choose apps manually.',
      );
      return;
    }
    _save(
      configuration.copyWith(
        selectedPackages: {...configuration.selectedPackages, ...matches},
      ),
    );
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
      );
  }
}

class _PermissionRow extends StatelessWidget {
  const _PermissionRow({
    required this.title,
    required this.description,
    required this.granted,
    required this.enabled,
    required this.onPressed,
  });

  final String title;
  final String description;
  final bool granted;
  final bool enabled;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: MediaQuery.textScalerOf(context).scale(16) > 20
          ? null
          : AppMenuIcon(
              granted ? AppIcons.checkCircleOutline : AppIcons.warningAmberOutlined,
              color: granted ? context.visualTokens.success : context.visualTokens.attention,
            ),
      title: Text(title),
      subtitle: Text(description),
      trailing: const AppMenuIcon.end(icon: AppIcons.settingsOutlined),
      onTap: enabled ? onPressed : null,
    );
  }
}

String focusProtectionWarningText(FocusProtectionWarning warning) {
  return switch (warning) {
    FocusProtectionWarning.accessibilityDisabled =>
      'App blocking is unavailable until Accessibility access is enabled.',
    FocusProtectionWarning.notificationPolicyMissing =>
      'Notifications cannot be silenced until Do Not Disturb access is enabled.',
    FocusProtectionWarning.dndUnsupported =>
      'Notification silencing requires Android 10 or newer.',
    FocusProtectionWarning.noAppsSelected =>
      'App blocking is on, but no apps are selected.',
    FocusProtectionWarning.zenRuleMissingOrOverridden =>
      'Android could not confirm the MyLifeGraph Focus rule, or it was disabled, removed, or overridden.',
    FocusProtectionWarning.nativeFailure =>
      'Android protection status could not be confirmed. The Focus session continues.',
  };
}
