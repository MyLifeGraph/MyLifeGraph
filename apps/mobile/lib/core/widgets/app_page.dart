import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../constants/app_spacing.dart';
import '../constants/app_radii.dart';
import '../theme/app_icons.dart';
import '../theme/app_liquid_glass.dart';
import 'app_page_header_actions_scope.dart';
import 'text_measure.dart';

class AppPage extends StatelessWidget {
  const AppPage({
    required this.title,
    required this.children,
    this.subtitle,
    this.actions,
    this.compactHeader = false,
    this.bottomPanel,
    this.viewportBody,
    this.viewportBottomPadding,
    this.outlineBody = false,
    this.outlineStartKey,
    this.backFallback,
    this.showBackForFallback = true,
    this.maxWidth = 1120,
    this.onRefresh,
    this.glassMotif = GlassMotif.header,
    super.key,
  });

  final String title;
  final GlassMotif glassMotif;
  final String? subtitle;
  final List<Widget> children;
  final List<Widget>? actions;
  final bool compactHeader;
  final Widget? bottomPanel;

  /// Opt-in bounded content below a fixed header; ordinary pages still scroll.
  final Widget? viewportBody;
  final double? viewportBottomPadding;
  final bool outlineBody;
  final GlobalKey? outlineStartKey;
  final String? backFallback;
  final bool showBackForFallback;
  final double maxWidth;

  /// Read-only pull refresh for the ordinary page scroller. Viewport-body
  /// pages wrap their own primary scroller to keep fixed controls in place.
  final Future<void> Function()? onRefresh;

  @override
  Widget build(BuildContext context) {
    final content = SafeArea(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final horizontalPadding = switch (constraints.maxWidth) {
            < 600 => AppSpacing.md,
            < 1000 => AppSpacing.lg,
            _ => AppSpacing.xl,
          };
          final desktopShell = MediaQuery.sizeOf(context).width >= 1100;
          final bottomPadding = desktopShell ? AppSpacing.xxl : 116.0;
          final header = _buildHeader(
            context,
            constraints.maxWidth,
            horizontalPadding,
          );
          if (viewportBody != null) {
            return Column(
              children: [
                header,
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      horizontalPadding,
                      AppSpacing.md,
                      horizontalPadding,
                      viewportBottomPadding ??
                          (desktopShell ? AppSpacing.md : AppSpacing.xl),
                    ),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: BoxConstraints(maxWidth: maxWidth),
                        child: viewportBody,
                      ),
                    ),
                  ),
                ),
              ],
            );
          }
          final scrollView = CustomScrollView(
            physics: onRefresh == null
                ? null
                : const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverToBoxAdapter(child: header),
              SliverPadding(
                padding: EdgeInsets.fromLTRB(
                  horizontalPadding,
                  AppSpacing.md,
                  horizontalPadding,
                  bottomPanel == null ? bottomPadding : AppSpacing.md,
                ),
                sliver: SliverList.separated(
                  itemBuilder: (context, index) => Center(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: maxWidth),
                      child: children[index],
                    ),
                  ),
                  separatorBuilder: (_, __) =>
                      const SizedBox(height: AppSpacing.md),
                  itemCount: children.length,
                ),
              ),
            ],
          );
          final refreshable = onRefresh == null
              ? scrollView
              : RefreshIndicator(onRefresh: onRefresh!, child: scrollView);
          if (bottomPanel == null) return refreshable;
          final body = Column(
            children: [
              Expanded(child: refreshable),
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: constraints.maxHeight * 0.45,
                ),
                child: SingleChildScrollView(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      horizontalPadding,
                      AppSpacing.sm,
                      horizontalPadding,
                      desktopShell ? AppSpacing.md : AppSpacing.xl,
                    ),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: BoxConstraints(maxWidth: maxWidth),
                        child: bottomPanel,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
          if (!outlineBody) return body;
          return _AnchoredOutline(
            anchor: outlineStartKey,
            body: body,
            outlineBuilder: (top) => Positioned.fill(
              top: top,
              bottom: desktopShell ? AppSpacing.sm : AppSpacing.lg,
              child: IgnorePointer(
                child: Center(
                  child: Container(
                    key: const Key('app-page-body-outline'),
                    width: maxWidth + AppSpacing.md,
                    margin: EdgeInsets.symmetric(
                      horizontal: horizontalPadding - AppSpacing.sm,
                    ),
                    decoration: BoxDecoration(
                      border: Border.all(
                        color: Theme.of(context).colorScheme.outlineVariant,
                      ),
                      borderRadius: BorderRadius.circular(AppRadii.md),
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
    return AppPageBackdrop(motif: glassMotif, child:content);
  }

  Widget _buildHeader(
    BuildContext context,
    double width,
    double horizontalPadding,
  ) {
    var pageTitleStyle = width >= 900
        ? Theme.of(context).textTheme.headlineLarge
        : Theme.of(context).textTheme.headlineMedium;
    final scaledBodySize = MediaQuery.textScalerOf(context).scale(16);
    final stackHeaderActions = width < 600 || scaledBodySize >= 24;
    // Query this route, not the navigator's top route. A Settings push
    // must not insert Back into the still-mounted page underneath it.
    final showBack =
        (ModalRoute.canPopOf(context) ?? false) ||
        (backFallback != null && showBackForFallback);

    final headerWidth = (width - horizontalPadding * 2).clamp(0.0, maxWidth);
    final sharesTitleRow = compactHeader
        ? scaledBodySize < 24
        : !stackHeaderActions;
    var menuWidth = headerWidth;
    if (sharesTitleRow && (actions?.isNotEmpty ?? false)) {
      final available = headerWidth - AppSpacing.sm -
          (showBack ? kMinInteractiveDimension + AppSpacing.sm : 0);
      double measureTitle() => singleLineWidth(
        context,
        TextSpan(text: title, style: pageTitleStyle),
      );
      menuWidth = available - measureTitle();
      // Reserve room for standalone buttons. The scrollable menu adapts to one slot.
      final count = actions!.every((action) => action is IconButton)
          ? actions!.length
          : 1;
      final buttonWidth = 48.0 * count + AppSpacing.xs * (count - 1);
      // Let larger accessibility text wrap at its requested size.
      if (compactHeader &&
          showBack &&
          width < 600 &&
          scaledBodySize <= 16 &&
          menuWidth < buttonWidth) {
        pageTitleStyle = Theme.of(context).textTheme.headlineSmall;
        menuWidth = available - measureTitle();
      }
    }

    return Padding(
      padding: EdgeInsets.fromLTRB(
        horizontalPadding,
        compactHeader ? AppSpacing.md : AppSpacing.lg,
        horizontalPadding,
        compactHeader ? 0 : AppSpacing.sm,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth),
          child: AppPageHeaderActionsScope(
            maxWidth: menuWidth.clamp(
              48.0,
              headerWidth.clamp(48.0, double.infinity),
            ),
            child: _AppPageHeader(
              title: title,
              subtitle: subtitle,
              titleStyle: pageTitleStyle,
              showBack: showBack,
              backFallback: backFallback,
              stackActions: stackHeaderActions,
              actions: actions,
              compact: compactHeader,
            ),
          ),
        ),
      ),
    );
  }
}

class _AnchoredOutline extends StatefulWidget {
  const _AnchoredOutline({
    required this.anchor,
    required this.body,
    required this.outlineBuilder,
  });

  final GlobalKey? anchor;
  final Widget body;
  final Widget Function(double top) outlineBuilder;

  @override
  State<_AnchoredOutline> createState() => _AnchoredOutlineState();
}

class _AnchoredOutlineState extends State<_AnchoredOutline> {
  final _bodyKey = GlobalKey();
  double? _top;
  bool _measurementScheduled = false;

  void _measureAfterLayout() {
    if (_measurementScheduled) return;
    _measurementScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _measurementScheduled = false;
      if (!mounted) return;
      final body = _bodyKey.currentContext?.findRenderObject() as RenderBox?;
      final anchor =
          widget.anchor?.currentContext?.findRenderObject() as RenderBox?;
      if (body == null || !body.hasSize) return;
      final top = anchor == null || !anchor.hasSize
          ? AppSpacing.xs
          : (anchor.localToGlobal(Offset.zero, ancestor: body).dy -
                    AppSpacing.sm)
                .clamp(0.0, body.size.height);
      if (_top != top) setState(() => _top = top);
    });
  }

  @override
  Widget build(BuildContext context) {
    _measureAfterLayout();
    return NotificationListener<Notification>(
      onNotification: (notification) {
        if (notification is ScrollNotification ||
            notification is SizeChangedLayoutNotification) {
          _measureAfterLayout();
        }
        return false;
      },
      child: Stack(
        key: _bodyKey,
        children: [widget.body, if (_top != null) widget.outlineBuilder(_top!)],
      ),
    );
  }
}

class _AppPageHeader extends StatelessWidget {
  const _AppPageHeader({
    required this.title,
    required this.subtitle,
    required this.titleStyle,
    required this.showBack,
    required this.backFallback,
    required this.stackActions,
    required this.actions,
    required this.compact,
  });

  final String title;
  final String? subtitle;
  final TextStyle? titleStyle;
  final bool showBack;
  final String? backFallback;
  final bool stackActions;
  final bool compact;
  final List<Widget>? actions;

  @override
  Widget build(BuildContext context) {
    final titleRow = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (showBack) ...[
          SizedBox.square(
            dimension: kMinInteractiveDimension,
            child: IconButton(
              key: const ValueKey('app-page-back'),
              style: AppLiquidGlass.violetOf(context)
                  ? const ButtonStyle(backgroundBuilder: AppLiquidGlass.control)
                  : null,
              tooltip: 'Back',
              onPressed: () {
                final activeRouter = GoRouter.maybeOf(context);
                if (ModalRoute.canPopOf(context) ?? false) {
                  Navigator.of(context).pop();
                } else if (backFallback != null) {
                  activeRouter?.go(backFallback!);
                }
              },
              icon: const Icon(AppIcons.arrowBack),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
        ],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (showBack)
                ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 48),
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Text(title, style: titleStyle),
                  ),
                )
              else
                Text(title, style: titleStyle),
              if (subtitle != null && !compact) ...[
                const SizedBox(height: AppSpacing.xs),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 720),
                  child: Text(
                    subtitle!,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
    final pageActions = actions;
    if (pageActions == null || pageActions.isEmpty) {
      if (!compact || subtitle == null) return titleRow;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          titleRow,
          const SizedBox(height: AppSpacing.xs),
          Text(subtitle!, style: Theme.of(context).textTheme.bodyMedium),
        ],
      );
    }
    final actionWrap = Wrap(
      alignment: WrapAlignment.end,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: AppSpacing.xs,
      runSpacing: AppSpacing.xs,
      children: pageActions,
    );
    if (compact) {
      return AppPageHeading(
        title: titleRow,
        actions: actionWrap,
        alignWithBackButton: showBack,
        subtitle: subtitle == null ? null : Text(subtitle!),
      );
    }
    if (stackActions) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          titleRow,
          const SizedBox(height: AppSpacing.sm),
          Align(alignment: Alignment.centerRight, child: actionWrap),
        ],
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: titleRow),
        const SizedBox(width: AppSpacing.sm),
        Flexible(child: actionWrap),
      ],
    );
  }
}

/// Compact main-page heading; enlarged text keeps actions above the title.
class AppPageHeading extends StatelessWidget {
  const AppPageHeading({
    required this.title,
    required this.actions,
    this.subtitle,
    this.alignWithBackButton = false,
    super.key,
  });

  final Widget title;
  final Widget actions;
  final Widget? subtitle;
  final bool alignWithBackButton;

  @override
  Widget build(BuildContext context) {
    final largeText = MediaQuery.textScalerOf(context).scale(16) >= 24;
    final inheritedWidth = AppPageHeaderActionsScope.maxWidthOf(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        var available = inheritedWidth ?? constraints.maxWidth;
        // Loaded Today/Insights headings do not go through AppPage's string title.
        // Reserve their actual glyph width too, without changing the title layout.
        if (inheritedWidth == null && !largeText && title is Text) {
          final text = title as Text;
          final span =
              text.textSpan ??
              TextSpan(
                text: text.data,
                style: DefaultTextStyle.of(context).style.merge(text.style),
              );
          available -= singleLineWidth(context, span) + AppSpacing.sm;
        }
        // Avoid showing a slice of the next icon when the title leaves
        // room for fewer than four targets. The island has 2px per edge.
        if (available < 180) {
          available = 4.0 + ((available - 4) ~/ 44) * 44;
        }
        final scopedActions = AppPageHeaderActionsScope(
          maxWidth: available.clamp(48.0, double.infinity),
          child: actions,
        );
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (largeText) ...[
              Align(alignment: Alignment.topRight, child: scopedActions),
              const SizedBox(height: AppSpacing.xs),
              title,
            ] else
              Row(
                // A wrapped title beside Back keeps both controls at the top.
                crossAxisAlignment: alignWithBackButton
                    ? CrossAxisAlignment.start
                    : CrossAxisAlignment.center,
                children: [
                  Expanded(child: title),
                  const SizedBox(width: AppSpacing.sm),
                  scopedActions,
                ],
              ),
            if (subtitle != null) ...[
              const SizedBox(height: AppSpacing.xs),
              subtitle!,
            ],
          ],
        );
      },
    );
  }
}

/// A fixed, non-interactive page backdrop for full-screen flows that own
/// their navigation and scrolling, as well as standard AppPage routes.
class AppPageBackdrop extends StatelessWidget {
  const AppPageBackdrop({required this.child, this.motif=GlassMotif.header, super.key});
  final Widget child;
  final GlassMotif motif;

  @override
  Widget build(BuildContext context) {
    // Keep the page mounted when switching appearances. Only the backdrop
    // changes, so scrolling and in-progress edits survive a theme change.
    return Stack(
      fit: StackFit.passthrough,
      clipBehavior: Clip.none,
      children: [
        if (Theme.of(context).extension<AppLiquidGlass>() case final glass?)
          Positioned.fill(
            child: IgnorePointer(
              child: RepaintBoundary(
                child: DecoratedBox(
                  key: const ValueKey('liquid-glass-page-background'),
                  decoration: BoxDecoration(gradient: glass.base),
                  child: LiquidGlassLightAccents(motif: motif),
                ),
              ),
            ),
          ),
        child,
      ],
    );
  }
}
