import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/navigation/app_routes.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/widgets/app_editor.dart';
import '../../../../core/widgets/app_page.dart';
import '../../../../core/widgets/app_surface.dart';
import '../../application/windows_blocking.dart';
import '../../domain/blocking_plan.dart';
import 'blocking_page.dart';

class WindowsBlockingPage extends StatefulWidget {
  const WindowsBlockingPage({
    super.key,
    this.command = windowsBlockingCommand,
    this.standalone = false,
  });
  final bool standalone;
  final Future<Map> Function(String, [Map?]) command;
  @override
  State<WindowsBlockingPage> createState() => _WindowsBlockingPageState();
}

class _WindowsBlockingPageState extends State<WindowsBlockingPage>
    with WidgetsBindingObserver {
  List<BlockingPlan>? _plans;
  int _revision = 0;
  bool _enabled = false, _busy = false;
  String? _error;
  Timer? _expiry;

  bool? _wasVisible;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final visible = TickerMode.valuesOf(context).enabled;
    if (_wasVisible == false &&
        visible &&
        ModalRoute.of(context)?.isCurrent == true) {
      // The settings route and the Windows tab share device rules. Refresh
      // when returning, without replacing an editor that still owns a draft.
      _update();
    }
    _wasVisible = visible;
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _update();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Both local views edit the same device rules. Never replace an open draft
    // or its revision if a plan changed while this view was in the background.
    if (state == AppLifecycleState.resumed &&
        ModalRoute.of(context)?.isCurrent == true) {
      _update();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _expiry?.cancel();
    super.dispose();
  }

  // Only the timer label changes here. Enforcement stays with Windows.
  void _scheduleExpiry() {
    _expiry?.cancel();
    final now = DateTime.now().millisecondsSinceEpoch;
    final ends = _plans!.map((p) => p.until).where((end) => end > now);
    if (ends.isEmpty) return;
    final next = ends.reduce((a, b) => a < b ? a : b);
    _expiry = Timer(Duration(milliseconds: next - now), () {
      if (mounted) setState(_scheduleExpiry);
    });
  }

  Future<void> _update({
    List<BlockingPlan>? plans,
    bool? enabled,
    bool editing = false,
  }) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final data = plans == null
          ? await widget.command('status')
          : await widget.command('save', {
              'revision': _revision,
              'enabled': plans.isNotEmpty && (enabled ?? _enabled),
              'plans': plans.map((p) => p.toMap()).toList(),
            });
      if (!mounted) return;
      if (data['cancelled'] == true) {
        if (editing) throw const _Cancelled();
        return;
      }
      final saved = (data['plans'] as List)
          .map((p) => BlockingPlan.fromMap(p as Map))
          .toList();
      final active = data['enabled'] as bool;
      final revision = data['revision'] as int;
      if (revision < 0 || (plans != null && revision != _revision + 1)) {
        throw const FormatException();
      }
      setState(() {
        _plans = saved;
        _enabled = active;
        _revision = revision;
      });
      _scheduleExpiry();
    } on _Cancelled {
      throw StateError('Blocking unchanged.');
    } catch (_) {
      final message = plans == null
          ? 'Could not load plans.'
          : 'Could not confirm your changes.';
      if (mounted) setState(() => _error = message);
      if (editing) {
        throw StateError('$message Try again or close and reload plans.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<List<Map>> _catalog(BlockingPlan? entry) async {
    final apps = (await widget.command('catalog'))['apps'] as List;
    // Windows matches process names case-insensitively. Keep the saved spelling
    // as the checkbox key, including for previously selected, now closed apps.
    final indexed = {
      for (final app in apps.cast<Map>())
        (app['packageName'] as String).toLowerCase(): app,
    };
    for (final id in _plans!.expand((p) => p.apps)) {
      indexed.putIfAbsent(
        id.toLowerCase(),
        () => {'packageName': id, 'label': id, 'category': 'Other'},
      );
    }
    for (final id in entry?.apps ?? const <String>{}) {
      indexed[id.toLowerCase()] = {
        ...indexed[id.toLowerCase()]!,
        'packageName': id,
      };
    }
    return indexed.values.toList()..sort(
      (a, b) => (a['label'] as String).toLowerCase().compareTo(
        (b['label'] as String).toLowerCase(),
      ),
    );
  }

  Future<void> _edit([BlockingPlan? entry]) async {
    await showModalBottomSheet<BlockingPlan>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      enableDrag: false,
      showDragHandle: false,
      builder: (_) => BlockingPlanEditor(
        desktopRules: true,
        plan: entry,
        catalog: const [],
        loadCatalog: () => _catalog(entry),
        usageGranted: false,
        websiteAllowed: true,
        onSave: (value) async {
          final next = [..._plans!];
          if (entry == null) {
            next.add(value);
          } else {
            next[next.indexOf(entry)] = value;
          }
          await _update(plans: next, editing: true);
        },
      ),
    );
  }

  Future<void> _remove(BlockingPlan p) async {
    final remove = await showDialog<bool>(
      context: context,
      builder: (_) => AppConfirmationDialog(
        title: 'Delete plan?',
        icon: AppIcons.deleteOutline,
        message: p.name,
        confirmLabel: 'Delete',
        destructive: true,
      ),
    );
    if (mounted && remove == true) {
      await _update(plans: [..._plans!]..remove(p));
    }
  }

  String _summary(BlockingPlan p) {
    final rule = !p.enabled
        ? 'Paused'
        : p.expired
        ? 'Expired'
        : p.summary;
    final apps = p.apps.length, sites = p.sites.length;
    return '$rule · $apps ${apps == 1 ? "app" : "apps"} · $sites ${sites == 1 ? "site" : "sites"}';
  }

  @override
  Widget build(BuildContext context) {
    final plans = _plans;
    final compact =
        MediaQuery.sizeOf(context).width < 420 ||
        MediaQuery.textScalerOf(context).scale(16) >= 24;
    return AppPage(
      title: 'App blocking',
      backFallback: widget.standalone ? null : AppRoutes.settings,
      maxWidth: 720,
      children: [
        if (_error != null)
          Column(
            children: [
              Text(_error!),
              TextButton(
                onPressed: _busy ? null : () => _update(),
                child: const Text('Reload plans'),
              ),
            ],
          ),
        if (plans == null && _busy) const LinearProgressIndicator(),
        if (plans != null) ...[
          AppSurface(
            padding: EdgeInsets.zero,
            child: SwitchListTile(
              secondary: compact ? null : const Icon(AppIcons.shieldOutlined),
              title: const Text('Block on this PC'),
              subtitle: const Text(
                'Minimize apps and cover sites while MyLifeGraph is open.',
              ),
              value: _enabled,
              onChanged: _busy || plans.isEmpty
                  ? null
                  : (v) => _update(plans: plans, enabled: v),
            ),
          ),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Plans',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              TextButton.icon(
                onPressed: _busy ? null : () => _edit(),
                icon: const Icon(AppIcons.add),
                label: const Text('Add'),
              ),
            ],
          ),
          if (plans.isEmpty)
            const Text('Add an app or a website, then turn on blocking.'),
          for (final p in plans)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: AppSurface(
                padding: EdgeInsets.zero,
                child: ListTile(
                  leading: compact ? null : Icon(blockingIcon(p.icon)),
                  title: Text(p.name),
                  subtitle: Text(_summary(p)),
                  onTap: _busy ? null : () => _edit(p),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Semantics(
                        label: 'Enable ${p.name}',
                        child: Switch(
                          value: p.enabled,
                          onChanged: _busy
                              ? null
                              : (v) => _update(
                                  plans: [
                                    for (final item in plans)
                                      item == p ? p.copyWith(enabled: v) : item,
                                  ],
                                ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Delete plan',
                        onPressed: _busy ? null : () => _remove(p),
                        icon: const Icon(AppIcons.deleteOutline),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          Text(
            'Chrome, Edge and Brave · Visible addresses only.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ],
    );
  }
}

class _Cancelled implements Exception {
  const _Cancelled();
}
