import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../composition/push_providers.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/platform/push_platform.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/widgets/app_editor.dart';
import '../../../../core/widgets/app_info_disclosure.dart';
import '../../../../core/widgets/app_menu_icon.dart';
import '../../../../core/widgets/app_settings_group.dart';
import '../../../../core/widgets/app_page.dart';
import '../../../../core/widgets/settings_target.dart';

class PushSettingsPage extends ConsumerStatefulWidget {
  const PushSettingsPage({this.embedded = false, this.target, super.key});
  final bool embedded;
  final String? target;
  @override
  ConsumerState<PushSettingsPage> createState() => _PushSettingsPageState();
}

class _PushSettingsPageState extends ConsumerState<PushSettingsPage> {
  Map<String, dynamic>? _draft;
  int? _revision;
  bool _dirty = false;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(pushProvider.notifier).refresh();
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(pushProvider);
    final cloud = state.cloud;
    if (cloud != null && !_dirty && !state.busy) {
      _draft = {
        for (final key in [
          'enabled',
          'sleep',
          'deadlines',
          'patterns',
          if (cloud.settings['streak'] is bool) 'streak',
          if (cloud.settings.containsKey('morning')) ...[
            'morning',
            'evening',
            'morning_time',
            'evening_time',
          ],
          'quiet_start',
          'quiet_end',
        ])
          key: cloud.settings[key],
      };
      _revision = cloud.revision;
    }
    final draft = _draft;
    final editable = !state.busy && state.error == null && draft != null;
    final compact = MediaQuery.textScalerOf(context).scale(16) > 20;
    Widget notice(String message) => Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Text(message, style: Theme.of(context).textTheme.bodySmall),
    );
    final children = <Widget>[
      if (state.busy) const LinearProgressIndicator(),
      if (state.error != null)
        Text(
          state.error!,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: Theme.of(context).colorScheme.error,
          ),
        ),
      if (cloud != null && !cloud.available)
        notice('Push is not activated on this server yet.'),
      if (!PushPlatform.supported)
        notice(
          'Enable on your Android phone. You can turn reminders off here.',
        ),
      if (PushPlatform.supported && !state.configured && !state.busy)
        notice('Install a push-enabled APK to connect this phone.'),
      if (draft != null) ...[
        if (widget.target != null &&
            widget.target != 'quiet' &&
            !draft.containsKey(widget.target))
          notice('This reminder is unavailable on this server.'),
        AppSettingsGroup('', [
          SwitchListTile.adaptive(
            secondary: compact
                ? null
                : const AppMenuIcon(AppIcons.notificationsActiveOutlined),
            title: const Text('Important reminders'),
            subtitle: const Text('Even when the app is closed.'),
            value: draft['enabled'] == true,
            onChanged:
                editable &&
                    (draft['enabled'] == true ||
                        (PushPlatform.supported &&
                            state.configured &&
                            cloud!.available))
                ? (value) {
                    if (value &&
                        (!PushPlatform.supported ||
                            !state.configured ||
                            !cloud!.available)) {
                      return;
                    }
                    setState(() {
                      draft['enabled'] = value;
                      _dirty = true;
                    });
                  }
                : null,
          ),
        ]),
        if (draft.containsKey('streak') || draft.containsKey('morning')) ...[
          const SizedBox(height: AppSpacing.md),
          AppSettingsGroup('Check-ins & streak', [
            if (draft.containsKey('streak'))
              _category(
                draft,
                'streak',
                'Streak reminders',
                AppIcons.localFireDepartmentOutlined,
                editable,
              ),
            if (draft.containsKey('morning')) ...[
              _category(
                draft,
                'morning',
                'Morning check-in',
                AppIcons.wbSunnyOutlined,
                editable,
              ),
              _category(
                draft,
                'evening',
                'Evening check-in',
                AppIcons.bedtimeOutlined,
                editable,
              ),
            ],
          ]),
        ],
        const SizedBox(height: AppSpacing.md),
        AppSettingsGroup('Other reminders', [
          _category(
            draft,
            'sleep',
            'Before bedtime',
            AppIcons.bedtimeOutlined,
            editable,
          ),
          _category(
            draft,
            'deadlines',
            "Today's deadlines",
            AppIcons.calendarTodayOutlined,
            editable,
          ),
          _category(
            draft,
            'patterns',
            'Important patterns',
            AppIcons.stackedBarChartOutlined,
            editable,
          ),
        ]),
        const SizedBox(height: AppSpacing.md),
        AppSettingsGroup('Schedule', [
          SettingsTarget(
            active: widget.target == 'quiet',
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: AppSpacing.xs,
              ),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final compact =
                      constraints.maxWidth <
                      306 * MediaQuery.textScalerOf(context).scale(14) / 14;
                  Widget clock(String key) => TextButton(
                    style: compact
                        ? TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.sm,
                            ),
                          )
                        : null,
                    onPressed: editable ? () => _pickTime(key) : null,
                    child: Text(
                      draft[key] as String,
                      semanticsLabel:
                          "${key == 'quiet_start' ? 'Quiet hours start' : 'Quiet hours end'} ${draft[key]}",
                    ),
                  );
                  final clocks = [
                    clock('quiet_start'),
                    const Text('–'),
                    clock('quiet_end'),
                  ];
                  if (compact) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Quiet hours'),
                        Wrap(
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: clocks,
                        ),
                      ],
                    );
                  }
                  return Row(
                    children: [
                      const AppMenuIcon(AppIcons.darkModeOutlined),
                      const SizedBox(width: 12),
                      const Expanded(child: Text('Quiet hours')),
                      ...clocks,
                    ],
                  );
                },
              ),
            ),
          ),
        ]),
        AppInfoDisclosure(
          topic: 'Reminder limits',
          keyPrefix: 'push-limits',
          useDialog: true,
          description: draft.containsKey('streak')
              ? 'Per 24 h: up to 2 streak, 2 check-in and 2 other reminders. Patterns once per 30 days. Saved check-ins are skipped.'
              : draft.containsKey('morning')
              ? 'Up to 2 check-in reminders plus 2 other reminders per 24 hours. Patterns once per 30 days. Saved check-ins are skipped.'
              : 'Up to 2 reminders per 24 hours. Patterns once per 30 days.',
          headerBuilder: (context, info) => Row(
            children: [
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Reminder limits',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
              info,
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        AppEditorActions(
          primary: FilledButton(
            onPressed: editable && _dirty ? _save : null,
            child: const Text('Save'),
          ),
          secondary: TextButton(
            onPressed: state.busy
                ? null
                : () {
                    setState(() => _dirty = false);
                    ref.read(pushProvider.notifier).refresh();
                  },
            child: const Text('Reload'),
          ),
        ),
        if (PushPlatform.supported)
          TextButton(
            onPressed: () => const PushPlatform().call<void>('openSettings'),
            child: const Text('Android permissions'),
          ),
      ] else if (!state.busy)
        TextButton(
          onPressed: () => ref.read(pushProvider.notifier).refresh(),
          child: const Text('Reload'),
        ),
    ];
    final body = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    );
    if (widget.embedded) return body;
    return Scaffold(
      body: AppPage(
        title: 'Push reminders',
        maxWidth: 720,
        compactHeader: true,
        backFallback: '/settings',
        children: [body],
      ),
    );
  }

  Widget _category(
    Map<String, dynamic> draft,
    String id,
    String title,
    IconData icon,
    bool editable,
  ) {
    final time = '${id}_time';
    final compact = MediaQuery.textScalerOf(context).scale(16) > 20;
    final value = draft[id] == true;
    final leading = compact ? null : AppMenuIcon(icon);
    final key = ValueKey('push-$id');
    void toggle(bool checked) => setState(() {
      draft[id] = checked;
      _dirty = true;
    });

    final clock = draft[time];
    // SwitchListTile merges its children's semantics. Keep the time picker
    // separate so a tap or a screen reader can operate either independently.
    return SettingsTarget(
      active: widget.target == id,
      child: clock is String
          ? ListTile(
              leading: leading,
              title: Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: AppSpacing.xs,
                children: [
                  Text(title),
                  TextButton(
                    key: ValueKey('push-$time'),
                    onPressed: editable ? () => _pickTime(time) : null,
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.xs,
                      ),
                      minimumSize: const Size(48, 48),
                    ),
                    child: Text(clock, semanticsLabel: '$title time $clock'),
                  ),
                ],
              ),
              onTap: editable ? () => toggle(!value) : null,
              trailing: Semantics(
                label: title,
                child: Switch.adaptive(
                  key: key,
                  value: value,
                  onChanged: editable ? toggle : null,
                ),
              ),
            )
          : SwitchListTile.adaptive(
              key: key,
              secondary: leading,
              title: Text(title),
              subtitle: id == 'streak'
                  ? const Text('10 h and 5 h before catch-up closes.')
                  : null,
              value: value,
              onChanged: editable ? toggle : null,
            ),
    );
  }

  Future<void> _pickTime(String key) async {
    final pieces = (_draft![key] as String).split(':');
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: int.parse(pieces[0]),
        minute: int.parse(pieces[1]),
      ),
    );
    if (picked != null && mounted) {
      setState(() {
        _draft![key] =
            '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
        _dirty = true;
      });
    }
  }

  Future<void> _save() async {
    if (_draft!['enabled'] == true &&
        ref.read(pushProvider).cloud?.enabled != true) {
      final yes = await showDialog<bool>(
        context: context,
        builder: (context) => AppConfirmationDialog(
          title: 'Allow push reminders?',
          icon: AppIcons.notificationsActiveOutlined,
          message:
              'Google Firebase delivers brief reminders to this Android phone. A device identifier is linked to your account. Private check-in details are not sent. Turn this off here any time.',
          cancelLabel: 'Not now',
          confirmLabel: 'Allow',
        ),
      );
      if (yes != true || !mounted) return;
    }
    await ref.read(pushProvider.notifier).save(Map.of(_draft!), _revision!);
    if (mounted && ref.read(pushProvider).error == null) {
      setState(() => _dirty = false);
    }
  }
}
