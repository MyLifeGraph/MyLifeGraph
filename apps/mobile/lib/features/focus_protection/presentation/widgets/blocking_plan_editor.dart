part of '../pages/blocking_page.dart';

const _iconNames = ['shield', 'work', 'games', 'social', 'sleep', 'study'];

enum BlockingPlanSetup { websites, budgets, protection }

class BlockingPlanEditor extends StatefulWidget {
  const BlockingPlanEditor({
    required this.catalog,
    required this.usageGranted,
    required this.websiteAllowed,
    this.plan,
    this.quick = false,
    this.desktopRules = false,
    this.onSave,
    this.onSetup,
    this.missingProtectionStep,
    this.loadCatalog,
    super.key,
  });
  final List<Map> catalog;
  final Future<List<Map>> Function()? loadCatalog;
  final bool usageGranted, websiteAllowed, quick;
  final bool desktopRules;
  final BlockingPlan? plan;
  final Future<void> Function(BlockingPlan)? onSave;
  final Future<String?> Function(BlockingPlanSetup)? onSetup;
  final String? missingProtectionStep;
  @override
  State<BlockingPlanEditor> createState() => _BlockingPlanEditorState();
}

class _BlockingPlanEditorState extends State<BlockingPlanEditor> {
  // Match Android BlockingPlans.save and BlockingDomains.host. Native
  // validation still owns the grant and revision at the time of writing.
  static const _targetLimit = 500;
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
  BlockingPlanSetup? _missingAccess;
  bool _openingSetup = false;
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
  late BlockingAppCatalog _catalog;
  bool _catalogLoading = false;
  bool _catalogLoaded = false;
  String? _catalogError;

  bool get _blocked => _saving || _openingSetup;
  int get _savedBudget => widget.plan?.budget ?? 0;
  bool get _canSetBudget => widget.usageGranted || _savedBudget > 0;

  Future<void> _setup(BlockingPlanSetup step) async {
    if (_blocked || widget.onSetup == null) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _openingSetup = true;
      _error = null;
      _missingAccess = null;
    });
    try {
      final error = await widget.onSetup!(step);
      if (mounted && error != null) setState(() => _error = error);
    } finally {
      if (mounted) setState(() => _openingSetup = false);
    }
  }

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
    } else if (widget.desktopRules) {
      _focus = false;
      _always = true;
    }
    _windowsEnabled = _windows.isNotEmpty;
    _budgetEnabled = _budget > 0;
    _siteChoices.addAll(_sites);
    _siteOrder = {..._sites, ..._socialSites, ..._videoSites}.toList();
    _catalog = BlockingAppCatalog(widget.catalog);
    if (widget.loadCatalog != null && !widget.desktopRules) {
      _catalogLoading = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(_loadCatalog());
      });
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
        _catalog = BlockingAppCatalog(catalog);
        _catalogLoaded = true;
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
      !controller.hasClients ||
      controller.position.pixels <= controller.position.minScrollExtent + .5;

  @override
  void dispose() {
    _name.dispose();
    _domain.dispose();
    _appScroll.dispose();
    _siteScroll.dispose();
    for (final controller in _sectionScrolls) {
      controller.dispose();
    }
    super.dispose();
  }

  void _selectSection(int index) {
    if (_blocked) return;
    FocusScope.of(context).unfocus();
    setState(() => _section = index);
    if (index == 1 &&
        widget.desktopRules &&
        !_catalogLoaded &&
        !_catalogLoading &&
        widget.loadCatalog != null) {
      unawaited(_loadCatalog());
    }
  }

  Future<void> _chooseIcon() async {
    final icon = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        scrollable: true,
        backgroundColor: Theme.of(ctx).colorScheme.surface.withAlpha(255),
        title: const Text('Plan icon'),
        content: Wrap(
          alignment: WrapAlignment.center,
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

  static const _socialSites = BlockingSite.social;
  static const _videoSites = BlockingSite.video;

  Widget _presetChip(String label, Set<String> packages) => FilterChip(
    label: Text(label),
    selected: packages.isNotEmpty && _apps.containsAll(packages),
    onSelected: _saving || packages.isEmpty
        ? null
        : (_) {
            // Presets are additive. Existing selections neither move nor
            // need to be measured again, even if they are far off screen.
            final added = packages.difference(_apps);
            if (added.isEmpty) return;
            _changeApps(() => _apps.addAll(added), moved: added);
          },
  );

  Future<void> _finish() async {
    if (_blocked) return;
    _missingAccess = null;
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
    if (p.apps.length > _targetLimit || p.sites.length > _targetLimit) {
      final type = p.apps.length > _targetLimit ? 'apps' : 'websites';
      setState(() => _error = 'Select up to $_targetLimit $type per plan.');
      return;
    }
    final previous = widget.plan;
    if (!widget.websiteAllowed &&
        !(previous?.sites ?? const <String>{}).containsAll(p.sites)) {
      setState(() {
        _error = 'Allow website blocking or remove the new sites.';
        _missingAccess = BlockingPlanSetup.websites;
      });
      return;
    }
    if (!widget.usageGranted &&
        p.budget > 0 &&
        (previous == null ||
            p.budget > previous.budget ||
            !previous.apps.containsAll(p.apps) ||
            !previous.sites.containsAll(p.sites))) {
      setState(() {
        _error =
            'Enable usage access or turn off the daily budget for new targets.';
        _missingAccess = BlockingPlanSetup.budgets;
      });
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
                          label: Text(_blockingWeekdays[day - 1]),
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

  Future<void> _addDomain() async {
    if (!widget.websiteAllowed || _blocked) return;
    _missingAccess = null;
    final raw = _domain.text.trim();
    final site = BlockingSite.parse(raw);
    if (site == null) {
      setState(() => _error = 'Enter a domain, e.g. instagram.com');
      return;
    }
    String? target = site.host;
    if (site.path.isNotEmpty || raw.contains(RegExp(r'://|[?#]'))) {
      if (_error != null) setState(() => _error = null);
      FocusScope.of(context).unfocus();
      target = await showDialog<String>(
        context: context,
        builder: (_) => _WebsiteScopeDialog(site: site, selected: _sites),
      );
      if (!mounted || target == null || !widget.websiteAllowed || _blocked) {
        return;
      }
    }
    final rule = target;
    final replaced = _sites.where((s) => BlockingSite.covers(s, rule)).toSet();
    void add() => setState(() {
      _sites
        ..removeAll(replaced)
        ..add(rule);
      _siteChoices.add(rule);
      if (!_siteOrder.contains(rule)) _siteOrder.add(rule);
      _domain.clear();
      _error = null;
    });
    final list = _siteListKey.currentState;
    if (list == null) {
      add();
    } else {
      list.preserveViewport(add, moved: {rule, ...replaced});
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
        '${_apps.length} ${_apps.length == 1 ? 'app' : 'apps'} · '
        '${_sites.length} ${_sites.length == 1 ? 'site' : 'sites'}',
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
        maximum: budget && !widget.usageGranted ? _savedBudget : 1440,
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
          if (widget.desktopRules) _always = false;
          _until = DateTime.now()
              .add(Duration(minutes: value))
              .millisecondsSinceEpoch;
        }
      });
    }
  }

  List<String> _visibleSites() {
    final search = widget.websiteAllowed
        ? _domain.text.toLowerCase().trim()
        : '';
    final suggestions = _siteCategory == 'Video' ? _videoSites : _socialSites;
    return _siteOrder.where((domain) {
      if (_sites.contains(domain)) return true;
      final suggested =
          widget.websiteAllowed &&
          (suggestions.contains(domain) ||
              search.isNotEmpty &&
                  (_videoSites.contains(domain) ||
                      _socialSites.contains(domain)));
      return (_siteChoices.contains(domain) || suggested) &&
          (search.isEmpty || domain.toLowerCase().contains(search));
    }).toList();
  }

  List<int> _budgetOptions() {
    final options = {15, 30, 45, 60, 90, 120, 180, 240, _budget};
    return options
        .where(
          (minutes) =>
              widget.usageGranted ||
              minutes <= _savedBudget ||
              minutes == _budget,
        )
        .toList()
      ..sort();
  }

  double _targetListHeight(BuildContext ctx) =>
      (MediaQuery.sizeOf(ctx).height * .35).clamp(128.0, 300.0);

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_blocked,
    child: FractionallySizedBox(
      heightFactor: .92,
      child: Builder(
        builder: (ctx) {
          return BlockingEditorDismissGuard(
            enabled: !_blocked && !_sectionMoving,
            atTop: () =>
                _atTop(_sectionScroll) &&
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
                    excluding: _blocked,
                    child: AbsorbPointer(
                      absorbing: _blocked,
                      child: Column(
                        children: [
                          _buildHeader(ctx, bounds),
                          Expanded(
                            child: RootTabPager(
                              index: _section,
                              count: 3,
                              enabled: !_blocked,
                              onSettled: _selectSection,
                              onMovementChanged: (moving) =>
                                  setState(() => _sectionMoving = moving),
                              pageBuilder: (_, index) =>
                                  _buildSection(ctx, index),
                            ),
                          ),
                          _buildFooter(ctx),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    ),
  );

  Widget _buildHeader(BuildContext ctx, BoxConstraints bounds) =>
      ConstrainedBox(
        constraints: BoxConstraints(maxHeight: bounds.maxHeight * .4),
        child: SingleChildScrollView(
          primary: false,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        widget.plan == null ? 'New plan' : 'Edit plan',
                        style: Theme.of(ctx).textTheme.titleLarge,
                      ),
                    ),
                    IconButton(
                      tooltip: 'Close',
                      onPressed: _saving ? null : () => Navigator.pop(ctx),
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
                  onChanged: _saving ? null : _selectSection,
                ),
                const SizedBox(height: AppSpacing.sm),
              ],
            ),
          ),
        ),
      );

  Widget _buildSection(BuildContext ctx, int index) => BlockingEditorSection(
    visible: _sectionMoving || index == _section,
    child: ListView(
      key: const ValueKey('blocking-editor-scroll'),
      controller: _sectionScrolls[index],
      // Short sections must still emit overscroll for the top-only dismiss guard.
      physics: const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.md,
        AppSpacing.lg,
      ),
      children: [
        if (widget.missingProtectionStep != null &&
            (index != 2 || widget.websiteAllowed)) ...[
          _setupRow(BlockingPlanSetup.protection),
          const SizedBox(height: AppSpacing.sm),
        ],
        if (index == 0) _buildRules(ctx),
        if (index == 1) _buildApps(ctx),
        if (index == 2) _buildWebsites(ctx),
        const SizedBox(height: AppSpacing.md),
      ],
    ),
  );

  Widget _setupRow(BlockingPlanSetup step, {bool standalone = false}) {
    final (icon, label, hint) = switch (step) {
      BlockingPlanSetup.websites => (
        AppIcons.publicOutlined,
        'Enable websites',
        'Choose sites to block in supported browsers.',
      ),
      BlockingPlanSetup.budgets => (
        AppIcons.hourglass,
        'Allow usage access',
        'Needed for a shared daily budget.',
      ),
      BlockingPlanSetup.protection => (
        AppIcons.shieldOutlined,
        'Set up protection',
        'Turn on “${widget.missingProtectionStep}” in Permissions & limits.',
      ),
    };
    final theme = Theme.of(context);
    return ListTile(
      key: ValueKey('blocking-setup-${step.name}'),
      contentPadding: standalone
          ? const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.sm,
            )
          : EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.lg),
      ),
      iconColor: theme.colorScheme.primary,
      leading: Icon(icon),
      title: Text(
        label,
        style: theme.textTheme.titleSmall?.copyWith(
          color: theme.colorScheme.primary,
        ),
      ),
      subtitle: Text(hint, style: theme.textTheme.bodySmall),
      trailing: widget.onSetup == null
          ? null
          : const Icon(AppIcons.chevronRight),
      onTap: widget.onSetup == null || _blocked ? null : () => _setup(step),
    );
  }

  Widget _buildRules(BuildContext ctx) => AppSurface(
    key: const ValueKey('blocking-rules'),
    variant: AppSurfaceVariant.subtle,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Rules', style: Theme.of(ctx).textTheme.titleMedium),
        if (!widget.desktopRules)
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            secondary: const Icon(AppIcons.timerOutlined),
            title: const Text('Focus session'),
            value: _focus,
            onChanged: (v) => setState(() => _focus = v),
          ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          secondary: const Icon(AppIcons.shieldOutlined),
          title: const Text('Always'),
          value: _always,
          onChanged: (v) => setState(() => _always = v),
        ),
        SwitchListTile(
          key: const ValueKey('blocking-windows-toggle'),
          contentPadding: EdgeInsets.zero,
          secondary: const Icon(AppIcons.schedule),
          title: const Text('Time windows'),
          value: _windowsEnabled,
          onChanged: (v) => setState(() {
            _windowsEnabled = v;
            if (v && widget.desktopRules) _always = false;
          }),
        ),
        if (_windowsEnabled) ...[
          for (var index = 0; index < _windows.length; index++)
            _buildWindow(index),
          TextButton.icon(
            onPressed: _windows.length < 12 ? _window : null,
            icon: const Icon(AppIcons.schedule),
            label: const Text('Add time'),
          ),
        ],
        if (!widget.desktopRules &&
            (_canSetBudget || _budgetEnabled || widget.onSetup == null))
          SwitchListTile(
            key: const ValueKey('blocking-budget-toggle'),
            contentPadding: EdgeInsets.zero,
            secondary: const Icon(AppIcons.hourglass),
            title: const Text('Shared daily budget'),
            value: _budgetEnabled,
            onChanged: _canSetBudget || _budgetEnabled
                ? (v) => setState(() {
                    _budgetEnabled = v;
                    if (v && !widget.usageGranted && _budget > _savedBudget) {
                      _budget = _savedBudget;
                    }
                    if (v && _budget == 0) {
                      _budget = widget.usageGranted ? 45 : _savedBudget;
                    }
                  })
                : null,
          ),
        if (_budgetEnabled) ...[
          DropdownButtonFormField<int>(
            key: ValueKey('budget-$_budget'),
            initialValue: _budget,
            decoration: const InputDecoration(labelText: 'Daily budget'),
            items: [
              for (final minutes in _budgetOptions())
                DropdownMenuItem(
                  value: minutes,
                  enabled: widget.usageGranted || minutes <= _savedBudget,
                  child: Text(minutes == 0 ? 'Off' : '${minutes}m'),
                ),
            ],
            onChanged: _canSetBudget
                ? (v) => setState(() => _budget = v!)
                : null,
          ),
          if (_canSetBudget)
            TextButton(
              onPressed: () => _customMinutes(true),
              child: const Text('Custom budget'),
            ),
        ],
        if (!widget.desktopRules && !widget.usageGranted)
          _setupRow(BlockingPlanSetup.budgets),
        const SizedBox(height: AppSpacing.sm),
        const Divider(),
        Text('Block now', style: Theme.of(ctx).textTheme.titleSmall),
        Wrap(
          spacing: AppSpacing.xs,
          children: [
            for (final minutes in [15, 60, 120])
              ActionChip(
                label: Text(minutes == 15 ? '15m' : '${minutes ~/ 60}h'),
                onPressed: () => setState(() {
                  if (widget.desktopRules) _always = false;
                  _until = DateTime.now()
                      .add(Duration(minutes: minutes))
                      .millisecondsSinceEpoch;
                }),
              ),
            if (_until > 0)
              ActionChip(
                label: const Text('Clear timer'),
                onPressed: () => setState(() => _until = 0),
              ),
            ActionChip(
              label: const Text('Custom'),
              onPressed: () => _customMinutes(false),
            ),
          ],
        ),
        if (_until > DateTime.now().millisecondsSinceEpoch)
          Text(
            'Until ${TimeOfDay.fromDateTime(DateTime.fromMillisecondsSinceEpoch(_until)).format(ctx)}',
          ),
      ],
    ),
  );

  Widget _buildWindow(int index) {
    final window = _windows[index];
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(
        '${_blockingClock(context, window.start)}–${_blockingClock(context, window.end)}',
      ),
      subtitle: Text(
        window.days.map((d) => _blockingWeekdays[d - 1]).join(' '),
      ),
      onTap: () => _window(index),
      trailing: IconButton(
        tooltip: 'Remove time',
        icon: const Icon(AppIcons.close),
        onPressed: () => setState(() => _windows.removeAt(index)),
      ),
    );
  }

  Widget _buildApps(BuildContext ctx) => AppSurface(
    variant: AppSurfaceVariant.subtle,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.desktopRules)
          Row(
            children: [
              Expanded(
                child: Text(
                  'Open apps',
                  style: Theme.of(ctx).textTheme.titleMedium,
                ),
              ),
              IconButton(
                tooltip: 'Refresh open apps',
                icon: const Icon(AppIcons.refresh),
                onPressed:
                    _blocked || _catalogLoading || widget.loadCatalog == null
                    ? null
                    : _loadCatalog,
              ),
            ],
          )
        else
          Text('Apps', style: Theme.of(ctx).textTheme.titleMedium),
        if (_catalogLoading)
          const LinearProgressIndicator(
            key: ValueKey('blocking-catalog-loading'),
          ),
        if (_catalogError != null)
          Row(
            children: [
              Expanded(child: Text(_catalogError!)),
              TextButton(
                onPressed: _saving ? null : _loadCatalog,
                child: const Text('Retry'),
              ),
            ],
          ),
        const SizedBox(height: AppSpacing.sm),
        TextField(
          readOnly: _saving,
          decoration: const InputDecoration(labelText: 'Search apps'),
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
              onPressed: () => _changeApps(_apps.clear, moved: {..._apps}),
              child: const Text('Clear'),
            ),
            if (!widget.desktopRules)
              _presetChip('Social media', _catalog.social),
            if (!widget.desktopRules) _presetChip('Games', _catalog.games),
          ],
        ),
        ConstrainedBox(
          constraints: BoxConstraints(maxHeight: _targetListHeight(ctx)),
          child: BlockingTargetList(
            key: _appListKey,
            ids: _catalog.visibleIds(_search, _apps),
            selected: _apps,
            controller: _appScroll,
            listKey: const ValueKey('blocking-app-list'),
            onChanged: (id, value) =>
                setState(() => value ? _apps.add(id) : _apps.remove(id)),
            itemBuilder: (id, change) => _catalog.tile(
              ctx,
              id: id,
              selected: _apps.contains(id),
              onChanged: change,
            ),
          ),
        ),
      ],
    ),
  );

  Widget _buildWebsites(BuildContext ctx) {
    if (!widget.websiteAllowed && _siteChoices.isEmpty && _sites.isEmpty) {
      return AppSurface(
        variant: AppSurfaceVariant.subtle,
        padding: EdgeInsets.zero,
        child: _setupRow(BlockingPlanSetup.websites, standalone: true),
      );
    }
    return AppSurface(
      variant: AppSurfaceVariant.subtle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!widget.websiteAllowed)
            _setupRow(BlockingPlanSetup.websites)
          else ...[
            Text(
              'Websites · ${_sites.length}',
              style: Theme.of(ctx).textTheme.titleMedium,
            ),
            TextField(
              controller: _domain,
              readOnly: _saving,
              decoration: InputDecoration(
                labelText: 'Search or add domain',
                hintText: 'youtube.com/shorts',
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
                for (final category in ['Social media', 'Video'])
                  FilterChip(
                    label: Text(category),
                    selected: _siteCategory == category,
                    onSelected: (_) => setState(() => _siteCategory = category),
                  ),
              ],
            ),
          ],
          const Divider(),
          ConstrainedBox(
            constraints: BoxConstraints(maxHeight: _targetListHeight(ctx)),
            child: BlockingTargetList(
              key: _siteListKey,
              controller: _siteScroll,
              listKey: const ValueKey('blocking-site-list'),
              selected: _sites,
              ids: _visibleSites(),
              onChanged: (id, value) =>
                  setState(() => value ? _sites.add(id) : _sites.remove(id)),
              itemBuilder: (domain, change) => CheckboxListTile(
                key: ValueKey('blocking-site-$domain'),
                contentPadding: EdgeInsets.zero,
                title: Text(domain),
                secondary: blockingWebsiteIcon(domain),
                value: _sites.contains(domain),
                checkboxScaleFactor: 1.25,
                onChanged:
                    widget.websiteAllowed ||
                        _sites.contains(domain) ||
                        (widget.plan?.sites.contains(domain) ?? false)
                    ? (v) => change(v!)
                    : null,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFooter(BuildContext ctx) => Padding(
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
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 80),
                child: SingleChildScrollView(
                  child: Text(
                    _error!,
                    style: Theme.of(ctx).textTheme.bodySmall?.copyWith(
                      color: Theme.of(ctx).colorScheme.error,
                    ),
                  ),
                ),
              ),
            ),
          ),
        if (_error != null && widget.onSetup != null && _missingAccess != null)
          TextButton(
            onPressed: () => _setup(_missingAccess!),
            child: Text(
              _missingAccess == BlockingPlanSetup.budgets
                  ? 'Allow usage access'
                  : 'Enable websites',
            ),
          ),
        _footerActions(),
      ],
    ),
  );
}

class _WebsiteScopeDialog extends StatelessWidget {
  const _WebsiteScopeDialog({required this.site, required this.selected});

  final BlockingSite site;
  final Set<String> selected;

  @override
  Widget build(BuildContext context) {
    final narrower = selected.any(
      (s) => s != site.target && BlockingSite.covers(s, site.target),
    );
    Widget option(IconData icon, String title, String rule) => ListTile(
      key: ValueKey('blocking-scope-$rule'),
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon),
      title: Text(title),
      subtitle: rule == site.host
          ? null
          : Text(rule.substring(site.host.length)),
      trailing: const Icon(AppIcons.chevronRight),
      onTap: () => Navigator.pop(context, rule),
    );
    return AlertDialog(
      scrollable: true,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      title: Text(site.host, style: Theme.of(context).textTheme.titleLarge),
      contentPadding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
      titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          option(AppIcons.publicOutlined, 'Entire website', site.host),
          if (site.path.isNotEmpty) ...[
            if (site.section != site.target)
              option(AppIcons.squaresFour, 'Only this section', site.section),
            option(AppIcons.addLink, 'Only this path', site.target),
            if (narrower)
              Text(
                'A narrower choice replaces the broader rule.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
          ] else
            Text(
              'No page path in this link.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
      ],
    );
  }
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
    final valid = minutes != null && minutes >= 1 && minutes <= widget.maximum;
    return AppEditorDialog(
      title: widget.title,
      icon: AppIcons.timerOutlined,
      secondary: TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      primary: FilledButton(
        onPressed: valid ? () => Navigator.pop(context, minutes) : null,
        child: const Text('Save'),
      ),
      child: TextField(
        controller: controller,
        keyboardType: TextInputType.number,
        decoration: InputDecoration(
          labelText: 'Minutes',
          helperText: '1–${widget.maximum}',
        ),
        onChanged: (_) => setState(() {}),
      ),
    );
  }
}
