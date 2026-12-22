import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../composition/push_providers.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/platform/push_platform.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/widgets/app_card.dart';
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
        const Text('Push is not activated on this server yet.'),
      if (!PushPlatform.supported)
        const Text(
          'Enable on your Android phone. You can turn reminders off here.',
        ),
      if (PushPlatform.supported && !state.configured && !state.busy)
        const Text('Install a push-enabled APK to connect this phone.'),
      if (draft != null) ...[
        if (widget.target != null &&
            widget.target != 'quiet' &&
            !draft.containsKey(widget.target))
          const Text('This reminder is unavailable on this server.'),
        _group([
          SwitchListTile.adaptive(
            secondary: MediaQuery.textScalerOf(context).scale(16) > 20
                ? null
                : const Icon(AppIcons.notificationsActiveOutlined, size: 20),
            contentPadding: EdgeInsets.zero,
            title: const Text('Important reminders'),
            subtitle: const Text(
              'Android notifications, even when the app is closed.',
            ),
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
          _heading('Check-ins & streak'),
          _group([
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
        _heading('Other reminders'),
        _group([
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
        _heading('Schedule'),
        _group([
          SettingsTarget(
            active: widget.target == 'quiet',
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
                  child: Text(draft[key] as String),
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
                    const Icon(AppIcons.darkModeOutlined, size: 20),
                    const SizedBox(width: 12),
                    const Expanded(child: Text('Quiet hours')),
                    ...clocks,
                  ],
                );
              },
            ),
          ),
        ]),
        const SizedBox(height: 12),
        Text(
          draft.containsKey('streak')
              ? 'Per 24 h: 2 streak, 2 check-in, 2 other reminders. Patterns: once per 30 days.'
              : draft.containsKey('morning')
              ? 'Up to 2 check-in reminders plus 2 other reminders per 24 hours. Patterns once per 30 days. Saved check-ins are skipped.'
              : 'Up to 2 reminders per 24 hours. Patterns once per 30 days.',
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          children: [
            FilledButton(
              onPressed: editable && _dirty ? _save : null,
              child: const Text('Save'),
            ),
            TextButton(
              onPressed: state.busy
                  ? null
                  : () {
                      setState(() => _dirty = false);
                      ref.read(pushProvider.notifier).refresh();
                    },
              child: const Text('Reload'),
            ),
            if (PushPlatform.supported)
              TextButton(
                onPressed: () =>
                    const PushPlatform().call<void>('openSettings'),
                child: const Text('Android permissions'),
              ),
          ],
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
        backFallback: '/settings',
        children: [body],
      ),
    );
  }

  Widget _group(List<Widget> rows) => AppCard(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
    child: Column(
      children: [
        for (final (index, row) in rows.indexed) ...[
          if (index > 0) const Divider(height: 1, indent: 36),
          row,
        ],
      ],
    ),
  );

  Widget _heading(String label) => Padding(
    padding: const EdgeInsets.only(top: 16, bottom: 4),
    child: Text(label, style: Theme.of(context).textTheme.labelLarge),
  );

  Widget _category(
    Map<String, dynamic> draft,
    String id,
    String title,
    IconData icon,
    bool editable,
  ) {
    final time = '${id}_time';
    final compact = MediaQuery.textScalerOf(context).scale(16) > 20;
    return SettingsTarget(
      active: widget.target == id,
      child: SwitchListTile.adaptive(
        dense: !compact,
        key: ValueKey('push-$id'),
        contentPadding: EdgeInsets.zero,
        secondary: compact ? null : Icon(icon, size: 20),
        title: Text(title),
        subtitle: id == 'streak'
            ? const Text('10 h and 5 h before catch-up closes.')
            : draft[time] is String
            ? Align(
                alignment: Alignment.centerLeft,
                child: TextButton(
                  onPressed: editable ? () => _pickTime(time) : null,
                  child: Text(draft[time] as String),
                ),
              )
            : null,
        value: draft[id] == true,
        onChanged: editable
            ? (value) => setState(() {
                draft[id] = value;
                _dirty = true;
              })
            : null,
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
        builder: (context) => AlertDialog(
          title: const Text('Allow push reminders?'),
          content: const Text(
            'Google Firebase delivers brief reminders to this Android phone. A device identifier is linked to your account. Private check-in details are not sent. Turn this off here any time.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Not now'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Allow'),
            ),
          ],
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
