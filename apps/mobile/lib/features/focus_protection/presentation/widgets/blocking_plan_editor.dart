part of '../pages/blocking_page.dart';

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
  // Match Android BlockingPlans.save and BlockingDomains.host. Native
  // validation still owns the grant and revision at the time of writing.
  static const _targetLimit = 500;
  static const _hostLimit = 253;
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
  late _AppCatalog _catalog;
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
    _catalog = _AppCatalog(widget.catalog);
    if (widget.loadCatalog != null) {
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
        _catalog = _AppCatalog(catalog);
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
    if (p.apps.length > _targetLimit || p.sites.length > _targetLimit) {
      final type = p.apps.length > _targetLimit ? 'apps' : 'websites';
      setState(() => _error = 'Select up to $_targetLimit $type per plan.');
      return;
    }
    final previous = widget.plan;
    if (!widget.usageGranted &&
        p.budget > 0 &&
        (previous == null ||
            p.budget > previous.budget ||
            !previous.apps.containsAll(p.apps) ||
            !previous.sites.containsAll(p.sites))) {
      setState(() {
        _error =
            'Enable usage access or turn off the daily budget for new targets.';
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

  void _addDomain() {
    final raw = _domain.text.trim();
    final uri = Uri.tryParse(raw.contains('://') ? raw : 'https://$raw');
    final host = uri?.host.toLowerCase().replaceFirst(RegExp(r'\.$'), '') ?? '';
    if (uri == null ||
        !['http', 'https'].contains(uri.scheme) ||
        uri.userInfo.isNotEmpty ||
        host.length > _hostLimit ||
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

  List<String> _visibleSites() {
    final search = _domain.text.toLowerCase();
    final suggestions = _siteCategory == 'Video' ? _videoSites : _socialSites;
    return _siteOrder.where((domain) {
      if (_sites.contains(domain)) return true;
      final suggested = widget.websiteAllowed && suggestions.contains(domain);
      return (_siteChoices.contains(domain) || suggested) &&
          (search.isEmpty || domain.contains(search));
    }).toList();
  }

  List<int> _budgetOptions() {
    final previous = widget.plan?.budget ?? 0;
    final options = {15, 30, 45, 60, 90, 120, 180, 240, _budget};
    return options
        .where((minutes) => widget.usageGranted || minutes <= previous)
        .toList()
      ..sort();
  }

  double _targetListHeight(BuildContext ctx) =>
      (MediaQuery.sizeOf(ctx).height * .35).clamp(128.0, 300.0);

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_saving,
    child: FractionallySizedBox(
      heightFactor: .92,
      child: Builder(
        builder: (ctx) {
          return BlockingEditorDismissGuard(
            enabled: !_saving && !_sectionMoving,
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
                    excluding: _saving,
                    child: AbsorbPointer(
                      absorbing: _saving,
                      child: Column(
                        children: [
                          _buildHeader(ctx, bounds),
                          Expanded(
                            child: RootTabPager(
                              index: _section,
                              count: 3,
                              enabled: !_saving,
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
      padding: EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.md,
        AppSpacing.lg,
      ),
      children: [
        if (index == 0) _buildRules(ctx),
        const SizedBox(height: AppSpacing.md),
        if (index == 1) _buildApps(ctx),
        const SizedBox(height: AppSpacing.md),
        if (index == 2) _buildWebsites(ctx),
        const SizedBox(height: AppSpacing.md),
      ],
    ),
  );

  Widget _buildRules(BuildContext ctx) => AppSurface(
    key: const ValueKey('blocking-rules'),
    variant: AppSurfaceVariant.subtle,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Rules', style: Theme.of(ctx).textTheme.titleMedium),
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
          onChanged: (v) => setState(() => _windowsEnabled = v),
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
        SwitchListTile(
          key: const ValueKey('blocking-budget-toggle'),
          contentPadding: EdgeInsets.zero,
          secondary: const Icon(AppIcons.hourglass),
          title: const Text('Shared daily budget'),
          value: _budgetEnabled,
          onChanged: widget.usageGranted || (widget.plan?.budget ?? 0) > 0
              ? (v) => setState(() {
                  _budgetEnabled = v;
                  if (v && _budget == 0) {
                    _budget = widget.usageGranted ? 45 : widget.plan!.budget;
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
                  child: Text(minutes == 0 ? 'Off' : '${minutes}m'),
                ),
            ],
            onChanged: widget.usageGranted || (widget.plan?.budget ?? 0) > 0
                ? (v) => setState(() => _budget = v!)
                : null,
          ),
          if (widget.usageGranted || (widget.plan?.budget ?? 0) > 0)
            TextButton(
              onPressed: () => _customMinutes(true),
              child: const Text('Custom budget'),
            ),
          if (!widget.usageGranted)
            const Text('Enable budgets on Plans first.'),
        ],
        const SizedBox(height: AppSpacing.sm),
        const Divider(),
        Text('Block now', style: Theme.of(ctx).textTheme.titleSmall),
        Wrap(
          spacing: AppSpacing.xs,
          children: [
            for (final minutes in [15, 60, 120])
              ActionChip(
                label: Text(minutes == 15 ? '15m' : '${minutes ~/ 60}h'),
                onPressed: () => setState(
                  () => _until = DateTime.now()
                      .add(Duration(minutes: minutes))
                      .millisecondsSinceEpoch,
                ),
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
            _presetChip('Social media', _catalog.social),
            _presetChip('Games', _catalog.games),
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
            itemBuilder: (id, change) => _buildAppRow(ctx, id, change),
          ),
        ),
      ],
    ),
  );

  Widget _buildAppRow(BuildContext ctx, String id, ValueChanged<bool> change) {
    final icon = _catalog.icon(id);
    final colors = Theme.of(ctx).colorScheme;
    return CheckboxListTile(
      key: ValueKey('blocking-app-$id'),
      contentPadding: EdgeInsets.zero,
      title: Tooltip(message: id, child: Text(_catalog.label(id))),
      secondary: icon == null
          ? const Icon(AppIcons.devicesOutlined)
          : Image.memory(
              icon,
              width: 32,
              height: 32,
              errorBuilder: (_, _, _) => const SizedBox.square(
                dimension: 32,
                child: Icon(AppIcons.devicesOutlined),
              ),
            ),
      value: _apps.contains(id),
      checkboxScaleFactor: 1.25,
      activeColor: colors.primary,
      checkColor: colors.onPrimary,
      side: BorderSide(color: colors.outline, width: 2),
      onChanged: (value) => change(value!),
    );
  }

  Widget _buildWebsites(BuildContext ctx) => AppSurface(
    variant: AppSurfaceVariant.subtle,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Websites · ${_sites.length}',
          style: Theme.of(ctx).textTheme.titleMedium,
        ),
        if (!widget.websiteAllowed)
          const Text('Enable websites on Plans first.')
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
                      (widget.plan?.sites.contains(domain) ?? false)
                  ? (v) => change(v!)
                  : null,
            ),
          ),
        ),
      ],
    ),
  );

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
        _footerActions(),
      ],
    ),
  );
}

/// Indexed once per installed-app snapshot. A retry replaces the entire index,
/// including decoded icons. A search or a selection only changes visibility.
class _AppCatalog {
  _AppCatalog(List<Map> apps) {
    for (final app in apps) {
      final id = app['packageName'] as String;
      if (_byId.containsKey(id)) continue;
      _byId[id] = app;
      _searchLabels[id] = '${app['label']} $id'.toLowerCase();
      if (app['category'] == 'Games') games.add(id);
      if (_socialPackages.contains(id)) social.add(id);
    }
    _ids = List.unmodifiable(_byId.keys);
  }

  final _byId = <String, Map>{};
  final _searchLabels = <String, String>{};
  final _icons = <String, Uint8List?>{};
  final games = <String>{};
  final social = <String>{};
  late final List<String> _ids;

  String label(String id) => _byId[id]!['label'] as String;

  List<String> visibleIds(String search, Set<String> selected) {
    if (search.isEmpty) return _ids;
    return [
      for (final id in _ids)
        if (selected.contains(id) || _searchLabels[id]!.contains(search)) id,
    ];
  }

  Uint8List? icon(String id) => _icons.putIfAbsent(id, () {
    final data = _byId[id]?['icon'];
    if (data is! String || data.isEmpty) return null;
    try {
      return base64Decode(data);
    } on FormatException {
      return null;
    }
  });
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
