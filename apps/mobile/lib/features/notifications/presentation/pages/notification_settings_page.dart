import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:my_life_graph/core/theme/app_icons.dart';

import '../../../../composition/notifications_providers.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/widgets/app_editor.dart';
import '../../../../core/navigation/app_routes.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_info_disclosure.dart';
import '../../../../core/widgets/app_menu_icon.dart';
import '../../../../core/widgets/app_page.dart';
import '../../../../core/widgets/app_settings_group.dart';
import '../../../../core/widgets/settings_target.dart';
import '../../domain/entities/notification_delivery.dart';

class NotificationSettingsPage extends ConsumerStatefulWidget {
  const NotificationSettingsPage({
    this.embedded = false,
    this.target,
    super.key,
  });
  final bool embedded;
  final String? target;

  @override
  ConsumerState<NotificationSettingsPage> createState() =>
      _NotificationSettingsPageState();
}

class _NotificationSettingsPageState
    extends ConsumerState<NotificationSettingsPage> {
  DateTime? _draftRevision;
  bool _dirty = false;
  bool _deliveryEnabled = false;
  bool _focusPrompt = true;
  bool _recoveryPrompt = true;
  bool _weeklySummary = true;
  bool _quietHoursEnabled = false;
  String _quietStartsAt = '22:00';
  String _quietEndsAt = '07:00';
  int _dailyLimit = 2;

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(notificationSettingsProvider);
    final controller = ref.read(notificationSettingsProvider.notifier);
    final settings = state.settings;
    if (settings != null &&
        _draftRevision != settings.updatedAt &&
        !state.isSaving) {
      _applySettings(settings);
    }

    if (state.isLoading && settings == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (state.error != null && settings == null) {
      return _NotificationSettingsLoadError(onRetry: controller.load);
    }
    if (settings == null) {
      return _NotificationSettingsLoadError(onRetry: controller.load);
    }
    final controlsEnabled =
        !state.isSaving &&
        !state.isLoading &&
        !state.requiresExactRetry &&
        !state.requiresReload;

    final compact = MediaQuery.textScalerOf(context).scale(16) > 20;
    final children = <Widget>[
      AppSettingsGroup('', [
        AppInfoDisclosure(
          topic: 'Delivery details',
          description:
              'Android push is separate (Push reminders). Categories and quiet hours do not enable delivery. Banners never include private check-in details.',
          keyPrefix: 'notification-info',
          headerBuilder: (context, info) => Row(
            children: [
              const SizedBox(width: 3),
              info,
              Expanded(
                child: SwitchListTile(
                  contentPadding: const EdgeInsetsDirectional.only(
                    start: 1,
                    end: 14,
                  ),
                  key: const ValueKey('notification-delivery-consent'),
                  value: _deliveryEnabled,
                  onChanged: controlsEnabled
                      ? (value) => setState(() {
                          _deliveryEnabled = value;
                          _dirty = true;
                        })
                      : null,
                  title: const Text('Allow in-app banners'),
                  subtitle: const Text('While the app is open'),
                ),
              ),
            ],
          ),
        ),
        if (settings.consentedAt != null && !_deliveryEnabled)
          const Padding(
            padding: EdgeInsets.all(AppSpacing.sm),
            child: Text(
              'Saved Inbox items stay available.',
              key: ValueKey('notification-consent-status'),
            ),
          ),
      ]),
      AppSettingsGroup('Show banners for', [
        _categorySwitch(
          key: 'notification-category-recovery',
          title: 'Recovery mode',
          subtitle: 'When Today suggests it',
          value: _recoveryPrompt,
          enabled: controlsEnabled,
          onChanged: (value) => _setDraft(() => _recoveryPrompt = value),
        ),
        _categorySwitch(
          key: 'notification-category-weekly',
          title: 'Weekly review',
          subtitle: 'Mondays · Previous week',
          value: _weeklySummary,
          enabled: controlsEnabled,
          onChanged: (value) => _setDraft(() => _weeklySummary = value),
        ),
      ]),
      AppSettingsGroup('Schedule', [
        SettingsTarget(
          active: widget.target == 'quiet',
          child: SwitchListTile(
            key: const ValueKey('notification-quiet-hours-enabled'),
            value: _quietHoursEnabled,
            onChanged: controlsEnabled
                ? (value) => _setDraft(() => _quietHoursEnabled = value)
                : null,
            secondary: compact
                ? null
                : const AppMenuIcon(AppIcons.darkModeOutlined),
            title: const Text('Quiet hours'),
            subtitle: _quietHoursEnabled
                ? const Text('Profile time zone')
                : null,
          ),
        ),
        if (_quietHoursEnabled) ...[
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: AppSpacing.xs,
            ),
            child: Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                OutlinedButton.icon(
                  key: const ValueKey('notification-quiet-start'),
                  onPressed: controlsEnabled
                      ? () => _chooseTime(isStart: true)
                      : null,
                  icon: const Icon(AppIcons.bedtimeOutlined),
                  label: Text('Starts $_quietStartsAt'),
                ),
                OutlinedButton.icon(
                  key: const ValueKey('notification-quiet-end'),
                  onPressed: controlsEnabled
                      ? () => _chooseTime(isStart: false)
                      : null,
                  icon: const Icon(AppIcons.wbSunnyOutlined),
                  label: Text('Ends $_quietEndsAt'),
                ),
              ],
            ),
          ),
        ],
        SettingsTarget(
          active: widget.target == 'limit',
          child: ListTile(
            leading: compact ? null : const AppMenuIcon(AppIcons.tuneOutlined),
            title: const Text('Daily limit'),
            trailing: DropdownButtonHideUnderline(
              child: DropdownButton<int>(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
                key: const ValueKey('notification-daily-limit'),
                value: _dailyLimit,
                onChanged: controlsEnabled
                    ? (value) {
                        if (value != null) {
                          _setDraft(() => _dailyLimit = value);
                        }
                      }
                    : null,
                items: [
                  for (var value = 1; value <= 5; value++)
                    DropdownMenuItem(value: value, child: Text('$value')),
                ],
              ),
            ),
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
                    ? 'The save could not be confirmed. Your choices are still here. Retry unchanged or reload.'
                    : 'These settings could not be saved. Reload the current settings and try again.',
                key: const ValueKey('notification-settings-error'),
              ),
              const SizedBox(height: AppSpacing.md),
              if (state.requiresExactRetry)
                OutlinedButton.icon(
                  key: const ValueKey('notification-settings-exact-retry'),
                  onPressed: state.isSaving ? null : controller.retryExact,
                  icon: const Icon(AppIcons.replayOutlined),
                  label: const Text('Retry unchanged'),
                )
              else
                OutlinedButton.icon(
                  onPressed: state.isSaving ? null : controller.load,
                  icon: const Icon(AppIcons.refresh),
                  label: const Text('Reload settings'),
                ),
            ],
          ),
        ),
      SizedBox(
        width: double.infinity,
        child: FilledButton.icon(
          key: const ValueKey('notification-settings-save'),
          onPressed: controlsEnabled && _dirty ? _save : null,
          icon: state.isSaving
              ? const SizedBox.square(
                  dimension: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(AppIcons.saveOutlined),
          label: const Text('Save'),
        ),
      ),
    ];
    final body = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final child in children) ...[
          if (child != children.first) const SizedBox(height: AppSpacing.md),
          child,
        ],
      ],
    );
    if (widget.embedded) return body;
    return AppPage(
      title: 'In-app reminders',
      maxWidth: 720,
      compactHeader: true,
      backFallback: AppRoutes.settings,
      children: [body],
    );
  }

  Widget _categorySwitch({
    required String key,
    required String title,
    required String subtitle,
    required bool value,
    required bool enabled,
    required ValueChanged<bool> onChanged,
  }) {
    return SettingsTarget(
      active: key == 'notification-category-${widget.target}',
      child: SwitchListTile(
        key: ValueKey(key),
        secondary: MediaQuery.textScalerOf(context).scale(16) > 20
            ? null
            : AppMenuIcon(
                key.endsWith('weekly')
                    ? AppIcons.calendarTodayOutlined
                    : AppIcons.heartbeat,
              ),
        value: value,
        onChanged: enabled ? onChanged : null,
        title: Text(title),
        subtitle: Text(subtitle),
      ),
    );
  }

  void _applySettings(NotificationSettings settings) {
    _draftRevision = settings.updatedAt;
    _deliveryEnabled = settings.inAppDeliveryEnabled;
    _focusPrompt = settings.categories.focusPrompt;
    _recoveryPrompt = settings.categories.recoveryPrompt;
    _weeklySummary = settings.categories.weeklySummary;
    _quietHoursEnabled = settings.quietHours != null;
    _quietStartsAt = settings.quietHours?.startsAt ?? '22:00';
    _quietEndsAt = settings.quietHours?.endsAt ?? '07:00';
    _dailyLimit = settings.dailyLimit;
    _dirty = false;
  }

  void _setDraft(VoidCallback update) {
    setState(() {
      update();
      _dirty = true;
    });
  }

  Future<void> _chooseTime({required bool isStart}) async {
    final current = _parseTime(isStart ? _quietStartsAt : _quietEndsAt);
    final chosen = await showTimePicker(context: context, initialTime: current);
    if (!mounted || chosen == null) return;
    final value = _formatTime(chosen);
    _setDraft(() {
      if (isStart) {
        _quietStartsAt = value;
      } else {
        _quietEndsAt = value;
      }
    });
  }

  Future<void> _save() async {
    if (_quietHoursEnabled && _quietStartsAt == _quietEndsAt) {
      _showMessage('Quiet hours need different start and end times.');
      return;
    }
    final settings = ref.read(notificationSettingsProvider).settings;
    if (settings == null) return;
    if (_deliveryEnabled && !settings.inAppDeliveryEnabled) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AppConfirmationDialog(
          title: 'Allow in-app banners?',
          icon: AppIcons.notificationsNone,
          message:
              'Banners turn on only with your explicit consent. They show fixed, privacy-safe messages while the app is open.',
          confirmLabel: 'Allow while open',
          confirmKey: const ValueKey('notification-consent-confirm'),
        ),
      );
      if (confirmed != true || !mounted) return;
    }
    final saved = await ref
        .read(notificationSettingsProvider.notifier)
        .save(
          inAppDeliveryEnabled: _deliveryEnabled,
          categories: NotificationCategories(
            focusPrompt: _focusPrompt,
            recoveryPrompt: _recoveryPrompt,
            weeklySummary: _weeklySummary,
          ),
          quietHours: _quietHoursEnabled
              ? NotificationQuietHours(
                  startsAt: _quietStartsAt,
                  endsAt: _quietEndsAt,
                )
              : null,
          dailyLimit: _dailyLimit,
        );
    if (mounted && saved) _showMessage('In-app reminder settings saved.');
  }

  TimeOfDay _parseTime(String value) {
    final parts = value.split(':');
    return TimeOfDay(hour: int.parse(parts[0]), minute: int.parse(parts[1]));
  }

  String _formatTime(TimeOfDay value) =>
      '${value.hour.toString().padLeft(2, '0')}:'
      '${value.minute.toString().padLeft(2, '0')}';

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }
}

class _NotificationSettingsLoadError extends StatelessWidget {
  const _NotificationSettingsLoadError({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(AppIcons.cloudOffOutlined, size: 36),
            const SizedBox(height: AppSpacing.md),
            const Text('Could not load in-app reminder settings.'),
            const SizedBox(height: AppSpacing.md),
            OutlinedButton.icon(
              onPressed: onRetry,
              icon: const Icon(AppIcons.refresh),
              label: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }
}
