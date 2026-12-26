import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/widgets/app_editor.dart';
import '../../../../core/widgets/app_menu_icon.dart';
import '../../../../core/widgets/app_page.dart';
import '../../../../core/widgets/app_settings_group.dart';
import '../../../../core/widgets/app_surface.dart';
import '../../application/phone_lock_gateway.dart';
import '../../application/blocking_gateway.dart';
import '../../application/focus_protection_gateway.dart';
import '../../domain/focus_protection.dart';
import '../../domain/phone_lock.dart';
import '../widgets/blocking_app_catalog.dart';
import '../widgets/blocking_target_list.dart';
import '../widgets/strict_status_ring.dart';
import 'focus_protection_settings_page.dart';

class PhoneLockRoutePage extends Page<Object?> {
  const PhoneLockRoutePage({super.key, this.launch});
  final PhoneLockLaunch? launch;
  @override
  Route<Object?> createRoute(BuildContext context) =>
      ModalBottomSheetRoute<Object?>(
        settings: this,
        isScrollControlled: true,
        isDismissible: false,
        enableDrag: false,
        useSafeArea: true,
        backgroundColor: Theme.of(context).colorScheme.surface,
        builder: (_) => FractionallySizedBox(
          heightFactor: .92,
          child: PhoneLockPage(launch: launch),
        ),
      );
}

class PhoneLockPage extends ConsumerStatefulWidget {
  const PhoneLockPage({super.key, this.launch});
  final PhoneLockLaunch? launch;
  @override
  ConsumerState<PhoneLockPage> createState() => _PhoneLockPageState();
}

class _PhoneLockPageState extends ConsumerState<PhoneLockPage>
    with WidgetsBindingObserver {
  late PhoneLockOptions _options;
  PhoneLockStatus? _status;
  bool _loadingApps = false;
  bool _busy = false, _reading = false, _foreground = true;
  String? _error;
  Timer? _timer;
  @override
  void initState() {
    super.initState();
    _options = widget.launch?.options ?? PhoneLockOptions();
    if (widget.launch?.focusMinutes case final int minutes) {
      _options = _options.copyWith(minutes: minutes);
    }
    WidgetsBinding.instance.addObserver(this);
    unawaited(_load());
  }

  @override
  void dispose() {
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    if (_foreground) {
      unawaited(_load());
    } else {
      _timer?.cancel();
    }
  }

  Future<void> _load({bool preserveError = false}) async {
    if (_reading || _busy || !_foreground) return;
    _reading = true;
    try {
      final status = await ref.read(phoneLockGatewayProvider).status();
      if (!mounted) return;
      setState(() {
        _status = status;
        if (!preserveError || status.active) _error = null;
      });
      _timer?.cancel();
      if (status.active && _foreground) {
        _timer = Timer(const Duration(seconds: 1), () => unawaited(_load()));
      }
    } catch (e) {
      if (mounted) setState(() => _error = phoneLockError(e));
    } finally {
      _reading = false;
    }
  }

  Future<void> _review() async {
    if (_busy ||
        _reading ||
        _status?.ready != true ||
        _status?.active == true) {
      return;
    }
    setState(() => _busy = true);
    final accepted = await showDialog<bool>(
      context: context,
      builder: (context) => AppEditorDialog(
        title: 'Ready to lock?',
        icon: AppIcons.lockOutline,
        secondary: TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Cancel'),
        ),
        primary: FilledButton(
          onPressed: () => Navigator.pop(context, true),
          child: Text(
            widget.launch == null ? 'Start phone lock' : 'Use with Focus',
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('All other apps and Home are blocked.'),
            const SizedBox(height: AppSpacing.sm),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Unlock with'),
              subtitle: Text(
                _options.mode == 'nfc'
                    ? 'Saved NFC chip'
                    : '${_options.minutes} min timer',
              ),
            ),
            if (_options.mode == 'nfc') ...[
              const Divider(height: 1),
              const ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text('Recovery'),
                subtitle: Text('Saved backup chip or 15-minute recovery wait'),
              ),
            ],
            const Divider(height: 1),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Allowed apps'),
              subtitle: Text(_allowedSummary),
            ),
            const Divider(height: 1),
            const SizedBox(height: AppSpacing.md),
            const Text(
              'Calls and essential Android functions remain available. Protection depends on Android permissions.',
            ),
            if (_options.mode == 'nfc') ...[
              const SizedBox(height: AppSpacing.sm),
              const Text(
                'Recovery continues in the background. New chips cannot replace this lock’s saved chips.',
              ),
            ],
          ],
        ),
      ),
    );
    if (!mounted) return;
    if (accepted != true) {
      setState(() => _busy = false);
      return;
    }
    if (widget.launch != null) {
      Navigator.pop(context, _options);
      return;
    }
    try {
      final result = await ref
          .read(phoneLockGatewayProvider)
          .start(_options, 'manual-${DateTime.now().microsecondsSinceEpoch}');
      if (mounted) {
        setState(() {
          _status = result;
          _error = null;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _error = phoneLockError(e));
    } finally {
      if (mounted) {
        setState(() => _busy = false);
        unawaited(_load(preserveError: true));
      }
    }
  }

  Future<void> _permissions() async {
    if (_busy || _reading) return;
    setState(() => _busy = true);
    try {
      await Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (_) =>
              const FocusProtectionSettingsPage(permissionsOnly: true),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _busy = false);
        await _load();
      }
    }
  }

  String _setupMessage(PhoneLockStatus status) {
    if (status.protectionEnabled == false) {
      return 'Turn on Enable protection and Block selected apps.';
    }
    if (status.accessibilityEnabled == false) {
      return 'Enable MyLifeGraph in Android Accessibility.';
    }
    if (status.phoneAvailable == false) {
      return 'Set up a Phone app in Android settings, then check again.';
    }
    return 'Enable app protection and Accessibility first.';
  }

  String get _allowedSummary => switch (_options.allowedApps.length) {
    0 => 'Phone and alarms',
    1 => 'Phone, alarms and 1 other app',
    final count => 'Phone, alarms and $count other apps',
  };

  Future<void> _apps() async {
    if (_busy || _reading || _status?.active != false) return;
    setState(() {
      _error = null;
      _busy = true;
    });
    try {
      final protection = ref.read(focusProtectionGatewayProvider);
      var device = await protection.readStatus();
      if (!mounted || !_foreground) return;
      if (!device.platformSupported || !device.configurationKnown) {
        throw const FormatException('Could not check installed-app access.');
      }
      if (!device.configuration.hasConsent(focusProtectionAppCatalogConsent)) {
        if (device.lease?.isActive == true) {
          throw const FormatException(
            'Finish Focus before allowing app lookup.',
          );
        }
        final agreed = await showDialog<bool>(
          context: context,
          builder: (_) => const AppConfirmationDialog(
            title: 'Allow installed-app lookup?',
            icon: AppIcons.squaresFour,
            message:
                'Read launchable app names and icons to choose allowed apps. '
                'The list and your selection stay on this device.',
            cancelLabel: 'Not now',
            confirmLabel: 'Agree and show apps',
          ),
        );
        if (agreed != true || !mounted || !_foreground) return;
        // A permission dialog can outlive a settings change or a new lease.
        // Merge only this disclosure into a freshly read configuration.
        device = await protection.readStatus();
        if (!mounted || !_foreground) return;
        if (!device.platformSupported ||
            !device.configurationKnown ||
            device.lease?.isActive == true) {
          throw const FormatException(
            'Protection changed. Check settings and try again.',
          );
        }
        final current = device.configuration;
        if (!current.hasConsent(focusProtectionAppCatalogConsent)) {
          device = await protection.saveConfiguration(
            current.copyWith(
              consentVersions: {
                ...current.consentVersions,
                focusProtectionAppCatalogConsent: focusProtectionConsentVersion,
              },
            ),
          );
          if (!mounted || !_foreground) return;
          if (!device.platformSupported ||
              !device.configurationKnown ||
              !device.configuration.hasConsent(
                focusProtectionAppCatalogConsent,
              )) {
            throw const FormatException(
              'Installed-app access was not confirmed.',
            );
          }
        }
      }
      setState(() => _loadingApps = true);
      final apps = await ref.read(blockingGatewayProvider).catalog();
      if (!mounted || !_foreground) return;
      setState(() => _loadingApps = false);
      final catalog = BlockingAppCatalog(apps);
      final result = await showDialog<Set<String>>(
        context: context,
        builder: (_) =>
            _AllowedAppsDialog(catalog: catalog, initial: _options.allowedApps),
      );
      if (mounted && result != null) {
        setState(() => _options = _options.copyWith(allowedApps: result));
      }
    } catch (e) {
      if (mounted) {
        setState(
          () => _error = e is FormatException ? e.message : phoneLockError(e),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _loadingApps = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final status = _status;
    final active = status?.active == true;
    final largeText = MediaQuery.textScalerOf(context).scale(16) > 20;
    final needsPhone =
        status?.phoneAvailable == false &&
        status?.protectionEnabled != false &&
        status?.accessibilityEnabled != false;
    return PopScope(
      canPop: !_busy,
      child: AppPage(
        key: ValueKey('phone-lock-$active'),
        title: 'Phone lock',
        maxWidth: 620,
        subtitle: active ? null : 'Choose how to unlock.',
        compactHeader: true,
        onRefresh: _load,
        children: [
          if (_error != null)
            AppSurface(
              child: Column(
                children: [
                  Text(_error!),
                  TextButton(
                    onPressed: _busy ? null : _load,
                    child: const Text('Retry'),
                  ),
                ],
              ),
            ),
          if (status == null && _error == null)
            const Center(child: CircularProgressIndicator()),
          if (active) ...[
            if (!status!.ready)
              const Text(
                'Protection interrupted. Re-enable app protection and Accessibility in Permissions & limits.',
              ),
            const Center(child: StrictStatusRing(locked: true)),
            if (status.mode == 'timer' || status.recoveryStarted)
              Center(
                child: Text(
                  phoneLockTime(
                    status.recoveryStarted
                        ? status.recoveryRemainingMs
                        : status.remainingMs,
                  ),
                  style: Theme.of(context).textTheme.displayLarge,
                ),
              ),
            Center(
              child: Text(
                status.mode == 'timer' ? 'Time to focus' : 'Phone lock is on',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
            ),
            Center(
              child: Text(
                status.recoveryStarted
                    ? 'Recovery continues in the background.'
                    : status.mode == 'timer'
                    ? 'Unlocks when your timer ends.'
                    : 'Scan a saved chip to unlock.',
              ),
            ),
            if (status.mode == 'nfc')
              FilledButton(
                onPressed: _busy ? null : () => _control(scan: true),
                child: const Text('Scan NFC chip'),
              ),
            OutlinedButton(
              onPressed: () => ref.read(phoneLockGatewayProvider).phone(),
              child: const Text('Phone / Emergency'),
            ),
            TextButton(
              onPressed: _busy ? null : _control,
              child: const Text('Allowed apps & recovery'),
            ),
          ] else if (status != null) ...[
            RadioGroup<String>(
              groupValue: _options.mode,
              onChanged: (value) {
                if (!_busy && value != null) {
                  setState(() => _options = _options.copyWith(mode: value));
                }
              },
              child: AppSettingsGroup('', [
                RadioListTile<String>(
                  controlAffinity: ListTileControlAffinity.trailing,
                  value: 'timer',
                  title: const Text('Timer'),
                  subtitle: Text(
                    widget.launch?.focusMinutes != null
                        ? '${widget.launch!.focusMinutes} min · Focus session timer'
                        : 'Until the timer ends',
                  ),
                  secondary: largeText
                      ? null
                      : const AppMenuIcon(AppIcons.timerOutlined),
                ),
                RadioListTile<String>(
                  controlAffinity: ListTileControlAffinity.trailing,
                  value: 'nfc',
                  title: const Text('NFC chip'),
                  subtitle: const Text('Until you scan a saved chip'),
                  secondary: largeText ? null : const AppMenuIcon(AppIcons.nfc),
                ),
              ]),
            ),
            if (_options.mode == 'timer' && widget.launch?.focusMinutes == null)
              _LockDurationChoices(
                minutes: _options.minutes,
                onSelected: _busy
                    ? null
                    : (minutes) => setState(() {
                        _options = _options.copyWith(minutes: minutes);
                      }),
              ),
            AppSettingsGroup('', [
              ListTile(
                leading: largeText
                    ? null
                    : const AppMenuIcon(AppIcons.squaresFour),
                title: const Text('Allowed apps'),
                subtitle: Text(_allowedSummary),
                trailing: _loadingApps
                    ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const AppMenuIcon.end(),
                onTap: _busy ? null : _apps,
              ),
            ]),
            if (!status.ready) Text(_setupMessage(status)),
            if (_options.mode == 'nfc' &&
                (!status.nfcAvailable || !status.nfcEnrolled))
              const Text(
                'Enable NFC and save a chip in Discipline → Unlock settings first.',
              ),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  minimumSize: const Size(0, 50),
                  shape: const StadiumBorder(),
                ),
                onPressed: _busy || _reading
                    ? null
                    : !status.ready
                    ? needsPhone
                          ? _load
                          : _permissions
                    : (_options.mode == 'nfc' &&
                          (!status.nfcAvailable || !status.nfcEnrolled))
                    ? null
                    : _review,
                child: Text(
                  !status.ready
                      ? needsPhone
                            ? 'Check again'
                            : 'Permissions & limits'
                      : widget.launch == null
                      ? 'Review lock'
                      : 'Use with Focus',
                ),
              ),
            ),
            if (widget.launch != null)
              TextButton(
                onPressed: _busy ? null : () => Navigator.pop(context, false),
                child: const Text('Leave Phone lock off'),
              ),
            const Text(
              'Calls, alarms and essential Android functions stay available.',
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _control({bool scan = false}) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await ref.read(phoneLockGatewayProvider).control(scan: scan);
    } catch (e) {
      if (mounted) setState(() => _error = phoneLockError(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }
}

class _LockDurationChoices extends StatelessWidget {
  const _LockDurationChoices({required this.minutes, required this.onSelected});

  final int minutes;
  final ValueChanged<int>? onSelected;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final options = (<int>{25, 45, 60, 90, 120, 240, minutes}.toList()
        ..sort());
      final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
      final columns = (constraints.maxWidth / (98 * scale)).floor().clamp(1, 3);
      final width =
          (constraints.maxWidth - (columns - 1) * AppSpacing.sm) / columns;
      return Wrap(
        spacing: AppSpacing.sm,
        runSpacing: AppSpacing.xs,
        children: [
          for (final option in options)
            SizedBox(
              width: width,
              child: ChoiceChip(
                showCheckmark: false,
                label: Center(
                  child: Text('$option min', textAlign: TextAlign.center),
                ),
                selected: option == minutes,
                onSelected: onSelected == null
                    ? null
                    : (_) => onSelected!(option),
              ),
            ),
        ],
      );
    },
  );
}

class _AllowedAppsDialog extends StatefulWidget {
  const _AllowedAppsDialog({required this.catalog, required this.initial});

  final BlockingAppCatalog catalog;
  final Set<String> initial;

  @override
  State<_AllowedAppsDialog> createState() => _AllowedAppsDialogState();
}

class _AllowedAppsDialogState extends State<_AllowedAppsDialog> {
  late final _selected = widget.initial.toSet();
  final _scroll = ScrollController();
  String _search = '';

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ids = widget.catalog.visibleIds(_search, _selected);
    return AppEditorDialog(
      title: 'Allowed apps',
      icon: AppIcons.squaresFour,
      secondary: TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      primary: FilledButton(
        onPressed: () => Navigator.pop(context, _selected),
        child: const Text('Save'),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              const AppMenuIcon(AppIcons.lockOutline),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  'Phone and emergency calls are always available.',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          TextField(
            decoration: const InputDecoration(
              prefixIcon: Icon(AppIcons.search),
              labelText: 'Search apps',
            ),
            onChanged: (value) {
              setState(() => _search = value.trim().toLowerCase());
              if (_scroll.hasClients) _scroll.jumpTo(0);
            },
          ),
          const SizedBox(height: AppSpacing.sm),
          if (ids.isEmpty)
            Text(_search.isEmpty ? 'No apps available.' : 'No matching apps.')
          else
            ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: (MediaQuery.sizeOf(context).height * .42).clamp(
                  180.0,
                  420.0,
                ),
              ),
              child: BlockingTargetList(
                ids: ids,
                selected: _selected,
                controller: _scroll,
                listKey: const ValueKey('phone-lock-app-list'),
                itemBuilder: (id, change) => widget.catalog.tile(
                  context,
                  id: id,
                  selected: _selected.contains(id),
                  onChanged: change,
                ),
                onChanged: (id, checked) => setState(() {
                  if (checked) {
                    _selected.add(id);
                  } else {
                    _selected.remove(id);
                  }
                }),
              ),
            ),
        ],
      ),
    );
  }
}
