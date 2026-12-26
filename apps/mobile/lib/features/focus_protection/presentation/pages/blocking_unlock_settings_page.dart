import 'package:flutter/material.dart';

import '../../../../core/constants/app_spacing.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/widgets/app_page.dart';
import '../../../../core/widgets/app_menu_icon.dart';
import '../../../../core/widgets/app_settings_group.dart';
import '../../application/blocking_gateway.dart';

/// Device-local settings. Native authority rechecks disabled mode and revision.
class BlockingUnlockSettingsPage extends StatefulWidget {
  const BlockingUnlockSettingsPage({
    required this.snapshot,
    required this.gateway,
    required this.methodSummary,
    required this.editMethod,
    required this.focusLocked,
    super.key,
  });
  final BlockingSnapshot snapshot;
  final BlockingGateway gateway;
  final String Function(BlockingSnapshot) methodSummary;
  final Future<void> Function(BuildContext, BlockingSnapshot) editMethod;
  final bool focusLocked;

  @override
  State<BlockingUnlockSettingsPage> createState() => _UnlockSettingsState();
}

class _UnlockSettingsState extends State<BlockingUnlockSettingsPage> {
  late BlockingSnapshot _snapshot = widget.snapshot;
  bool _saving = false;
  String? _error;

  Future<void> _reload() async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      final next = await widget.gateway.command('status');
      if (mounted) {
        setState(() {
          _snapshot = next;
          _error = null;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _error = 'Could not reload. Try again.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _change(bool value) async {
    if (_saving) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final next = await widget.gateway.command('stayOnScreen', {
        'enabled': value,
        'revision': _snapshot.revision,
      });
      if (mounted) setState(() => _snapshot = next);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Could not save. Reload and try again.');
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _method() async {
    if (_saving) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.editMethod(context, _snapshot);
      final next = await widget.gateway.command('status');
      if (mounted) setState(() => _snapshot = next);
    } catch (_) {
      if (mounted) setState(() => _error = 'Could not reload. Try again.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final enabled = _snapshot.strict['enabled'] == true;
    final stay = _snapshot.strict['stayOnScreen'] == true;
    final largeText = MediaQuery.textScalerOf(context).scale(16) > 20;
    final canEditMethod = !_snapshot.locked && !widget.focusLocked && !_saving;
    return PopScope(
      canPop: !_saving,
      child: Scaffold(
        body: AppPage(
          title: 'Unlock settings',
          maxWidth: 620,
          onRefresh: _reload,
          children: [
            AppSettingsGroup(enabled ? 'Discipline on' : 'Discipline off', [
              SwitchListTile(
                secondary: largeText
                    ? null
                    : const AppMenuIcon(AppIcons.lockOutline),
                title: const Text('Stay on screen'),
                subtitle: Text(
                  stay
                      ? 'Leaving resets the timer.'
                      : 'Timer continues in background.',
                ),
                value: stay,
                onChanged: enabled || widget.focusLocked || _saving
                    ? null
                    : _change,
              ),
              ListTile(
                leading: largeText
                    ? null
                    : const AppMenuIcon(AppIcons.timerOutlined),
                title: const Text('Unlock method'),
                subtitle: Text(widget.methodSummary(_snapshot)),
                trailing: canEditMethod ? const AppMenuIcon.end() : null,
                enabled: canEditMethod,
                onTap: canEditMethod ? _method : null,
              ),
            ]),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
              child: Text(
                enabled
                    ? 'Turn off Discipline to change.'
                    : 'Changes apply next time.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
            if (_saving) const LinearProgressIndicator(),
            if (_error != null)
              Semantics(
                liveRegion: true,
                child: Text(
                  _error!,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.error,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
