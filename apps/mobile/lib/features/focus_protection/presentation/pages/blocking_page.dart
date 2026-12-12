import 'dart:async';
import 'dart:convert';
import 'package:go_router/go_router.dart';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../widgets/blocking_website_icon.dart';

import '../../../../core/constants/app_radii.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/navigation/app_routes.dart';
import '../../../../core/navigation/root_tab_pager.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/app_visual_tokens.dart';
import '../../../../core/widgets/app_page.dart';
import '../../../../core/widgets/app_surface.dart';
import '../../application/blocking_gateway.dart';
import '../../application/focus_protection_gateway.dart';
import '../../domain/blocking_plan.dart';
import '../../domain/blocking_usage_duration.dart';
import '../../domain/focus_protection.dart';
import 'focus_protection_settings_page.dart';
import 'blocking_unlock_settings_page.dart';
import '../widgets/strict_status_ring.dart';
import '../widgets/blocking_screen_preview.dart';
import '../widgets/blocking_custom_editor.dart';
import '../widgets/blocking_plan_summary.dart';
import '../widgets/blocking_reorder_handle.dart';
import '../widgets/blocking_editor_tabs.dart';
import '../widgets/blocking_editor_dismiss_guard.dart';
import '../widgets/blocking_target_list.dart';

IconData blockingIcon(String name) => switch (name) {
  'work' => AppIcons.briefcaseOutlined,
  'games' => AppIcons.gameController,
  'social' => AppIcons.forumOutlined,
  'sleep' => AppIcons.bedtimeOutlined,
  'study' => AppIcons.schoolOutlined,
  _ => AppIcons.shieldOutlined,
};

class BlockingPage extends ConsumerStatefulWidget {
  const BlockingPage({super.key});
  @override
  ConsumerState<BlockingPage> createState() => _BlockingPageState();
}

class _BlockingPageState extends ConsumerState<BlockingPage>
    with WidgetsBindingObserver {
  static const _strictControlGap = AppSpacing.sm + AppSpacing.xs;
  // These actions already sit on a card or navigation surface. Keep the
  // themed focus and press feedback, without painting another glass layer.
  static Widget _plainBackground(
    BuildContext context,
    Set<WidgetState> states,
    Widget? child,
  ) => child ?? const SizedBox.shrink();

  static const _inlineActionStyle = ButtonStyle(
    backgroundBuilder: _plainBackground,
  );
  static const _strictControlStyle = ButtonStyle(
    minimumSize: WidgetStatePropertyAll(Size(0, 48)),
    shape: WidgetStatePropertyAll(StadiumBorder()),
  );
  BlockingSnapshot? _snapshot;
  static const _disciplineButtonStyle = ButtonStyle(
    minimumSize: WidgetStatePropertyAll(Size(0, 48)),
    shape: WidgetStatePropertyAll(StadiumBorder()),
  );
  final _timingLabels = Expando<(int, bool, String)>();

  String _timingLabel(BlockingPlan plan, bool usageGranted) {
    final now = DateTime.now();
    final minute = now.millisecondsSinceEpoch ~/ 1000;
    final cached = _timingLabels[plan];
    if (cached != null && cached.$1 == minute && cached.$2 == usageGranted) {
      return cached.$3;
    }
    final label = blockingPlanTiming(
      plan,
      now: now,
      usageGranted: usageGranted,
    );
    _timingLabels[plan] = (minute, usageGranted, label);
    return label;
  }

  FocusProtectionStatus? _legacy;
  String? _error;
  String? _usageError;
  bool _busy = false, _editorOpen = false, _foreground = true;
  bool _reordering = false;
  Future<void>? _refreshFuture;
  int _tab = 0, _days = 7, _generation = 0, _usageGeneration = 0;
  Map? _insights;
  Timer? _timer;
  BlockingGateway? _sessionGateway;
  bool _routeVisible = true;
  bool _unlockDialog = false;
  bool _startingNfc = false;
  ModalRoute<dynamic>? _nfcAdmissionRoute;
  bool _strictPresent = true, _finishingUnlock = false;
  bool _requestingUnlock = false;
  int _strictExitGeneration = 0;
  BlockingGateway get _gateway => ref.read(blockingGatewayProvider);
  bool get _configurationLocked =>
      _snapshot?.locked == true || _legacy?.lease?.isActive == true;
  bool get _protectionReady =>
      _legacy?.configuration.enabled == true &&
      _legacy?.configuration.blockSelectedApps == true &&
      _legacy?.accessibilityEnabled == true;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _sessionGateway = _gateway;
    unawaited(_load());
  }

  @override
  void dispose() {
    _timer?.cancel();
    unawaited(_closeStrictSession());
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Future<void> _closeStrictSession() async {
    try {
      await _sessionGateway?.command('strictVisibility', {'visible': false});
    } catch (_) {
      /* No native session on unsupported hosts. */
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    // A notification shade loses focus without leaving the app. Suspend UI
    // polling/completion but retain the native request; hidden/paused cancels it.
    if (state == AppLifecycleState.inactive) {
      ++_generation;
      _timer?.cancel();
      return;
    }
    _strictPresent = _foreground;
    if (_foreground) {
      unawaited(_resumeStrict());
    } else {
      unawaited(_syncStrictVisibility());
      _timer?.cancel();
    }
  }

  Future<void> _resumeStrict() async {
    await _syncStrictVisibility();
    if (mounted && _foreground) await _load();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final visible = ModalRoute.of(context)?.isCurrent ?? true;
    if (visible != _routeVisible) {
      _routeVisible = visible;
      unawaited(_syncStrictVisibility());
    }
  }

  Future<void> _syncStrictVisibility() async {
    final generation = ++_generation;
    final inUnlockDialog =
        _unlockDialog &&
        (!_startingNfc || _nfcAdmissionRoute?.isCurrent != false);
    final visible =
        _strictPresent && (_routeVisible || inUnlockDialog) && _tab == 1;
    // A return to the same tab must not revive admission that began before
    // leaving. Ordinary status reads do not invalidate this visit identity.
    if (!visible) ++_strictExitGeneration;
    try {
      final value = await _gateway.command('strictVisibility', {
        'visible': visible,
      });
      if (!mounted || generation != _generation) return;
      setState(() => _snapshot = value);
      _pollUnlock(value);
    } catch (_) {
      // Unsupported/web hosts have no native Strict session. Explicit unlock
      // remains guarded by the native bridge and reports any real failure.
    }
  }

  Future<void> _refresh() {
    if (_busy || _editorOpen || _reordering || !_foreground || !_routeVisible) {
      return Future<void>.value();
    }
    return _refreshFuture ??= _refreshCurrentTab().whenComplete(
      () => _refreshFuture = null,
    );
  }

  Future<void> _refreshCurrentTab() async {
    final tab = _tab;
    await _load();
    if (mounted && _error == null && _tab == tab && tab == 2 && !_busy) {
      await _usage();
    }
  }

  Future<void> _load() async {
    if (_busy) return;
    final generation = ++_generation;
    try {
      final legacy = await ref
          .read(focusProtectionGatewayProvider)
          .readStatus();
      final value = await _gateway.command('status');
      if (!mounted || generation != _generation) return;
      setState(() {
        _legacy = legacy;
        _snapshot = value;
        _error = null;
        if (!value.usageGranted) {
          ++_usageGeneration;
          _insights = null;
          _usageError = null;
        }
      });
      _pollUnlock(value);
      unawaited(_completeUnlockIfReady());
    } catch (e) {
      if (mounted && generation == _generation) {
        setState(() => _error = _message(e));
        if (_snapshot case final current?) _pollUnlock(current);
      }
    }
  }

  String _message(Object e) {
    if (e is PlatformException) {
      return switch (e.message) {
        'Enable app blocking first.' || 'Enable Android protection first.' =>
          'Set up app blocking in Permissions & limits.',
        _ =>
          e.message?.trim().isNotEmpty == true
              ? e.message!.trim()
              : 'Could not complete. Try again.',
      };
    }
    return e.toString().replaceFirst('Exception: ', '');
  }

  void _pollUnlock(BlockingSnapshot value) {
    _timer?.cancel();
    if (!_foreground || (!_routeVisible && !_unlockDialog)) return;
    final delays = <int>[];
    if (_tab == 1 && value.locked && value.unlockStarted) {
      delays.add(1000);
    }
    if (value.releaseRemainingMs > 0) {
      delays.add(value.releaseRemainingMs + 50);
    }
    final now = DateTime.now().millisecondsSinceEpoch;
    for (final plan in value.plans.where((p) => p.enabled)) {
      for (final instant in [plan.until, plan.pausedUntil]) {
        if (instant > now) delays.add(instant - now + 50);
      }
      if (plan.windows.isNotEmpty || plan.focus) delays.add(60000);
      if (plan.budget > 0 && value.usageGranted) delays.add(1000);
    }
    if (delays.isNotEmpty) {
      delays.sort();
      _timer = Timer(
        Duration(milliseconds: delays.first),
        () => unawaited(_load()),
      );
    }
  }

  Future<void> _completeUnlockIfReady() async {
    final s = _snapshot;
    if (!mounted ||
        !_foreground ||
        !_routeVisible ||
        _unlockDialog ||
        _tab != 1 ||
        _busy ||
        _finishingUnlock ||
        s == null ||
        !s.locked ||
        !s.unlockStarted ||
        s.remainingMs > 0) {
      return;
    }
    _finishingUnlock = true;
    try {
      // Native authority rechecks visibility, charger/Wi-Fi/NFC and intent.
      // Unmet conditions return the unchanged snapshot, not a success/error loop.
      await _perform(() => _gateway.command('tryFinishUnlock'));
    } finally {
      _finishingUnlock = false;
    }
  }

  Future<void> _requestUnlock() async {
    if (_busy ||
        _editorOpen ||
        _requestingUnlock ||
        _snapshot?.locked != true) {
      return;
    }
    _requestingUnlock = true;
    try {
      _editorOpen = true;
      String? mode;
      try {
        mode = await showDialog<String>(
          context: context,
          builder: (ctx) => AlertDialog(
            scrollable: true,
            titlePadding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
            contentPadding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
            title: const Text('Unlock'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                FilledButton(
                  style: _strictControlStyle,
                  onPressed: () => Navigator.pop(ctx, 'temporary'),
                  child: const Text('15 minutes'),
                ),
                const SizedBox(height: _strictControlGap),
                OutlinedButton(
                  style: _strictControlStyle,
                  onPressed: () => Navigator.pop(ctx, 'off'),
                  child: const Text('Turn off Discipline'),
                ),
              ],
            ),
          ),
        );
      } finally {
        _editorOpen = false;
      }
      if (!mounted ||
          mode == null ||
          !_foreground ||
          _tab != 1 ||
          _snapshot?.locked != true) {
        return;
      }
      _routeVisible = ModalRoute.of(context)?.isCurrent ?? true;
      final exitGeneration = _strictExitGeneration;
      await _syncStrictVisibility();
      if (!mounted ||
          !_foreground ||
          _tab != 1 ||
          exitGeneration != _strictExitGeneration) {
        return;
      }
      final requested = await _perform(
        () => _gateway.command('requestUnlock', {'mode': mode!}),
      );
      if (requested &&
          mounted &&
          _foreground &&
          _tab == 1 &&
          _snapshot?.locked == true &&
          _snapshot?.unlockStarted == true &&
          _snapshot?.strict['nfc'] == true) {
        await _scan(false);
      }
      await _completeUnlockIfReady();
    } finally {
      if (mounted) {
        setState(() => _requestingUnlock = false);
      } else {
        _requestingUnlock = false;
      }
    }
  }

  Future<bool> _perform(
    Future<BlockingSnapshot> Function() action, {
    bool Function()? suppressError,
  }) async {
    if (_busy) return false;
    final generation = ++_generation;
    ++_usageGeneration;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final value = await action();
      if (mounted && generation == _generation) {
        setState(() => _snapshot = value);
        _pollUnlock(value);
      }
      return true;
    } catch (e) {
      if (mounted &&
          generation == _generation &&
          suppressError?.call() != true) {
        setState(() => _error = _message(e));
      }
      return false;
    } finally {
      if (mounted) {
        setState(() => _busy = false);
        // Leaving Strict can cancel a native request before its earlier reply
        // reaches Flutter. Re-read authority rather than restoring that reply.
        if (generation != _generation) {
          await _load();
        } else if (_snapshot case final value?) {
          _pollUnlock(value);
        }
      }
    }
  }

  Future<bool> _save(
    List<BlockingPlan> plans, {
    Map<String, Object>? custom,
    int? expectedRevision,
  }) async {
    final s = _snapshot!;
    return _perform(
      () => _gateway.command('save', {
        'revision': expectedRevision ?? s.revision,
        'plans': plans.map((p) => p.toMap()).toList(),
        'custom': custom ?? s.custom,
      }),
    );
  }

  Future<bool> _reorder(List<BlockingPlan> plans, int revision) => _perform(
    () => _gateway.command('reorder', {
      'revision': revision,
      'ids': plans.map((p) => p.id).toList(),
    }),
  );

  Future<bool> _disclose(String title, String message) async =>
      await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(title),
          content: Text(message),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Not now'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Agree'),
            ),
          ],
        ),
      ) ??
      false;
  Future<void> _consent(String kind) async {
    if (_busy || _configurationLocked) return;
    final accepted = await _disclose(
      kind == 'website' ? 'Website protection' : 'Usage access',
      kind == 'website'
          ? 'Use the address bar in supported browsers to block selected domains and move blocked tabs to a local blank page. No page content or browsing data is uploaded. Hidden bars or unsupported browser actions may prevent detection or redirection.'
          : 'Use Android app-usage history for daily budgets and charts. It stays on this device.',
    );
    if (!accepted || !mounted || _busy || _configurationLocked) return;
    final saved = await _perform(
      () => _gateway.command('consent', {'kind': kind}),
    );
    if (saved && kind == 'usage' && mounted) await _enableUsage();
  }

  Future<void> _revoke(String kind) async {
    if (!await _disclose(
          kind == 'website' ? 'Disable websites?' : 'Disable usage access?',
          kind == 'website'
              ? 'Website rules stop. App rules stay unchanged.'
              : 'Daily budgets and usage charts stop. Other rules stay unchanged.',
        ) ||
        !mounted) {
      return;
    }
    await _perform(
      () => _gateway.command('consent', {'kind': kind, 'allowed': false}),
    );
    if (mounted && kind == 'usage') setState(() => _insights = null);
  }

  Future<void> _enableUsage() async {
    if (_busy || _configurationLocked) return;
    if (_snapshot?.usageConsent != true) {
      await _consent('usage');
      return;
    }
    try {
      await _gateway.open('usageSettings');
    } catch (e) {
      if (mounted) setState(() => _error = _message(e));
    }
  }

  Future<bool> _ensureCatalogConsent() async {
    final configuration = _legacy!.configuration;
    if (!configuration.hasConsent(focusProtectionAppCatalogConsent)) {
      if (!await _disclose(
        'Choose apps',
        'Read installed launchable app names and icons. The list stays on this device.',
      )) {
        return false;
      }
      try {
        final value = await ref
            .read(focusProtectionGatewayProvider)
            .saveConfiguration(
              configuration.copyWith(
                consentVersions: {
                  ...configuration.consentVersions,
                  focusProtectionAppCatalogConsent:
                      focusProtectionConsentVersion,
                },
              ),
            );
        if (mounted) setState(() => _legacy = value);
      } catch (e) {
        if (mounted) setState(() => _error = _message(e));
        return false;
      }
    }
    return true;
  }

  void _tapPlan(BlockingPlan plan) {
    if (_busy || _editorOpen || _reordering) return;
    if (_configurationLocked) {
      final messenger = ScaffoldMessenger.of(context);
      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            _snapshot?.locked == true
                ? 'Unlock Discipline to edit.'
                : 'End Focus to edit.',
          ),
        ),
      );
      return;
    }
    unawaited(_edit(plan));
  }

  Future<void> _edit([BlockingPlan? plan, bool quick = false]) async {
    if (_snapshot == null || _configurationLocked || _busy || _editorOpen) {
      return;
    }
    setState(() => _editorOpen = true);
    try {
      final editorBase = _snapshot!;
      // A detail sheet may outlive a foreground refresh. Never pair its old
      // definition with the new revision, or resurrect a removed plan.
      if (plan != null) {
        final current = editorBase.plans.where((p) => p.id == plan!.id);
        if (current.isEmpty) {
          setState(() => _error = 'Plan changed. Reload and try again.');
          return;
        }
        plan = current.single;
      }
      if (!await _ensureCatalogConsent() || !mounted || _configurationLocked) return;
      await showModalBottomSheet<BlockingPlan>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        enableDrag: false,
        showDragHandle: false,
        builder: (ctx) => BlockingPlanEditor(
          plan: plan,
          catalog: const [],
          loadCatalog: _gateway.catalog,
          usageGranted: editorBase.usageGranted,
          websiteAllowed: editorBase.websiteConsent,
          quick: quick,
          onSave: (result) async {
            final saved = await _save([
              for (final p in editorBase.plans)
                if (p.id == result.id) result else p,
              if (!editorBase.plans.any((p) => p.id == result.id)) result,
            ], expectedRevision: editorBase.revision);
            if (!saved) {
              throw StateError(_error ?? 'Could not save. Try again.');
            }
          },
        ),
      );
    } finally {
      if (mounted) setState(() => _editorOpen = false);
    }
  }

  Future<void> _menu(BlockingPlan plan, String action) async {
    if (_busy ||
        _editorOpen ||
        (_configurationLocked &&
            action != 'up' &&
            action != 'down' &&
            action != 'details')) {
      return;
    }
    if (action == 'details') {
      await _detail(plan);
      return;
    }
    if (action == 'edit') {
      await _edit(plan);
      return;
    }
    if (action == 'delete' &&
        !await _disclose(
          'Delete plan?',
          'Other plans and Focus history stay unchanged.',
        )) {
      return;
    }
    if (!mounted) return;
    final others = _snapshot!.plans.where((p) => p.id != plan.id).toList();
    List<BlockingPlan> replace(BlockingPlan value) => _snapshot!.plans
        .map((item) => item.id == value.id ? value : item)
        .toList();
    switch (action) {
      case 'up':
      case 'down':
        final ordered = [..._snapshot!.plans];
        final from = ordered.indexWhere((item) => item.id == plan.id);
        final to = from + (action == 'up' ? -1 : 1);
        if (from >= 0 && to >= 0 && to < ordered.length) {
          ordered.insert(to, ordered.removeAt(from));
          await _reorder(ordered, _snapshot!.revision);
        }
      case 'delete':
        await _save(others);
      case 'duplicate':
        await _save([
          ..._snapshot!.plans,
          plan.copyWith(
            id: DateTime.now().microsecondsSinceEpoch.toString(),
            name:
                '${plan.name.substring(0, plan.name.length.clamp(0, 53))} copy',
          ),
        ]);
      case 'pause':
        await _save(replace(plan.copyWith(enabled: false)));
      case 'resume':
        await _save(replace(plan.copyWith(enabled: true, pausedUntil: 0)));
      case '10m':
        await _save(
          replace(
            plan.copyWith(
              pausedUntil: DateTime.now()
                  .add(const Duration(minutes: 10))
                  .millisecondsSinceEpoch,
            ),
          ),
        );
    }
  }

  Future<void> _permissions() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            const FocusProtectionSettingsPage(permissionsOnly: true),
      ),
    );
    if (mounted) await _load();
  }

  void _selectTab(int index) {
    if (_editorOpen || _reordering || index == _tab) return;
    if (_tab == 2) ++_usageGeneration;
    setState(() => _tab = index);
    unawaited(_syncStrictVisibility());
    if (_snapshot case final snapshot?) _pollUnlock(snapshot);
    if (index == 2) unawaited(_usage());
  }

  Future<void> _usage() async {
    if (_snapshot == null || _busy) return;
    if (!_snapshot!.usageGranted) {
      setState(() => _insights = null);
      return;
    }
    final generation = ++_usageGeneration;
    setState(() => _usageError = null);
    try {
      final value = await _gateway.insights(_days);
      if (mounted && generation == _usageGeneration) {
        setState(() => _insights = value);
      }
    } catch (e) {
      if (mounted && generation == _usageGeneration) {
        setState(() => _usageError = _message(e));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = _snapshot;
    final visibleError = _error ?? (_tab == 2 ? _usageError : null);
    return AppPage(
      title: 'App blocking',
      compactHeader: true,
      backFallback: AppRoutes.settings,
      maxWidth: 720,
      actions: [
        IconButton(
          tooltip: 'Permissions & limits',
          onPressed: _busy ? null : _permissions,
          icon: const Icon(AppIcons.settingsOutlined),
        ),
      ],
      viewportBody: Column(
        children: [
          if (visibleError != null)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: Text(
                visibleError,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.error,
                ),
              ),
            ),
          if (_busy) const LinearProgressIndicator(),
          Expanded(
            child: s == null
                ? Center(
                    child: _error == null
                        ? const CircularProgressIndicator()
                        : TextButton(
                            onPressed: _load,
                            child: const Text('Retry'),
                          ),
                  )
                : RootTabPager(
                    index: _tab,
                    count: 4,
                    enabled: !_busy && !_editorOpen && !_reordering,
                    onMovementChanged: (moving) {
                      _strictPresent = !moving && _foreground;
                      unawaited(_syncStrictVisibility());
                    },
                    onSettled: _selectTab,
                    pageBuilder: (context, index) => TickerMode(
                      enabled: index == _tab && RootTabVisibility.of(context),
                      child: Material(
                        type: MaterialType.transparency,
                        child: RefreshIndicator(
                          key: index == _tab
                              ? const ValueKey('blocking-pull-refresh')
                              : null,
                          onRefresh: _refresh,
                          notificationPredicate: (notification) =>
                              notification.depth == 0 &&
                              !_busy &&
                              !_editorOpen &&
                              !_reordering,
                          child: index == 0
                              ? CustomScrollView(
                                  physics:
                                      const AlwaysScrollableScrollPhysics(),
                                  slivers: [
                                    for (final section in _plans(s))
                                      if (section is SliverReorderableList)
                                        section
                                      else
                                        SliverToBoxAdapter(child: section),
                                    const SliverToBoxAdapter(
                                      child: SizedBox(height: AppSpacing.md),
                                    ),
                                  ],
                                )
                              : ListView(
                                  physics:
                                      const AlwaysScrollableScrollPhysics(),
                                  padding: const EdgeInsets.only(
                                    bottom: AppSpacing.md,
                                  ),
                                  children: switch (index) {
                                    0 => _plans(s),
                                    1 => _strict(s),
                                    2 => _charts(s),
                                    _ => _custom(s),
                                  },
                                ),
                        ),
                      ),
                    ),
                  ),
          ),
          AppSurface(
            variant: AppSurfaceVariant.raised,
            radius: AppRadii.pill,
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.xs,
              vertical: AppSpacing.xs,
            ),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final columns = MediaQuery.textScalerOf(context).scale(12) >= 18
                    ? 2
                    : 4;
                return Wrap(
                  children: [
                    for (final (index, label, icon) in [
                      (0, 'Plans', AppIcons.shieldOutlined),
                      (1, 'Discipline', AppIcons.lockOutline),
                      (2, 'Insights', AppIcons.autoGraph),
                      (3, 'Customize', AppIcons.tuneOutlined),
                    ])
                      SizedBox(
                        width: constraints.maxWidth / columns,
                        child: Semantics(
                          selected: _tab == index,
                          child: TextButton(
                            onPressed: s == null
                                ? null
                                : () => _selectTab(index),
                            style: TextButton.styleFrom(
                              backgroundBuilder: _plainBackground,
                              backgroundColor: _tab == index
                                  ? Theme.of(
                                      context,
                                    ).colorScheme.primaryContainer
                                  : null,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(
                                  AppRadii.pill,
                                ),
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 4,
                                vertical: 8,
                              ),
                              foregroundColor: _tab == index
                                  ? Theme.of(
                                      context,
                                    ).colorScheme.onPrimaryContainer
                                  : Theme.of(
                                      context,
                                    ).colorScheme.onSurfaceVariant,
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(icon),
                                Text(
                                  label,
                                  textAlign: TextAlign.center,
                                  style: Theme.of(context).textTheme.labelSmall
                                      ?.copyWith(
                                        color: _tab == index
                                            ? Theme.of(
                                                context,
                                              ).colorScheme.onPrimaryContainer
                                            : Theme.of(
                                                context,
                                              ).colorScheme.onSurfaceVariant,
                                      ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
      children: const [],
    );
  }

  List<Widget> _plans(BlockingSnapshot s) => [
    if (_legacy?.configuration.enabled != true ||
        _legacy?.accessibilityEnabled != true)
      AppSurface(
        variant: AppSurfaceVariant.warning,
        child: ListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Enable protection'),
          trailing: const Icon(AppIcons.arrowForward),
          onTap: _permissions,
        ),
      ),
    const SizedBox(height: AppSpacing.sm),
    AppSurface(
      variant: AppSurfaceVariant.subtle,
      radius: AppRadii.lg,
      child: Row(
        children: [
          const Icon(AppIcons.playArrow),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              'Block now',
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          FilledButton(
            onPressed: _configurationLocked || _busy || _editorOpen
                ? null
                : () => _edit(null, true),
            child: const Text('Start'),
          ),
        ],
      ),
    ),
    const SizedBox(height: AppSpacing.md),
    AppSurface(
      variant: AppSurfaceVariant.subtle,
      radius: AppRadii.lg,
      child: ListTile(
        contentPadding: EdgeInsets.zero,
        leading: const Icon(AppIcons.deviceMobile),
        title: const Text('Phone lock'),
        subtitle: const Text('Timer or NFC'),
        trailing: const Icon(AppIcons.chevronRight),
        onTap: _busy || _editorOpen ? null : () => context.push(AppRoutes.phoneLock),
      ),
    ),
    const SizedBox(height: AppSpacing.md),
    Row(
      children: [
        Expanded(
          child: Text('Plans', style: Theme.of(context).textTheme.titleLarge),
        ),
        TextButton.icon(
          style: _inlineActionStyle,
          onPressed: _configurationLocked || _busy || _editorOpen
              ? null
              : () => _edit(),
          icon: const Icon(AppIcons.add),
          label: const Text('Add'),
        ),
      ],
    ),
    if (s.plans.isEmpty)
      const Padding(
        padding: EdgeInsets.symmetric(vertical: AppSpacing.lg),
        child: Text('No plans yet.'),
      ),
    SliverReorderableList(
      itemCount: s.plans.length,
      onReorderStart: (_) => _reordering = true,
      onReorderEnd: (_) => _reordering = false,
      onReorderItem: (oldIndex, newIndex) {
        if (_busy || _editorOpen) return;
        final plans = [...s.plans];
        if (oldIndex == newIndex) return;
        plans.insert(newIndex, plans.removeAt(oldIndex));
        unawaited(_reorder(plans, s.revision));
      },
      itemBuilder: (context, index) {
        final plan = s.plans[index];
        final timing = _timingLabel(plan, s.usageGranted);
        final editable = !_configurationLocked && !_busy && !_editorOpen;
        final palette = Theme.of(context).colorScheme;
        final statusColor = plan.active
            ? context.visualTokens.danger
            : plan.tracking
            ? context.visualTokens.success
            : null;
        return Padding(
          key: ValueKey(plan.id),
          padding: const EdgeInsets.only(bottom: AppSpacing.sm),
          child: AppSurface(
            variant: AppSurfaceVariant.interactive,
            radius: AppRadii.lg,
            statusOutline: statusColor,
            onTap: () => _tapPlan(plan),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: (statusColor ?? palette.onSurfaceVariant)
                        .withValues(alpha: .12),
                    borderRadius: BorderRadius.circular(AppRadii.md),
                  ),
                  child: Icon(
                    blockingIcon(plan.icon),
                    size: 28,
                    color: statusColor ?? palette.onSurfaceVariant,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppStatusPill(
                        icon: plan.active
                            ? AppIcons.shieldOutlined
                            : AppIcons.schedule,
                        tone: plan.active
                            ? AppStatusTone.danger
                            : plan.tracking
                            ? AppStatusTone.success
                            : AppStatusTone.neutral,
                        label: plan.paused
                            ? 'Paused'
                            : plan.active
                            ? 'Active'
                            : plan.tracking
                            ? 'Tracking'
                            : plan.expired
                            ? 'Expired'
                            : 'Scheduled',
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        plan.name,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      Text(
                        blockingPlanKinds(plan, DateTime.now()),
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      if (!const [
                        'Active',
                        'Paused',
                        'Expired',
                        'Scheduled',
                      ].contains(timing))
                        Text(
                          timing,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      const SizedBox(height: AppSpacing.xs),
                      Wrap(
                        spacing: AppSpacing.sm,
                        children: [
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(AppIcons.squaresFour, size: 16),
                              const SizedBox(width: 4),
                              Flexible(child: Text('${plan.apps.length} apps')),
                            ],
                          ),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(AppIcons.publicOutlined, size: 16),
                              const SizedBox(width: 4),
                              Flexible(
                                child: Text('${plan.sites.length} sites'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                SizedBox(
                  width: 44,
                  child: Column(
                    children: [
                      PopupMenuButton<String>(
                        style: _inlineActionStyle,
                        tooltip: 'Plan options',
                        enabled: !_busy && !_editorOpen,
                        icon: const Icon(AppIcons.moreHoriz, size: 20),
                        onSelected: (value) => unawaited(_menu(plan, value)),
                        itemBuilder: (_) => [
                          const PopupMenuItem(
                            value: 'details',
                            child: Text('Details'),
                          ),
                          PopupMenuItem(
                            enabled: editable,
                            value: 'edit',
                            child: const Text('Edit'),
                          ),
                          PopupMenuItem(
                            enabled: editable,
                            value: 'duplicate',
                            child: const Text('Duplicate'),
                          ),
                          PopupMenuItem(
                            enabled: editable,
                            value: plan.paused ? 'resume' : 'pause',
                            child: Text(plan.paused ? 'Resume' : 'Pause'),
                          ),
                          PopupMenuItem(
                            enabled: editable,
                            value: '10m',
                            child: const Text('Pause 10m'),
                          ),
                          PopupMenuItem(
                            enabled: editable,
                            value: 'delete',
                            child: const Text('Delete'),
                          ),
                        ],
                      ),
                      BlockingReorderHandle(
                        index: index,
                        enabled: !_busy && !_editorOpen,
                        child: Semantics(
                          label: 'Reorder ${plan.name}',
                          customSemanticsActions: {
                            if (!_busy && !_editorOpen && index > 0)
                              CustomSemanticsAction(label: 'Move up'): () =>
                                  unawaited(_menu(plan, 'up')),
                            if (!_busy &&
                                !_editorOpen &&
                                index < s.plans.length - 1)
                              CustomSemanticsAction(label: 'Move down'): () =>
                                  unawaited(_menu(plan, 'down')),
                          },
                          child: SizedBox(
                            width: 44,
                            height: 44,
                            child: Center(
                              child: SizedBox(
                                width: 14,
                                child: Wrap(
                                  spacing: 4,
                                  runSpacing: 4,
                                  children: List.generate(
                                    6,
                                    (_) => Container(
                                      width: 4,
                                      height: 4,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: palette.onSurfaceVariant,
                                      ),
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
              ],
            ),
          ),
        );
      },
    ),
    Wrap(
      spacing: AppSpacing.xs,
      children: [
        ActionChip(
          avatar: const Icon(AppIcons.publicOutlined),
          label: Text(
            s.websiteConsent ? 'Websites allowed' : 'Enable websites',
          ),
          onPressed: _configurationLocked || _busy
              ? null
              : () =>
                    s.websiteConsent ? _revoke('website') : _consent('website'),
        ),
        ActionChip(
          avatar: const Icon(AppIcons.autoGraph),
          label: Text(s.usageGranted ? 'Usage allowed' : 'Enable budgets'),
          onPressed: _configurationLocked || _busy
              ? null
              : () => s.usageGranted ? _revoke('usage') : _enableUsage(),
        ),
        if (s.usageConsent && !s.usageGranted)
          IconButton(
            tooltip: 'Disable usage access',
            onPressed: _configurationLocked || _busy
                ? null
                : () => _revoke('usage'),
            icon: const Icon(AppIcons.close),
          ),
      ],
    ),
  ];
  Future<void> _detail(BlockingPlan plan) async {
    await showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Icon(blockingIcon(plan.icon), size: 56),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  plan.name,
                  textAlign: TextAlign.center,
                  style: Theme.of(ctx).textTheme.headlineSmall,
                ),
                const SizedBox(height: AppSpacing.md),
                AppSurface(
                  variant: AppSurfaceVariant.accent,
                  child: Column(
                    children: [
                      Text(plan.summary),
                      const SizedBox(height: AppSpacing.sm),
                      if (plan.budget > 0)
                        LinearProgressIndicator(
                          value: (plan.usedMs / (plan.budget * 60000)).clamp(
                            0,
                            1,
                          ),
                        ),
                      Text(
                        '${plan.apps.length} apps · ${plan.sites.length} sites',
                      ),
                    ],
                  ),
                ),
                for (final window in plan.windows)
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.sm),
                    child: Text(_windowSummary(window)),
                  ),
                if (plan.windows.isNotEmpty) const Text('Device time'),
                const SizedBox(height: AppSpacing.md),
                FilledButton(
                  onPressed: _configurationLocked
                      ? null
                      : () {
                          Navigator.pop(ctx);
                          unawaited(_edit(plan));
                        },
                  child: const Text('Edit'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _clock(int m) =>
      TimeOfDay(hour: m ~/ 60, minute: m % 60).format(context);
  String _windowSummary(BlockingWindow window) {
    final days = window.days.toList()..sort();
    return '${days.map((d) => _dayNames[d - 1]).join(' ')} · ${_clock(window.start)}–${_clock(window.end)}${window.end < window.start ? ' (+1 day)' : ''}';
  }

  static const _dayNames = ['Mo', 'Tu', 'We', 'Th', 'Fr', 'Sa', 'Su'];
  bool _showUnlockProgress(BlockingSnapshot s) =>
      s.unlockStarted && !_unlockDialog && !_requestingUnlock;

  List<Widget> _strict(BlockingSnapshot s) => [
    const SizedBox(height: AppSpacing.lg),
    Center(child: StrictStatusRing(locked: s.locked)),
    const SizedBox(height: AppSpacing.md),
    Text(
      s.locked
          ? 'Active'
          : s.strict['enabled'] == true
          ? 'Unlocked · 15m'
          : 'Off',
      textAlign: TextAlign.center,
      style: Theme.of(context).textTheme.headlineSmall,
    ),
    const SizedBox(height: AppSpacing.lg),
    AppSurface(
      variant: AppSurfaceVariant.subtle,
      radius: AppRadii.lg,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(AppIcons.timerOutlined),
            title: const Text('Unlock method'),
            subtitle: Text(_strictSummary(s)),
            trailing: const Icon(AppIcons.chevronRight),
            onTap: _busy ? null : () => _unlockSettings(s),
          ),
          const SizedBox(height: _strictControlGap),
          if (s.locked) ...[
            if (_showUnlockProgress(s) && s.remainingMs > 0)
              Text(
                '${((s.remainingMs + 999) ~/ 1000) ~/ 60}:${(((s.remainingMs + 999) ~/ 1000) % 60).toString().padLeft(2, '0')}',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.displaySmall,
              ),
            if (!s.unlockStarted)
              FilledButton(
                style: _strictControlStyle,
                onPressed: _busy ? null : _requestUnlock,
                child: const Text('Unblock'),
              ),
            if (_showUnlockProgress(s) && s.strict['nfc'] == true) ...[
              if (s.remainingMs > 0) const SizedBox(height: _strictControlGap),
              OutlinedButton.icon(
                style: _strictControlStyle,
                icon: const Icon(AppIcons.devicesOutlined),
                onPressed: _busy ? null : () => _scan(false),
                label: const Text('Scan tag'),
              ),
            ],
            if (_showUnlockProgress(s) &&
                (s.remainingMs > 0 || s.strict['nfc'] == true))
              const SizedBox(height: _strictControlGap),
            if (_showUnlockProgress(s))
              Text(
                s.remainingMs > 0
                    ? (s.unlockMode == 'off'
                          ? 'Turning off Discipline…'
                          : 'Unlocking for 15m…')
                    : 'Waiting for conditions',
                textAlign: TextAlign.center,
              ),
            if (_showUnlockProgress(s)) ...[
              const SizedBox(height: _strictControlGap),
              if (s.remainingMs > 0 && s.strict['stayOnScreen'] == true) ...[
                AppSurface(
                  variant: AppSurfaceVariant.warning,
                  radius: AppRadii.lg,
                  child: Row(
                    children: [
                      Icon(
                        AppIcons.warningAmberOutlined,
                        color: context.visualTokens.attention,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Stay on this screen',
                              style: Theme.of(context).textTheme.titleSmall
                                  ?.copyWith(
                                    color: context.visualTokens.attention,
                                  ),
                            ),
                            const Text('Leaving resets the timer.'),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: _strictControlGap),
              ],
              OutlinedButton.icon(
                style: _disciplineButtonStyle,
                onPressed: _busy
                    ? null
                    : () => _perform(() => _gateway.command('cancelUnlock')),
                icon: const Icon(AppIcons.shieldOutlined),
                label: const Text('Stay focused'),
              ),
            ],
            if (s.strict['nfc'] == true) ...[
              const SizedBox(height: AppSpacing.xs),
              TextButton.icon(
                onPressed: _busy || _editorOpen ? null : () => _recoverChip(s),
                icon: const Icon(AppIcons.devicesOutlined, size: 16),
                label: const Text('Lost NFC chip?'),
              ),
            ],
          ] else ...[
            if (s.strict['enabled'] == true) ...[
              FilledButton(
                style: _strictControlStyle,
                onPressed: _busy
                    ? null
                    : () => _perform(() => _gateway.command('relock')),
                child: const Text('Lock now'),
              ),
              const SizedBox(height: _strictControlGap),
              OutlinedButton(
                style: _strictControlStyle,
                onPressed: _busy || _configurationLocked
                    ? null
                    : () => _unlockSettings(s),
                child: const Text('Configure'),
              ),
            ] else
              FilledButton(
                style: _disciplineButtonStyle,
                onPressed: _busy || _configurationLocked
                    ? null
                    : () => _enableDiscipline(s),
                child: const Text('Enable Discipline'),
              ),
          ],
        ],
      ),
    ),
    const SizedBox(height: AppSpacing.sm),
    ExpansionTile(
      title: const Text('Limits'),
      children: const [
        Padding(
          padding: EdgeInsets.all(AppSpacing.md),
          child: Text(
            'Locks plan changes inside MyLifeGraph. Android Settings, emergency calls and uninstallation remain available. Wi-Fi names and NFC tags are self-control checks, not secure authentication.',
          ),
        ),
      ],
    ),
  ];

  String _strictSummary(BlockingSnapshot s) => [
    _waitLabel(s.strict['waitSeconds'] as int? ?? 180),
    if (s.strict['power'] == true) 'Charger',
    if (s.strict['wifi'] == true) 'Wi-Fi',
    if (s.strict['nfc'] == true) 'NFC',
  ].join(' + ');
  String _waitLabel(int seconds) => seconds == 0
      ? 'Immediate'
      : seconds < 60
      ? '${seconds}s'
      : seconds % 60 == 0
      ? '${seconds ~/ 60}m'
      : '${seconds ~/ 60}m ${seconds % 60}s';
  Future<BlockingSnapshot?> _scan(
    bool enroll, {
    BuildContext? host,
    String? name,
    int? revision,
    bool recovery = false,
    String? replaceId,
  }) async {
    if (_busy || _startingNfc) return null;
    _startingNfc = true;
    final admissionRoute = ModalRoute.of(host ?? context);
    _nfcAdmissionRoute = admissionRoute;
    var cancelling = false;
    var cancelled = false;
    final navigator = Navigator.of(context, rootNavigator: true);
    final route = DialogRoute<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => PopScope(
        canPop: false,
        child: AlertDialog(
          title: const Text('Hold your NFC tag nearby'),
          content: Text(
            enroll
                ? 'Scan twice. Remove the tag between scans.'
                : 'Use your saved tag.',
          ),
          actions: [
            TextButton(
              onPressed: () async {
                if (cancelling) return;
                cancelling = true;
                try {
                  // Stop the deliberate request before closing its reader, so
                  // Cancel cannot leave a background-enabled unlock pending.
                  if (!enroll) await _gateway.command('cancelUnlock');
                  cancelled = true;
                  await _gateway.open('cancelNfc');
                } catch (e) {
                  cancelled = false;
                  if (mounted) setState(() => _error = _message(e));
                } finally {
                  cancelling = false;
                }
              },
              child: const Text('Cancel'),
            ),
          ],
        ),
      ),
    );
    // Enrollment is also an in-app scan, not a Strict-screen exit. Keep native
    // visibility established before starting reader mode (including queued
    // route-visibility commands from the setup sheet).
    _unlockDialog = true;
    final exitGeneration = _strictExitGeneration;
    await _syncStrictVisibility();
    _startingNfc = false;
    _nfcAdmissionRoute = null;
    if (!mounted ||
        !_foreground ||
        _tab != 1 ||
        admissionRoute?.isCurrent == false ||
        exitGeneration != _strictExitGeneration) {
      _unlockDialog = false;
      if (mounted) unawaited(_syncStrictVisibility());
      return null;
    }
    unawaited(navigator.push(route));
    final saved = await _perform(
      () => _gateway.command('nfc', {
        'enroll': enroll,
        if (name != null) 'name': name,
        if (revision != null) 'revision': revision,
        if (recovery) 'recovery': true,
        if (replaceId != null) 'replaceId': replaceId,
      }),
      suppressError: () => cancelled,
    );
    if (cancelled && mounted) {
      await _perform(() => _gateway.command('status'));
    }
    if (route.isActive) navigator.removeRoute(route);
    _unlockDialog = false;
    if (mounted) _routeVisible = ModalRoute.of(context)?.isCurrent ?? true;
    unawaited(_syncStrictVisibility());
    return saved && !cancelled ? _snapshot : null;
  }

  Future<void> _recoverChip(BlockingSnapshot s) async {
    if (_busy || _editorOpen || !s.locked || s.strict['nfc'] != true) return;
    _editorOpen = true;
    _unlockDialog = true;
    try {
      await _syncStrictVisibility();
      if (!mounted) return;
      final draft = await showDialog<({String name, String? replaceId})>(
        context: context,
        builder: (_) => _NfcReplacementDialog(tags: s.nfcTags),
      );
      if (draft == null || !mounted || !_foreground || _tab != 1) return;
      await _scan(
        true,
        name: draft.name,
        revision: s.revision,
        recovery: true,
        replaceId: draft.replaceId,
      );
    } finally {
      _editorOpen = false;
      _unlockDialog = false;
      if (mounted) await _resumeStrict();
    }
  }

  Future<void> _unlockSettings(BlockingSnapshot s) async {
    if (_editorOpen || _busy) return;
    _editorOpen = true;
    try {
      await Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (_) => BlockingUnlockSettingsPage(
            snapshot: s,
            gateway: _gateway,
            methodSummary: _strictSummary,
            focusLocked: _legacy?.lease?.isActive == true,
            editMethod: (ctx, current) async {
              if (mounted) setState(() => _snapshot = current);
              await _strictOptions(current, host: ctx, saveOnly: true);
            },
          ),
        ),
      );
    } finally {
      _editorOpen = false;
      if (mounted) await _resumeStrict();
    }
  }

  Future<void> _enableDiscipline(BlockingSnapshot s) async {
    if (!_protectionReady) {
      await _permissions();
      return;
    }
    await _perform(
      () => _gateway.command('strict', {
        ...s.strict,
        'enabled': true,
        'waitSeconds': s.strict['waitSeconds'] as int? ?? 180,
        'revision': s.revision,
      }),
    );
  }

  Future<void> _strictOptions(
    BlockingSnapshot s, {
    BuildContext? host,
    bool saveOnly = false,
  }) async {
    if (_busy || _configurationLocked) return;
    var wait = (s.strict['waitSeconds'] as int?) ?? 180;
    var power = s.strict['power'] == true,
        wifi = s.strict['wifi'] == true,
        nfc = s.strict['nfc'] == true;
    var saving = false;
    var expectedRevision = s.revision;
    String? saveError;
    Future<void> save(
      bool enabled,
      BuildContext ctx,
      StateSetter update,
    ) async {
      if (saving || _busy) return;
      update(() {
        saving = true;
        saveError = null;
      });
      final saved = await _perform(
        () => _gateway.command('strict', {
          'enabled': enabled,
          'waitSeconds': wait,
          'power': power,
          'wifi': wifi,
          'nfc': nfc,
          'revision': expectedRevision,
        }),
      );
      if (!ctx.mounted) return;
      if (saved) {
        Navigator.pop(ctx);
      } else {
        update(() {
          saving = false;
          saveError = _error ?? 'Could not save. Try again.';
        });
      }
    }

    Widget content(BuildContext ctx) => StatefulBuilder(
      builder: (ctx, update) => PopScope(
        canPop: !saving,
        child: SafeArea(
          child: AbsorbPointer(
            absorbing: saving,
            child: SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (!saveOnly)
                      Text(
                        'Unlock method',
                        style: Theme.of(ctx).textTheme.titleLarge,
                      ),
                    const SizedBox(height: AppSpacing.md),
                    DropdownButtonFormField<int>(
                      isExpanded: true,
                      initialValue: wait,
                      decoration: const InputDecoration(labelText: 'Wait'),
                      items: [
                        for (final seconds in [
                          0,
                          10,
                          30,
                          60,
                          180,
                          300,
                          600,
                          900,
                        ])
                          DropdownMenuItem(
                            value: seconds,
                            child: Text(
                              seconds == 0
                                  ? 'Immediately'
                                  : seconds < 60
                                  ? '${seconds}s'
                                  : '${seconds ~/ 60}m',
                            ),
                          ),
                      ],
                      onChanged: (value) => update(() => wait = value!),
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Charger connected'),
                      value: power,
                      onChanged: (v) => update(() => power = v),
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Current Wi-Fi'),
                      value: wifi,
                      onChanged: wifi || _snapshot!.wifiReady
                          ? (v) => update(() => wifi = v)
                          : null,
                    ),
                    if (!_snapshot!.wifiReady)
                      TextButton(
                        onPressed: () async {
                          if (saving || _busy) return;
                          update(() => saving = true);
                          try {
                            final next = await _gateway.command(
                              'wifiPermission',
                            );
                            if (mounted) setState(() => _snapshot = next);
                            expectedRevision = next.revision;
                          } catch (e) {
                            if (ctx.mounted) {
                              update(() => saveError = _message(e));
                            }
                          } finally {
                            if (ctx.mounted) update(() => saving = false);
                          }
                        },
                        child: const Text('Set up Wi-Fi'),
                      ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('NFC tag'),
                      value: nfc,
                      onChanged: _snapshot!.nfcEnrolled
                          ? (v) => update(() => nfc = v)
                          : null,
                    ),
                    for (final tag in _snapshot!.nfcTags)
                      Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                        child: AppSurface(
                          variant: AppSurfaceVariant.subtle,
                          padding: EdgeInsets.zero,
                          child: ListTile(
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.sm,
                            ),
                            leading: const Icon(AppIcons.nfc),
                            title: Text(tag['name']!),
                            trailing: IconButton(
                              tooltip: 'Remove chip',
                              icon: const Icon(AppIcons.deleteOutline),
                              onPressed: () async {
                                final confirmed = await showDialog<bool>(
                                  context: ctx,
                                  builder: (dialog) => AlertDialog(
                                    title: const Text('Remove chip?'),
                                    content: Text(tag['name']!),
                                    actions: [
                                      TextButton(
                                        onPressed: () =>
                                            Navigator.pop(dialog, false),
                                        child: const Text('Cancel'),
                                      ),
                                      TextButton(
                                        onPressed: () =>
                                            Navigator.pop(dialog, true),
                                        child: const Text('Remove'),
                                      ),
                                    ],
                                  ),
                                );
                                if (confirmed != true || !ctx.mounted) return;
                                update(() => saving = true);
                                final saved = await _perform(
                                  () => _gateway.command('removeNfcTag', {
                                    'id': tag['id']!,
                                    'revision': expectedRevision,
                                  }),
                                );
                                if (saved) {
                                  expectedRevision = _snapshot!.revision;
                                  if (!_snapshot!.nfcEnrolled) nfc = false;
                                }
                                if (ctx.mounted) {
                                  update(() {
                                    saving = false;
                                    saveError = _error;
                                  });
                                }
                              },
                            ),
                          ),
                        ),
                      ),
                    if (_snapshot!.nfcAvailable)
                      TextButton(
                        onPressed: () async {
                          if (saving || _busy) return;
                          update(() => saving = true);
                          final chipName = await showDialog<String>(
                            context: ctx,
                            builder: (_) => _NfcChipNameDialog(
                              initialName: _snapshot!.nfcEnrolled
                                  ? 'Backup chip'
                                  : 'Main chip',
                            ),
                          );
                          if (!ctx.mounted) return;
                          if (chipName == null) {
                            update(() => saving = false);
                            return;
                          }
                          final next = await _scan(
                            true,
                            host: ctx,
                            name: chipName,
                            revision: expectedRevision,
                          );
                          if (next != null) expectedRevision = next.revision;
                          if (ctx.mounted) {
                            update(() {
                              saving = false;
                              saveError = _error;
                            });
                          }
                        },
                        child: Text(
                          _snapshot!.nfcEnrolled ? '+ Add chip' : 'Set up tag',
                        ),
                      ),
                    const Text('All selected conditions must be met.'),
                    const SizedBox(height: AppSpacing.md),
                    if (saveError != null)
                      Semantics(liveRegion: true, child: Text(saveError!)),
                    FilledButton(
                      style: _disciplineButtonStyle,
                      onPressed: saving
                          ? null
                          : () async {
                              if (!saveOnly && !_protectionReady) {
                                update(() => saving = true);
                                try {
                                  await _permissions();
                                } finally {
                                  if (ctx.mounted) {
                                    update(() => saving = false);
                                  }
                                }
                                return;
                              }
                              await save(
                                saveOnly ? s.strict['enabled'] == true : true,
                                ctx,
                                update,
                              );
                            },
                      child: saving
                          ? const SizedBox.square(
                              dimension: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(
                              saveOnly
                                  ? 'Save'
                                  : _protectionReady
                                  ? 'Enable'
                                  : 'Set up protection',
                            ),
                    ),
                    if (!saveOnly && s.strict['enabled'] == true)
                      TextButton(
                        onPressed: saving
                            ? null
                            : () => save(false, ctx, update),
                        child: const Text('Turn off'),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
    if (saveOnly) {
      await Navigator.of(host ?? context).push<void>(
        MaterialPageRoute(
          builder: (ctx) => Scaffold(
            key: const ValueKey('blocking-unlock-method-page'),
            body: AppPage(
              title: 'Unlock method',
              maxWidth: 640,
              children: [
                AppSurface(
                  radius: AppRadii.lg,
                  padding: EdgeInsets.zero,
                  child: content(ctx),
                ),
              ],
            ),
          ),
        ),
      );
    } else {
      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        enableDrag: false,
        builder: content,
      );
    }
  }

  List<Widget> _charts(BlockingSnapshot s) => [
    Wrap(
      spacing: AppSpacing.sm,
      children: [
        for (final (days, label) in [(1, 'Today'), (7, 'Week'), (30, 'Month')])
          ChoiceChip(
            label: Text(label),
            selected: _days == days,
            onSelected: _busy
                ? null
                : (_) {
                    if (_days != days) {
                      setState(() {
                        _days = days;
                        _insights = null;
                      });
                    }
                    unawaited(_usage());
                  },
          ),
      ],
    ),
    const SizedBox(height: AppSpacing.md),
    AppSurface(
      variant: AppSurfaceVariant.subtle,
      radius: AppRadii.lg,
      child: Row(
        children: [
          Expanded(child: _metric('${s.attemptsToday}', 'Attempts today')),
          Expanded(child: _metric('${s.attemptsTotal}', 'Total')),
        ],
      ),
    ),
    const SizedBox(height: AppSpacing.md),
    if (!s.usageGranted)
      OutlinedButton(
        onPressed: _busy || _configurationLocked ? null : _enableUsage,
        child: const Text('Allow usage access'),
      )
    else if (_insights?['available'] == false)
      OutlinedButton(
        onPressed: _busy || _configurationLocked ? null : _enableUsage,
        child: const Text('Usage unavailable'),
      )
    else if (_insights == null)
      TextButton(
        onPressed: _busy ? null : _usage,
        child: const Text('Load usage'),
      )
    else ...[
      AppSurface(
        variant: AppSurfaceVariant.subtle,
        child: _UsageBars(
          values: (_insights!['daily'] as List? ?? const []).cast<Map>(),
        ),
      ),
      const SizedBox(height: AppSpacing.md),
      Text('Time spent', style: Theme.of(context).textTheme.titleMedium),
      for (final app in (_insights!['apps'] as List? ?? const []))
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: _usageAppIcon(app as Map),
          title: Text(app['label'] as String),
          trailing: Text(
            formatBlockingUsageDuration(app['milliseconds'] as int),
          ),
        ),
      if ((_insights!['apps'] as List? ?? const []).isEmpty)
        const Text('No usage available.'),
    ],
  ];
  Widget _usageAppIcon(Map app) {
    const fallback = Icon(AppIcons.devicesOutlined);
    final encoded = app['icon'];
    if (encoded is! String || encoded.isEmpty) return fallback;
    try {
      final size = IconTheme.of(context).size ?? 24;
      return Image.memory(
        base64Decode(encoded),
        width: size,
        height: size,
        fit: BoxFit.contain,
        excludeFromSemantics: true,
        errorBuilder: (_, _, _) => fallback,
      );
    } on FormatException {
      return fallback;
    }
  }

  Widget _metric(String value, String label) => Column(
    children: [
      Text(value, style: Theme.of(context).textTheme.headlineSmall),
      Text(label, textAlign: TextAlign.center),
    ],
  );
  bool get _hasNativePreview =>
      !kIsWeb &&
      defaultTargetPlatform == TargetPlatform.android &&
      _legacy?.platformSupported == true;

  List<Widget> _custom(BlockingSnapshot s) => [
    if (_hasNativePreview) ...[
      _customizeAction(s),
      const SizedBox(height: AppSpacing.md),
      Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 340),
          child: AspectRatio(
            aspectRatio: 9 / 16,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(AppRadii.md),
              child: BlockingScreenPreview(
                custom: s.custom,
                counters: {'today': s.attemptsToday, 'total': s.attemptsTotal},
                strictLocked: s.strict['enabled'] == true,
              ),
            ),
          ),
        ),
      ),
    ] else ...[
      Text(
        'Approximate preview · native on Android',
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.labelSmall,
      ),
      const SizedBox(height: AppSpacing.sm),
      Theme(
        data: AppTheme.resolve(switch (s.custom['tone']) {
          'light' => AppThemeId.light,
          'dark' => AppThemeId.dark,
          'space' => AppThemeId.space,
          _ => AppThemeId.liquidGlass,
        }),
        child: Builder(
          builder: (context) => Container(
            decoration: BoxDecoration(
              color: Theme.of(context).scaffoldBackgroundColor,
              borderRadius: BorderRadius.circular(AppRadii.md),
            ),
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.md,
              AppSpacing.md,
              0,
            ),
            child: Column(
              children: [
                Icon(
                  blockingIcon(s.custom['icon'] as String? ?? 'shield'),
                  size: 64,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  s.custom['title'] as String? ?? 'Stay focused',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  s.custom['message'] as String? ??
                      'Take a breath. Choose your next step.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  '${s.attemptsToday} today · ${s.attemptsTotal} total',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpacing.md),
                ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: 286,
                    minHeight: 48,
                  ),
                  child: SizedBox(
                    width: double.infinity,
                    child: OutlinedButton(
                      onPressed: null,
                      child: Text(
                        (s.custom['waitSeconds'] as int? ?? 0) == 0
                            ? 'Return to MyLifeGraph'
                            : 'Return in ${s.custom['waitSeconds']}s',
                        textAlign: TextAlign.center,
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
      _customizeAction(s),
    ],
  ];

  Widget _customizeAction(BlockingSnapshot s) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
    child: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 286, minHeight: 48),
        child: SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: _configurationLocked || _busy
                ? null
                : () => _customize(s),
            icon: const Icon(AppIcons.tuneOutlined),
            label: const Text('Customize'),
          ),
        ),
      ),
    ),
  );
  Future<void> _customize(BlockingSnapshot s) async {
    if (_busy || _configurationLocked) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      enableDrag: false,
      showDragHandle: false,
      builder: (_) => BlockingCustomEditor(
        custom: s.custom,
        iconBuilder: blockingIcon,
        strictEnabled: s.strict['enabled'] == true,
        error: () => _error,
        onSave: (custom) =>
            _save(s.plans, custom: custom, expectedRevision: s.revision),
      ),
    );
  }
}

class _NfcReplacementDialog extends StatefulWidget {
  const _NfcReplacementDialog({required this.tags});
  final List<Map<String, String>> tags;
  @override
  State<_NfcReplacementDialog> createState() => _NfcReplacementDialogState();
}

class _NfcReplacementDialogState extends State<_NfcReplacementDialog> {
  final _name = TextEditingController(text: 'Backup chip');
  String? _replaceId;
  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final full = widget.tags.length >= 8;
    final valid =
        _name.text.trim().isNotEmpty &&
        _name.text.trim().length <= 40 &&
        (!full || _replaceId != null);
    return AlertDialog(
      scrollable: true,
      title: const Text('Add replacement chip'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _name,
            maxLength: 40,
            decoration: const InputDecoration(
              labelText: 'Name',
              counterText: '',
            ),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: AppSpacing.md),
          if (full) ...[
            DropdownButtonFormField<String>(
              decoration: const InputDecoration(labelText: 'Replace lost chip'),
              isExpanded: true,
              items: [
                for (final tag in widget.tags)
                  DropdownMenuItem(
                    value: tag['id'],
                    child: Text(tag['name']!, overflow: TextOverflow.ellipsis),
                  ),
              ],
              onChanged: (value) => setState(() => _replaceId = value),
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          Text(
            full ? 'Only this chip will be replaced.' : 'Old chips stay valid.',
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(shape: const StadiumBorder()),
          onPressed: !valid
              ? null
              : () => Navigator.pop(context, (
                  name: _name.text.trim(),
                  replaceId: _replaceId,
                )),
          child: const Text('Scan'),
        ),
      ],
    );
  }
}

class _NfcChipNameDialog extends StatefulWidget {
  const _NfcChipNameDialog({required this.initialName});
  final String initialName;
  @override
  State<_NfcChipNameDialog> createState() => _NfcChipNameDialogState();
}

class _NfcChipNameDialogState extends State<_NfcChipNameDialog> {
  late final _controller = TextEditingController(text: widget.initialName);
  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Add chip'),
    content: TextField(
      controller: _controller,
      maxLength: 40,
      autofocus: true,
      decoration: const InputDecoration(labelText: 'Name'),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      TextButton(
        onPressed: () {
          if (_controller.text.trim().isNotEmpty) {
            Navigator.pop(context, _controller.text.trim());
          }
        },
        child: const Text('Scan'),
      ),
    ],
  );
}

const _iconNames = ['shield', 'work', 'games', 'social', 'sleep', 'study'];

class BlockingPlanEditor extends StatefulWidget {
  const BlockingPlanEditor({
    required this.catalog,
    required this.usageGranted,
    required this.websiteAllowed,
    this.plan,
    this.quick = false,
    this.onSave,
    this.loadCatalog,
    super.key,
  });
  final List<Map> catalog;
  final Future<List<Map>> Function()? loadCatalog;
  final bool usageGranted, websiteAllowed, quick;
  final BlockingPlan? plan;
  final Future<void> Function(BlockingPlan)? onSave;
  @override
  State<BlockingPlanEditor> createState() => _BlockingPlanEditorState();
}

class _BlockingPlanEditorState extends State<BlockingPlanEditor> {
  late final TextEditingController _name;
  final _domain = TextEditingController();
  final _appScroll = ScrollController();
  final _siteScroll = ScrollController();
  final _sectionScrolls = List.generate(3, (_) => ScrollController());
  ScrollController get _sectionScroll => _sectionScrolls[_section];
  bool _sectionMoving = false;
  final _appListKey = GlobalKey<BlockingTargetListState>();
  final _siteListKey = GlobalKey<BlockingTargetListState>();
  String _icon = 'shield', _search = '';
  String? _error;
  bool _saving = false;
  bool _focus = true, _always = false;
  bool _windowsEnabled = false, _budgetEnabled = false;
  int _section = 0;
  late final List<String> _siteOrder;
  final Set<String> _siteChoices = {};
  String _siteCategory = 'Social media';
  int _budget = 0, _until = 0;
  Set<String> _apps = {}, _sites = {};
  List<BlockingWindow> _windows = [];
  final Map<String, Uint8List> _icons = {};
  late List<Map> _catalog;
  bool _catalogLoading = false;
  String? _catalogError;
  @override
  void initState() {
    super.initState();
    final p = widget.plan;
    _name = TextEditingController(
      text: p?.name ?? (widget.quick ? 'Block now' : ''),
    );
    if (p != null) {
      _icon = p.icon;
      _focus = p.focus;
      _always = p.always;
      _budget = p.budget;
      _until = p.until;
      _apps = {...p.apps};
      _sites = {...p.sites};
      _windows = [...p.windows];
    } else if (widget.quick) {
      _focus = false;
      _until = DateTime.now()
          .add(const Duration(hours: 1))
          .millisecondsSinceEpoch;
    }
    _windowsEnabled = _windows.isNotEmpty;
    _budgetEnabled = _budget > 0;
    _siteChoices.addAll(_sites);
    _siteOrder = {..._sites, ..._socialSites, ..._videoSites}.toList();
    _catalog = widget.catalog;
    _decodeCatalogIcons();
    if (widget.loadCatalog != null) {
      _catalogLoading = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(_loadCatalog());
      });
    }
  }

  void _decodeCatalogIcons() {
    _icons.clear();
    for (final app in _catalog) {
      final data = app['icon'] as String? ?? '';
      if (data.isNotEmpty) {
        try {
          _icons[app['packageName'] as String] = base64Decode(data);
        } catch (_) {}
      }
    }
  }

  Future<void> _loadCatalog() async {
    setState(() {
      _catalogLoading = true;
      _catalogError = null;
    });
    try {
      final catalog = await widget.loadCatalog!();
      if (!mounted) return;
      setState(() {
        _catalog = catalog;
        _decodeCatalogIcons();
        _catalogLoading = false;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _catalogLoading = false;
          _catalogError = 'Could not load apps. Try again.';
        });
      }
    }
  }

  bool _atTop(ScrollController controller) =>
      !controller.hasClients || controller.position.pixels <= controller.position.minScrollExtent + .5;

  @override
  void dispose() {
    _name.dispose();
    _domain.dispose();
    _appScroll.dispose();
    _siteScroll.dispose();
    for (final controller in _sectionScrolls) { controller.dispose(); }
    super.dispose();
  }

  void _selectSection(int index) {
    if (_saving) return;
    FocusScope.of(context).unfocus();
    setState(() => _section = index);
  }

  Future<void> _chooseIcon() async {
    final icon = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Plan icon'),
        content: Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final id in _iconNames)
              IconButton.filledTonal(
                tooltip: id,
                isSelected: _icon == id,
                icon: Icon(blockingIcon(id)),
                onPressed: () => Navigator.pop(ctx, id),
              ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
    if (mounted && !_saving && icon != null) setState(() => _icon = icon);
  }

  void _changeApps(VoidCallback change, {Set<String> moved = const {}}) {
    final list = _appListKey.currentState;
    if (list == null) {
      setState(change);
    } else {
      list.preserveViewport(() => setState(change), moved: moved);
    }
  }

  static const _socialSites = [
    'instagram.com',
    'reddit.com',
    'x.com',
    'facebook.com',
  ];
  static const _videoSites = ['youtube.com', 'twitch.tv'];

  Set<String> _presetApps(bool games) => _catalog
      .where(
        (app) => games
            ? app['category'] == 'Games'
            : _socialPackages.contains(app['packageName']),
      )
      .map((app) => app['packageName'] as String)
      .toSet();

  Widget _presetChip(String label, Set<String> packages) => FilterChip(
    label: Text(label),
    selected: packages.isNotEmpty && _apps.containsAll(packages),
    onSelected: _saving || packages.isEmpty
        ? null
        : (_) => _changeApps(() => _apps.addAll(packages), moved: packages),
  );

  Future<void> _finish() async {
    if (_saving) return;
    final p = BlockingPlan(
      id: widget.plan?.id ?? DateTime.now().microsecondsSinceEpoch.toString(),
      name: _name.text.trim(),
      icon: _icon,
      apps: _apps,
      sites: _sites,
      focus: _focus,
      always: _always,
      budget: _budgetEnabled ? _budget : 0,
      until: _until,
      windows: _windowsEnabled ? _windows : const [],
      enabled: widget.plan?.enabled ?? true,
      pausedUntil: widget.plan?.pausedUntil ?? 0,
    );
    if (p.name.isEmpty || p.apps.isEmpty && p.sites.isEmpty || !p.hasRule) {
      setState(() => _error = 'Add a name, a target and a rule.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    FocusScope.of(context).unfocus();
    try {
      await widget.onSave?.call(p);
      if (mounted) Navigator.pop(context, p);
    } catch (e) {
      if (mounted) {
        setState(() => _error = e.toString().replaceFirst('Bad state: ', ''));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _window([int? index]) async {
    final old = index == null ? const BlockingWindow() : _windows[index];
    var start = old.start, end = old.end;
    final days = {...old.days};
    final result = await showModalBottomSheet<BlockingWindow>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, update) => SafeArea(
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Active time',
                    style: Theme.of(ctx).textTheme.titleLarge,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Wrap(
                    spacing: AppSpacing.xs,
                    children: [
                      for (var day = 1; day <= 7; day++)
                        FilterChip(
                          label: Text(_BlockingPageState._dayNames[day - 1]),
                          selected: days.contains(day),
                          onSelected: (v) => update(
                            () => v ? days.add(day) : days.remove(day),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Wrap(
                    spacing: AppSpacing.sm,
                    children: [
                      for (final isStart in [true, false])
                        OutlinedButton(
                          onPressed: () async {
                            final current = isStart ? start : end;
                            final picked = await showTimePicker(
                              context: ctx,
                              initialTime: TimeOfDay(
                                hour: current ~/ 60,
                                minute: current % 60,
                              ),
                            );
                            if (picked != null && ctx.mounted) {
                              update(() {
                                if (isStart) {
                                  start = picked.hour * 60 + picked.minute;
                                } else {
                                  end = picked.hour * 60 + picked.minute;
                                }
                              });
                            }
                          },
                          child: Text(
                            '${isStart ? 'From' : 'Until'} ${TimeOfDay(hour: (isStart ? start : end) ~/ 60, minute: (isStart ? start : end) % 60).format(ctx)}',
                          ),
                        ),
                    ],
                  ),
                  Text(end < start ? 'Next day · Device time' : 'Device time'),
                  const SizedBox(height: AppSpacing.md),
                  FilledButton(
                    onPressed: days.isEmpty || start == end
                        ? null
                        : () => Navigator.pop(
                            ctx,
                            BlockingWindow(days: days, start: start, end: end),
                          ),
                    child: const Text('Save'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    if (result != null && mounted) {
      setState(() {
        if (index == null) {
          _windows.add(result);
        } else {
          _windows[index] = result;
        }
      });
    }
  }

  void _addDomain() {
    final raw = _domain.text.trim();
    final uri = Uri.tryParse(raw.contains('://') ? raw : 'https://$raw');
    final host = uri?.host.toLowerCase().replaceFirst(RegExp(r'\.$'), '') ?? '';
    if (uri == null ||
        !['http', 'https'].contains(uri.scheme) ||
        uri.userInfo.isNotEmpty ||
        !RegExp(
          r'^(?:[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?\.)+[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?$',
        ).hasMatch(host)) {
      setState(() => _error = 'Enter a domain, e.g. instagram.com');
      return;
    }
    void add() => setState(() {
      _sites.add(host);
      _siteChoices.add(host);
      if (!_siteOrder.contains(host)) _siteOrder.add(host);
      _domain.clear();
      _error = null;
    });
    final list = _siteListKey.currentState;
    if (list == null) {
      add();
    } else {
      list.preserveViewport(add, moved: {host});
    }
  }

  Widget _nameField() => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Padding(
        padding: const EdgeInsets.only(top: 4, right: 12),
        child: IconButton(
          tooltip: 'Plan icon',
          onPressed: _saving ? null : _chooseIcon,
          icon: Icon(blockingIcon(_icon), size: 36),
        ),
      ),
      Expanded(
        child: TextField(
          controller: _name,
          readOnly: _saving,
          maxLength: 60,
          decoration: const InputDecoration(labelText: 'Name'),
        ),
      ),
    ],
  );

  Widget _footerActions() => LayoutBuilder(
    builder: (context, bounds) {
      final toggle = IconButton(
        key: const ValueKey('blocking-footer-apps-toggle'),
        onPressed: () => _selectSection(_section == 1 ? 0 : 1),
        tooltip: _section == 1 ? 'Show rules' : 'Choose apps',
        icon: Icon(_section == 1 ? AppIcons.expandLess : AppIcons.expandMore),
      );
      final count = Text(
        '${_apps.length} apps · ${_sites.length} sites',
        style: Theme.of(context).textTheme.bodySmall,
      );
      final save = FilledButton(
        onPressed: _saving ? null : _finish,
        child: _saving
            ? const SizedBox.square(
                dimension: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Text('Save'),
      );
      if (bounds.maxWidth < 340 &&
          MediaQuery.textScalerOf(context).scale(14) > 20) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                toggle,
                Expanded(child: count),
              ],
            ),
            const SizedBox(height: 8),
            save,
          ],
        );
      }
      return Row(
        children: [
          toggle,
          Expanded(child: count),
          const SizedBox(width: 8),
          save,
        ],
      );
    },
  );

  Future<void> _customMinutes(bool budget) async {
    final value = await showDialog<int>(
      context: context,
      builder: (ctx) => _MinutesDialog(
        title: budget ? 'Daily budget' : 'Block now',
        maximum: budget && !widget.usageGranted ? widget.plan!.budget : 1440,
      ),
    );
    if (value != null && mounted) {
      if (budget &&
          !widget.usageGranted &&
          value > (widget.plan?.budget ?? 0)) {
        return;
      }
      setState(() {
        if (budget) {
          _budget = value;
        } else {
          _until = DateTime.now()
              .add(Duration(minutes: value))
              .millisecondsSinceEpoch;
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_saving,
    child: FractionallySizedBox(
      heightFactor: .92,
      child: Builder(builder: (ctx) {
        return BlockingEditorDismissGuard(
          enabled: !_saving && !_sectionMoving,
          atTop: () => _atTop(_sectionScroll) &&
              (_section != 1 || _atTop(_appScroll)) &&
              (_section != 2 || _atTop(_siteScroll)),
        child: SafeArea(
        child: LayoutBuilder(
          builder: (context, bounds) => SizedBox(
            height: bounds.maxHeight.clamp(
              0.0,
              MediaQuery.sizeOf(ctx).height -
                  MediaQuery.viewInsetsOf(ctx).bottom -
                  MediaQuery.paddingOf(ctx).bottom,
            ),
            child: ExcludeFocus(
              excluding: _saving,
              child: AbsorbPointer(
                absorbing: _saving,
                child: Column(
                  children: [
                    ConstrainedBox(
                      constraints: BoxConstraints(
                        maxHeight: bounds.maxHeight * .4,
                      ),
                      child: SingleChildScrollView(
                        primary: false,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.md,
                          ),
                          child: Column(
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      widget.plan == null
                                          ? 'New plan'
                                          : 'Edit plan',
                                      style: Theme.of(ctx).textTheme.titleLarge,
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: 'Close',
                                    onPressed: _saving
                                        ? null
                                        : () => Navigator.pop(ctx),
                                    icon: const Icon(AppIcons.close),
                                  ),
                                ],
                              ),
                              _nameField(),
                              BlockingEditorTabs(
                                icons: const [
                                  AppIcons.tuneOutlined,
                                  AppIcons.squaresFour,
                                  AppIcons.publicOutlined,
                                ],
                                labels: [
                                  'Rules',
                                  'Apps ${_apps.length}',
                                  'Websites ${_sites.length}',
                                ],
                                selected: _section,
                                onChanged: _saving
                                    ? null
                                    : (index) =>
                                          _selectSection(index),
                              ),
                              const SizedBox(height: AppSpacing.sm),
                            ],
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: RootTabPager(
                        index: _section,
                        count: 3,
                        enabled: !_saving,
                        onSettled: _selectSection,
                        onMovementChanged: (moving) => setState(() => _sectionMoving = moving),
                        pageBuilder: (context, index) => BlockingEditorSection(
                          visible: _sectionMoving || index == _section,
                          child: ListView(
                        key: const ValueKey('blocking-editor-scroll'),
                        controller: _sectionScrolls[index],
                        padding: EdgeInsets.fromLTRB(
                          AppSpacing.md,
                          AppSpacing.sm,
                          AppSpacing.md,
                          AppSpacing.lg,
                        ),
                        children: [
                          if (index == 0)
                            AppSurface(
                              key: const ValueKey('blocking-rules'),
                              variant: AppSurfaceVariant.subtle,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Text(
                                    'Rules',
                                    style: Theme.of(ctx).textTheme.titleMedium,
                                  ),
                                  SwitchListTile(
                                    contentPadding: EdgeInsets.zero,
                                    secondary: const Icon(
                                      AppIcons.timerOutlined,
                                    ),
                                    title: const Text('Focus session'),
                                    value: _focus,
                                    onChanged: (v) =>
                                        setState(() => _focus = v),
                                  ),
                                  SwitchListTile(
                                    contentPadding: EdgeInsets.zero,
                                    secondary: const Icon(
                                      AppIcons.shieldOutlined,
                                    ),
                                    title: const Text('Always'),
                                    value: _always,
                                    onChanged: (v) =>
                                        setState(() => _always = v),
                                  ),
                                  SwitchListTile(
                                    key: const ValueKey(
                                      'blocking-windows-toggle',
                                    ),
                                    contentPadding: EdgeInsets.zero,
                                    secondary: const Icon(AppIcons.schedule),
                                    title: const Text('Time windows'),
                                    value: _windowsEnabled,
                                    onChanged: (v) =>
                                        setState(() => _windowsEnabled = v),
                                  ),
                                  if (_windowsEnabled) ...[
                                    for (
                                      var index = 0;
                                      index < _windows.length;
                                      index++
                                    )
                                      ListTile(
                                        contentPadding: EdgeInsets.zero,
                                        title: Text(
                                          '${_clock(_windows[index].start)}–${_clock(_windows[index].end)}',
                                        ),
                                        subtitle: Text(
                                          _windows[index].days
                                              .map(
                                                (d) => _BlockingPageState
                                                    ._dayNames[d - 1],
                                              )
                                              .join(' '),
                                        ),
                                        onTap: () => _window(index),
                                        trailing: IconButton(
                                          tooltip: 'Remove time',
                                          icon: const Icon(AppIcons.close),
                                          onPressed: () => setState(
                                            () => _windows.removeAt(index),
                                          ),
                                        ),
                                      ),
                                    TextButton.icon(
                                      onPressed: _windows.length < 12
                                          ? _window
                                          : null,
                                      icon: const Icon(AppIcons.schedule),
                                      label: const Text('Add time'),
                                    ),
                                  ],
                                  SwitchListTile(
                                    key: const ValueKey(
                                      'blocking-budget-toggle',
                                    ),
                                    contentPadding: EdgeInsets.zero,
                                    secondary: const Icon(AppIcons.hourglass),
                                    title: const Text('Shared daily budget'),
                                    value: _budgetEnabled,
                                    onChanged:
                                        widget.usageGranted ||
                                            (widget.plan?.budget ?? 0) > 0
                                        ? (v) => setState(() {
                                            _budgetEnabled = v;
                                            if (v && _budget == 0) {
                                              _budget = widget.usageGranted
                                                  ? 45
                                                  : widget.plan!.budget;
                                            }
                                          })
                                        : null,
                                  ),
                                  if (_budgetEnabled) ...[
                                    DropdownButtonFormField<int>(
                                      key: ValueKey('budget-$_budget'),
                                      initialValue: _budget,
                                      decoration: const InputDecoration(
                                        labelText: 'Daily budget',
                                      ),
                                      items: [
                                        for (final minutes
                                            in ({
                                                  15,
                                                  30,
                                                  45,
                                                  60,
                                                  90,
                                                  120,
                                                  180,
                                                  240,
                                                  _budget,
                                                }
                                                .where(
                                                  (v) =>
                                                      widget.usageGranted ||
                                                      v <=
                                                          (widget
                                                                  .plan
                                                                  ?.budget ??
                                                              0),
                                                )
                                                .toList()
                                              ..sort()))
                                          DropdownMenuItem(
                                            value: minutes,
                                            child: Text(
                                              minutes == 0
                                                  ? 'Off'
                                                  : '${minutes}m',
                                            ),
                                          ),
                                      ],
                                      onChanged:
                                          widget.usageGranted ||
                                              (widget.plan?.budget ?? 0) > 0
                                          ? (v) => setState(() => _budget = v!)
                                          : null,
                                    ),
                                    if (widget.usageGranted ||
                                        (widget.plan?.budget ?? 0) > 0)
                                      TextButton(
                                        onPressed: () => _customMinutes(true),
                                        child: const Text('Custom budget'),
                                      ),
                                    if (!widget.usageGranted)
                                      const Text(
                                        'Enable budgets on Plans first.',
                                      ),
                                  ],
                                  const SizedBox(height: AppSpacing.sm),
                                  const Divider(),
                                  Text(
                                    'Block now',
                                    style: Theme.of(ctx).textTheme.titleSmall,
                                  ),
                                  Wrap(
                                    spacing: AppSpacing.xs,
                                    children: [
                                      for (final minutes in [15, 60, 120])
                                        ActionChip(
                                          label: Text(
                                            minutes == 15
                                                ? '15m'
                                                : '${minutes ~/ 60}h',
                                          ),
                                          onPressed: () => setState(
                                            () => _until = DateTime.now()
                                                .add(Duration(minutes: minutes))
                                                .millisecondsSinceEpoch,
                                          ),
                                        ),
                                      if (_until > 0)
                                        ActionChip(
                                          label: const Text('Clear timer'),
                                          onPressed: () =>
                                              setState(() => _until = 0),
                                        ),
                                      ActionChip(
                                        label: const Text('Custom'),
                                        onPressed: () => _customMinutes(false),
                                      ),
                                    ],
                                  ),
                                  if (_until >
                                      DateTime.now().millisecondsSinceEpoch)
                                    Text(
                                      'Until ${TimeOfDay.fromDateTime(DateTime.fromMillisecondsSinceEpoch(_until)).format(ctx)}',
                                    ),
                                ],
                              ),
                            ),
                          const SizedBox(height: AppSpacing.md),
                          if (index == 1)
                            AppSurface(
                              variant: AppSurfaceVariant.subtle,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Text(
                                    'Apps',
                                    style: Theme.of(ctx).textTheme.titleMedium,
                                  ),
                                  if (_catalogLoading)
                                    const LinearProgressIndicator(key: ValueKey('blocking-catalog-loading')),
                                  if (_catalogError != null)
                                    Row(children: [
                                      Expanded(child: Text(_catalogError!)),
                                      TextButton(onPressed: _saving ? null : _loadCatalog, child: const Text('Retry')),
                                    ]),
                                  const SizedBox(height: AppSpacing.sm),
                                  TextField(
                                    readOnly: _saving,
                                    decoration: const InputDecoration(
                                      labelText: 'Search apps',
                                    ),
                                    onChanged: (v) {
                                      setState(() => _search = v.toLowerCase());
                                      if (_appScroll.hasClients) {
                                        _appScroll.jumpTo(0);
                                      }
                                    },
                                  ),
                                  Wrap(
                                    spacing: AppSpacing.sm,
                                    children: [
                                      TextButton(
                                        onPressed: () =>
                                            _changeApps(() => _apps.clear()),
                                        child: const Text('Clear'),
                                      ),
                                      _presetChip(
                                        'Social media',
                                        _presetApps(false),
                                      ),
                                      _presetChip('Games', _presetApps(true)),
                                    ],
                                  ),
                                  ConstrainedBox(
                                    constraints: BoxConstraints(
                                      maxHeight:
                                          (MediaQuery.sizeOf(ctx).height * .35)
                                              .clamp(128.0, 300.0),
                                    ),
                                    child: BlockingTargetList(
                                      key: _appListKey,
                                      ids: _catalog
                                          .where(
                                            (a) =>
                                                _apps.contains(
                                                  a['packageName'],
                                                ) ||
                                                '${a['label']} ${a['packageName']}'
                                                    .toLowerCase()
                                                    .contains(_search),
                                          )
                                          .map(
                                            (a) => a['packageName'] as String,
                                          )
                                          .toSet()
                                          .toList(),
                                      selected: _apps,
                                      controller: _appScroll,
                                      listKey: const ValueKey(
                                        'blocking-app-list',
                                      ),
                                      onChanged: (id, value) => setState(
                                        () => value
                                            ? _apps.add(id)
                                            : _apps.remove(id),
                                      ),
                                      itemBuilder: (id, change) {
                                        final app = _catalog.firstWhere(
                                          (a) => a['packageName'] == id,
                                        );
                                        return CheckboxListTile(
                                          key: ValueKey('blocking-app-$id'),
                                          contentPadding: EdgeInsets.zero,
                                          title: Tooltip(
                                            message: id,
                                            child: Text(app['label'] as String),
                                          ),
                                          secondary: _icons[id] == null
                                              ? const Icon(
                                                  AppIcons.devicesOutlined,
                                                )
                                              : Image.memory(
                                                  _icons[id]!,
                                                  width: 32,
                                                  height: 32,
                                                  errorBuilder: (_, _, _) =>
                                                      const SizedBox.square(
                                                        dimension: 32,
                                                        child: Icon(
                                                          AppIcons
                                                              .devicesOutlined,
                                                        ),
                                                      ),
                                                ),
                                          value: _apps.contains(id),
                                          checkboxScaleFactor: 1.25,
                                          activeColor: Theme.of(
                                            ctx,
                                          ).colorScheme.primary,
                                          checkColor: Theme.of(
                                            ctx,
                                          ).colorScheme.onPrimary,
                                          side: BorderSide(
                                            color: Theme.of(
                                              ctx,
                                            ).colorScheme.outline,
                                            width: 2,
                                          ),
                                          onChanged: (value) => change(value!),
                                        );
                                      },
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          const SizedBox(height: AppSpacing.md),
                          if (index == 2)
                            AppSurface(
                              variant: AppSurfaceVariant.subtle,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Text(
                                    'Websites · ${_sites.length}',
                                    style: Theme.of(ctx).textTheme.titleMedium,
                                  ),
                                  if (!widget.websiteAllowed)
                                    const Text(
                                      'Enable websites on Plans first.',
                                    )
                                  else ...[
                                    TextField(
                                      controller: _domain,
                                      readOnly: _saving,
                                      decoration: InputDecoration(
                                        labelText: 'Search or add domain',
                                        suffixIcon: IconButton(
                                          tooltip: 'Add website',
                                          onPressed: _addDomain,
                                          icon: const Icon(AppIcons.add),
                                        ),
                                      ),
                                      onSubmitted: (_) => _addDomain(),
                                      onChanged: (_) => setState(() {}),
                                    ),
                                    Wrap(
                                      spacing: AppSpacing.sm,
                                      children: [
                                        for (final category in [
                                          'Social media',
                                          'Video',
                                        ])
                                          FilterChip(
                                            label: Text(category),
                                            selected: _siteCategory == category,
                                            onSelected: (_) => setState(
                                              () => _siteCategory = category,
                                            ),
                                          ),
                                      ],
                                    ),
                                  ],
                                  const Divider(),
                                  ConstrainedBox(
                                    constraints: BoxConstraints(
                                      maxHeight:
                                          (MediaQuery.sizeOf(ctx).height * .35)
                                              .clamp(128.0, 300.0),
                                    ),
                                    child: BlockingTargetList(
                                      key: _siteListKey,
                                      controller: _siteScroll,
                                      listKey: const ValueKey(
                                        'blocking-site-list',
                                      ),
                                      selected: _sites,
                                      ids: _siteOrder
                                          .where(
                                            (d) =>
                                                (_sites.contains(d) ||
                                                    _siteChoices.contains(d) ||
                                                    widget.websiteAllowed &&
                                                        (_siteCategory ==
                                                                    'Video'
                                                                ? _videoSites
                                                                : _socialSites)
                                                            .contains(d)) &&
                                                (_domain.text.isEmpty ||
                                                    d.contains(
                                                      _domain.text
                                                          .toLowerCase(),
                                                    ) ||
                                                    _sites.contains(d)),
                                          )
                                          .toList(),
                                      onChanged: (id, value) => setState(
                                        () => value
                                            ? _sites.add(id)
                                            : _sites.remove(id),
                                      ),
                                      itemBuilder: (domain, change) =>
                                          CheckboxListTile(
                                            key: ValueKey(
                                              'blocking-site-$domain',
                                            ),
                                            contentPadding: EdgeInsets.zero,
                                            title: Text(domain),
                                            secondary: blockingWebsiteIcon(
                                              domain,
                                            ),
                                            value: _sites.contains(domain),
                                            checkboxScaleFactor: 1.25,
                                            onChanged:
                                                widget.websiteAllowed ||
                                                    (widget.plan?.sites
                                                            .contains(domain) ??
                                                        false)
                                                ? (v) => change(v!)
                                                : null,
                                          ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          const SizedBox(height: AppSpacing.md),
                        ],
                      ),
                      ),
                      ),
                    ),
                    Padding(
                      key: const ValueKey('blocking-save-footer'),
                      padding: EdgeInsets.fromLTRB(
                        AppSpacing.md,
                        AppSpacing.sm,
                        AppSpacing.md,
                        AppSpacing.sm,
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (_error != null)
                            Semantics(
                              liveRegion: true,
                              child: Padding(
                                padding: const EdgeInsets.only(
                                  bottom: AppSpacing.sm,
                                ),
                                child: ConstrainedBox(
                                  constraints: const BoxConstraints(
                                    maxHeight: 80,
                                  ),
                                  child: SingleChildScrollView(
                                    child: Text(
                                      _error!,
                                      style: Theme.of(ctx).textTheme.bodySmall
                                          ?.copyWith(
                                            color: Theme.of(
                                              ctx,
                                            ).colorScheme.error,
                                          ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          _footerActions(),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
    }),
    ),
  );
  String _clock(int m) =>
      TimeOfDay(hour: m ~/ 60, minute: m % 60).format(context);
}

class _MinutesDialog extends StatefulWidget {
  const _MinutesDialog({required this.title, this.maximum = 1440});
  final String title;
  final int maximum;
  @override
  State<_MinutesDialog> createState() => _MinutesDialogState();
}

class _MinutesDialogState extends State<_MinutesDialog> {
  final controller = TextEditingController();
  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final minutes = int.tryParse(controller.text);
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        controller: controller,
        keyboardType: TextInputType.number,
        decoration: InputDecoration(
          labelText: 'Minutes',
          helperText: '1–${widget.maximum}',
        ),
        onChanged: (_) => setState(() {}),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed:
              minutes != null && minutes >= 1 && minutes <= widget.maximum
              ? () => Navigator.pop(context, minutes)
              : null,
          child: const Text('Save'),
        ),
      ],
    );
  }
}

const _socialPackages = {
  'com.instagram.android',
  'com.twitter.android',
  'com.facebook.katana',
  'com.zhiliaoapp.musically',
  'com.snapchat.android',
  'com.reddit.frontpage',
  'com.google.android.youtube',
  'com.instagram.barcelona',
  'com.linkedin.android',
  'com.pinterest',
};

class _UsageBars extends StatelessWidget {
  const _UsageBars({required this.values});
  final List<Map> values;
  @override
  Widget build(BuildContext context) {
    final maximum = values.fold<int>(
      0,
      (a, v) => (v['milliseconds'] as int) > a ? v['milliseconds'] as int : a,
    );
    final total = values.fold<int>(
      0,
      (sum, value) => sum + (value['milliseconds'] as int),
    );
    final labelsAbove =
        values.length <= 7 &&
        MediaQuery.textScalerOf(context).scale(12) < 18 &&
        values.every((v) => _usageLabel(v['milliseconds'] as int).length <= 4);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.xs,
          children: [
            Text('Daily usage', style: Theme.of(context).textTheme.titleMedium),
            Text('Total ${_usageLabel(total)}'),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        if (values.length > 7)
          Text(
            'Peak ${_usageLabel(maximum)}',
            textAlign: TextAlign.end,
            style: Theme.of(context).textTheme.labelSmall,
          ),
        SizedBox(
          height: 140,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (final value in values)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    child: Tooltip(
                      message:
                          '${_dateLabel(context, value)} · ${_usageLabel(value['milliseconds'] as int)}',
                      child: Semantics(
                        label:
                            '${_dateLabel(context, value)} · ${_usageLabel(value['milliseconds'] as int)}',
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (labelsAbove) ...[
                              Text(
                                _usageLabel(value['milliseconds'] as int),
                                textAlign: TextAlign.center,
                                style: Theme.of(context).textTheme.labelSmall,
                              ),
                              const SizedBox(height: AppSpacing.xs),
                            ],
                            SizedBox(
                              height:
                                  ((value['milliseconds'] as int) /
                                          (maximum == 0 ? 1 : maximum))
                                      .clamp(.015, 1) *
                                  (labelsAbove ? 116 : 140),
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  color: Theme.of(context).colorScheme.primary,
                                  borderRadius: BorderRadius.circular(
                                    AppRadii.sm,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        if (values.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.xs),
          if (values.length <= 7 && !labelsAbove)
            LayoutBuilder(
              builder: (context, constraints) {
                final largeText =
                    MediaQuery.textScalerOf(context).scale(12) >= 18;
                if (largeText) {
                  return Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.xs,
                    children: [
                      for (final value in values)
                        Text(
                          '${_dateLabel(context, value)}: ${_usageLabel(value['milliseconds'] as int)}',
                          style: Theme.of(context).textTheme.labelSmall,
                        ),
                    ],
                  );
                }
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final value in values)
                      Expanded(
                        child: Text(
                          _usageLabel(value['milliseconds'] as int),
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.labelSmall,
                        ),
                      ),
                  ],
                );
              },
            ),
          if (values.length <= 7 && !labelsAbove)
            const SizedBox(height: AppSpacing.xs),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (final value in [
                values.first,
                if (values.length > 2) values[values.length ~/ 2],
                if (values.length > 1) values.last,
              ])
                Flexible(
                  child: Text(
                    MaterialLocalizations.of(context).formatShortMonthDay(
                      DateTime.fromMillisecondsSinceEpoch(
                        value['dateEpochMs'] as int,
                      ),
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.labelSmall,
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }

  String _dateLabel(BuildContext context, Map value) =>
      MaterialLocalizations.of(context).formatShortMonthDay(
        DateTime.fromMillisecondsSinceEpoch(value['dateEpochMs'] as int),
      );

  String _usageLabel(int milliseconds) {
    return formatBlockingUsageDuration(milliseconds);
  }
}
