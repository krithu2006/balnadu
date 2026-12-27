import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../theme/app_theme.dart';
import 'glass.dart';

/// A command surface, never a second reading position. [currentPage] is the
/// reader's committed zero-based index; only a settled intentional selection
/// calls [onSelected]. Scrubbing rebuilds this small widget, not the book.
class ReaderPageWheel extends StatefulWidget {
  /// On narrow phones, the scaled title needs its own row and the visible
  /// counter can use a short fraction with the full localized spoken label.
  static bool usesCompactChrome(BuildContext context) =>
      MediaQuery.sizeOf(context).width <= 430 &&
      MediaQuery.textScalerOf(context).scale(20) >= 40;

  /// Extra room for a localized caption at large accessibility text sizes.
  /// Both readers reserve this space outside their page gesture surface.
  static double footerExtent(BuildContext context, {double baseHeight = 112}) =>
      baseHeight +
      (MediaQuery.textScalerOf(context).scale(20) - 20).clamp(0.0, 40.0) * 8;

  final bool optical;
  final int currentPage;
  final int pageCount;
  final ValueChanged<int> onSelected;
  final bool enabled;
  final Key? captionKey;

  const ReaderPageWheel({
    super.key,
    required this.currentPage,
    required this.pageCount,
    required this.onSelected,
    this.optical = false,
    this.enabled = true,
    this.captionKey,
  }) : assert(pageCount > 0),
       assert(currentPage >= 0 && currentPage < pageCount);

  @override
  State<ReaderPageWheel> createState() => _ReaderPageWheelState();
}

class _ReaderPageWheelState extends State<ReaderPageWheel> {
  int? _preview;

  @override
  void didUpdateWidget(covariant ReaderPageWheel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.pageCount != widget.pageCount) {
      _preview = null;
    } else if (oldWidget.currentPage != widget.currentPage) {
      _preview ??= oldWidget.currentPage;
    }
  }

  String _label(int index) => 'comic_page_progress'.trParams({
    'n': '${index + 1}',
    'total': '${widget.pageCount}',
  });

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final compact = ReaderPageWheel.usesCompactChrome(context);
    final preview = _preview;
    final previewing = preview != null && preview != widget.currentPage;
    final label = _label(widget.currentPage);
    final caption = previewing
        ? 'reader_page_preview'.trParams({'page': _label(preview)})
        : label;
    final visualCaption = compact
        ? '${(previewing ? preview : widget.currentPage) + 1} / ${widget.pageCount}'
        : caption;
    final accent = AppColors.gold;
    return Semantics(
      container: true,
      label: label,
      value: label,
      hint: previewing ? caption : null,
      increasedValue:
          widget.enabled && widget.currentPage < widget.pageCount - 1
          ? _label(widget.currentPage + 1)
          : null,
      decreasedValue: widget.enabled && widget.currentPage > 0
          ? _label(widget.currentPage - 1)
          : null,
      liveRegion: !previewing,
      onIncrease: widget.enabled && widget.currentPage < widget.pageCount - 1
          ? () => widget.onSelected(widget.currentPage + 1)
          : null,
      onDecrease: widget.enabled && widget.currentPage > 0
          ? () => widget.onSelected(widget.currentPage - 1)
          : null,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 176),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final scale = MediaQuery.textScalerOf(context).scale(20) / 20;
                const slots = 3;
                final height = (48 * scale).clamp(48.0, 76.0);
                return SizedBox(
                  height: height,
                  child: Stack(
                    // The halo and selection rim paint beyond the pill. Only
                    // the moving digits are clipped by their own viewport.
                    clipBehavior: Clip.none,
                    fit: StackFit.expand,
                    children: [
                      _WheelGlass(
                        key: const ValueKey('reader_page_wheel'),
                        dark: dark,
                        child: const SizedBox.expand(),
                      ),
                      Center(
                        child: IgnorePointer(
                          child: _WheelGlass(
                            key: const ValueKey('reader_page_wheel_selection'),
                            dark: dark,
                            selected: true,
                            child: SizedBox(
                              width: constraints.maxWidth / slots - 12,
                              height: height - 6,
                            ),
                          ),
                        ),
                      ),
                      _WheelStrip(
                        currentPage: widget.currentPage,
                        pageCount: widget.pageCount,
                        slots: slots,
                        extent: constraints.maxWidth / slots,
                        enabled: widget.enabled,
                        label: _label,
                        onPreview: (index) {
                          if (mounted && _preview != index) {
                            setState(() => _preview = index);
                          }
                        },
                        onSelected: widget.onSelected,
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 8),
          ExcludeSemantics(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 196),
              child: LayoutBuilder(
                builder: (context, constraints) => _WheelGlass(
                  key: const ValueKey('reader_page_wheel_counter'),
                  dark: dark,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 36),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 7,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (!compact && constraints.maxWidth >= 184) ...[
                            _CounterDash(accent),
                            const SizedBox(width: 7),
                          ],
                          Icon(
                            compact && previewing
                                ? Icons.visibility_outlined
                                : Icons.menu_book_rounded,
                            size: 12,
                            color: AppColors.inkSoft,
                          ),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              visualCaption,
                              key:
                                  widget.captionKey ??
                                  const ValueKey('reader_page_wheel_caption'),
                              textAlign: TextAlign.center,
                              style: AppFonts.body(
                                Get.locale,
                                base: TextStyle(
                                  fontSize: 11.5,
                                  height: 1.3,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.ink,
                                ),
                              ),
                            ),
                          ),
                          if (!compact && constraints.maxWidth >= 184) ...[
                            const SizedBox(width: 7),
                            _CounterDash(accent),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Preserve the regular reader overlay, while letting accessibility text set
/// its own footer height on narrow phones.
class ReaderPageLayout extends StatelessWidget {
  const ReaderPageLayout({
    super.key,
    required this.page,
    required this.controls,
    this.bottomInset = 0,
  });

  final Widget page;
  final Widget controls;
  final double bottomInset;

  @override
  Widget build(BuildContext context) {
    if (ReaderPageWheel.usesCompactChrome(context)) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: page),
          const SizedBox(height: 6),
          controls,
          SizedBox(height: bottomInset),
        ],
      );
    }

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(
          bottom: ReaderPageWheel.footerExtent(context),
          child: page,
        ),
        Positioned(left: 0, right: 0, bottom: bottomInset, child: controls),
      ],
    );
  }
}

/// The same small frosted material for the wheel, focus frame and caption.
/// Accent roles keep Peacock cyan and preserve each other theme's identity.
class _WheelGlass extends StatelessWidget {
  const _WheelGlass({
    super.key,
    required this.dark,
    required this.child,
    this.selected = false,
  });

  final bool dark, selected;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final accent = AppColors.gold;
    final radius = BorderRadius.circular(selected ? 13 : 28);
    final rim = selected
        ? Color.lerp(accent, Colors.white, dark ? .42 : .15)!
        : accent;
    return GlassSurface(
      lens:
          context.findAncestorWidgetOfExactType<ReaderPageWheel>()?.optical ==
              true
          ? (selected ? Lens.segment : Lens.field)
          : null,
      blurSigma: selected ? 8 : 16,
      borderRadius: radius,
      sheen: false,
      fill: Color.alphaBlend(
        accent.withValues(alpha: selected ? .10 : .025),
        AppColors.creamCard.withValues(alpha: dark ? .62 : .32),
      ),
      border: Border.all(
        color: rim.withValues(alpha: selected ? (dark ? .92 : .8) : .46),
        width: selected ? 1.25 : .85,
      ),
      boxShadow: [
        BoxShadow(
          color: accent.withValues(
            alpha: selected ? (dark ? .30 : .12) : (dark ? .16 : .055),
          ),
          blurRadius: selected ? 12 : 16,
          spreadRadius: selected ? .5 : 0,
        ),
        if (selected)
          BoxShadow(
            color: rim.withValues(alpha: dark ? .30 : .12),
            blurRadius: 4,
          ),
      ],
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: radius,
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Colors.white.withValues(
                alpha: selected ? (dark ? .16 : .55) : (dark ? .06 : .32),
              ),
              accent.withValues(alpha: selected ? .035 : .015),
              Colors.transparent,
            ],
            stops: const [0, .4, 1],
          ),
        ),
        child: child,
      ),
    );
  }
}

class _CounterDash extends StatelessWidget {
  const _CounterDash(this.color);
  final Color color;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 8,
    height: 1,
    child: ColoredBox(color: color.withValues(alpha: .5)),
  );
}

class _WheelStrip extends StatefulWidget {
  final int currentPage, pageCount, slots;
  final double extent;
  final bool enabled;
  final String Function(int) label;
  final ValueChanged<int?> onPreview;
  final ValueChanged<int> onSelected;

  const _WheelStrip({
    required this.currentPage,
    required this.pageCount,
    required this.slots,
    required this.extent,
    required this.enabled,
    required this.label,
    required this.onPreview,
    required this.onSelected,
  });

  @override
  State<_WheelStrip> createState() => _WheelStripState();
}

class _WheelStripState extends State<_WheelStrip> with WidgetsBindingObserver {
  late PageController _pages;
  late int _highlight;
  bool _intentional = false;
  int _generation = 0;

  bool get _reduced =>
      MediaQuery.disableAnimationsOf(context) ||
      MediaQuery.accessibleNavigationOf(context);

  PageController _controller() => PageController(
    initialPage: widget.currentPage,
    viewportFraction: 1 / widget.slots,
    keepPage: false,
  );

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _highlight = widget.currentPage;
    _pages = _controller();
  }

  @override
  void didUpdateWidget(covariant _WheelStrip oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.slots != widget.slots ||
        oldWidget.extent != widget.extent ||
        oldWidget.pageCount != widget.pageCount) {
      final generation = ++_generation;
      _intentional = false;
      _highlight = widget.currentPage;
      final oldPages = _pages;
      _pages = _controller();
      // Let PageView detach its old position before releasing the controller.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        oldPages.dispose();
        if (mounted && generation == _generation) widget.onPreview(null);
      });
    } else if (oldWidget.currentPage != widget.currentPage ||
        oldWidget.enabled != widget.enabled) {
      _intentional = false;
      final generation = ++_generation;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || generation != _generation) return;
        _center(widget.currentPage, animate: !_reduced);
      });
    }
  }

  void _center(int index, {required bool animate}) {
    if (!_pages.hasClients) return;
    if (((_pages.page ?? index.toDouble()) - index).abs() < .001) {
      widget.onPreview(null);
      _settle();
      return;
    }
    if (animate) {
      unawaited(
        _pages.animateToPage(
          index,
          duration: const Duration(milliseconds: 230),
          curve: Curves.easeOutCubic,
        ),
      );
    } else {
      _pages.jumpToPage(index);
      _settle(); // jumpToPage on an already centered item emits no scroll end.
    }
  }

  void _tap(int index) {
    if (!widget.enabled) return;
    _generation++;
    _intentional = true;
    _center(index, animate: !_reduced);
    if ((_pages.page! - index).abs() < .001) _settle();
  }

  void _settle() {
    if (!_pages.hasClients) return;
    final index = (_pages.page ?? widget.currentPage.toDouble()).round().clamp(
      0,
      widget.pageCount - 1,
    );
    final intentional = _intentional;
    _intentional = false;
    if (intentional || index == widget.currentPage) widget.onPreview(null);
    if (intentional && widget.enabled && index != widget.currentPage) {
      widget.onSelected(index);
    }
  }

  @override
  void dispose() {
    _generation++;
    WidgetsBinding.instance.removeObserver(this);
    _pages.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) return;
    _generation++;
    _intentional = false;
    widget.onPreview(null);
    _center(widget.currentPage, animate: false);
  }

  @override
  Widget build(BuildContext context) {
    return NotificationListener<ScrollNotification>(
      onNotification: (notification) {
        if (notification.depth != 0) return false;
        if (notification is ScrollStartNotification &&
            notification.dragDetails != null &&
            widget.enabled) {
          _generation++;
          _intentional = true;
        }
        if (notification is ScrollEndNotification) _settle();
        return false;
      },
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapUp: widget.enabled
            ? (details) {
                final offset =
                    details.localPosition.dx - widget.extent * widget.slots / 2;
                final index =
                    ((_pages.page ?? widget.currentPage.toDouble()) +
                            offset / widget.extent)
                        .round()
                        .clamp(0, widget.pageCount - 1);
                _tap(index);
              }
            : null,
        child: ScrollConfiguration(
          behavior: ScrollConfiguration.of(context).copyWith(overscroll: false),
          child: KeyedSubtree(
            key: ObjectKey(_pages),
            child: PageView.builder(
              key: const ValueKey('reader_page_wheel_scroll'),
              controller: _pages,
              scrollDirection: Axis.horizontal,
              pageSnapping: false,
              physics: widget.enabled && widget.pageCount > 1
                  ? _WheelSnapPhysics(extent: widget.extent)
                  : const NeverScrollableScrollPhysics(),
              itemCount: widget.pageCount,
              onPageChanged: (index) {
                if (_highlight == index) return;
                _highlight = index;
                widget.onPreview(index == widget.currentPage ? null : index);
                if (_intentional) {
                  if (!kIsWeb &&
                      defaultTargetPlatform == TargetPlatform.android) {
                    unawaited(HapticFeedback.selectionClick());
                  }
                }
              },
              itemBuilder: (context, index) => AnimatedBuilder(
                animation: _pages,
                builder: (context, _) {
                  final position =
                      _pages.hasClients && _pages.position.hasContentDimensions
                      ? _pages.page ?? widget.currentPage.toDouble()
                      : widget.currentPage.toDouble();
                  final emphasis = (1 - (position - index).abs()).clamp(
                    0.0,
                    1.0,
                  );
                  final selected = index == widget.currentPage;
                  return Semantics(
                    label: widget.label(index),
                    selected: selected,
                    button: true,
                    enabled: widget.enabled,
                    onTap: widget.enabled ? () => _tap(index) : null,
                    child: ExcludeSemantics(
                      child: Center(
                        child: Container(
                          key: ValueKey('reader_wheel_page_${index + 1}'),
                          padding: const EdgeInsets.symmetric(horizontal: 7),
                          color: Colors.transparent,
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              '${index + 1}',
                              style: AppFonts.body(
                                Get.locale,
                                base: TextStyle(
                                  fontSize: 14 + 10 * emphasis,
                                  fontWeight: emphasis > .5
                                      ? FontWeight.w800
                                      : FontWeight.w500,
                                  color: Color.lerp(
                                    AppColors.inkSoft,
                                    AppColors.ink,
                                    emphasis,
                                  ),
                                ),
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
          ),
        ),
      ),
    );
  }
}

/// Native drag/ballistic scrolling with an exact item-center destination. A
/// quick fling can travel up to five numbers; it never runs book transitions
/// for intermediate highlights or springs past the first/last page.
class _WheelSnapPhysics extends ClampingScrollPhysics {
  final double extent;
  const _WheelSnapPhysics({required this.extent, super.parent});

  @override
  _WheelSnapPhysics applyTo(ScrollPhysics? ancestor) =>
      _WheelSnapPhysics(extent: extent, parent: buildParent(ancestor));

  @override
  Simulation? createBallisticSimulation(
    ScrollMetrics position,
    double velocity,
  ) {
    final tolerance = toleranceFor(position);
    final travel = velocity.abs() < tolerance.velocity
        ? 0.0
        : (velocity * .16).clamp(-extent * 5, extent * 5);
    final target = ((position.pixels + travel) / extent).round() * extent;
    final bounded = target.clamp(
      position.minScrollExtent,
      position.maxScrollExtent,
    );
    if ((bounded - position.pixels).abs() < tolerance.distance) return null;
    final distance = bounded - position.pixels;
    // A very fast fling can otherwise carry a spring past its capped target
    // and highlight another number before coming back. Keep the native
    // overdamped spring's approach monotonic, including at book boundaries.
    final settlingVelocity = velocity.sign == distance.sign
        ? velocity.abs().clamp(0.0, distance.abs() * 8) * distance.sign
        : 0.0;
    return ScrollSpringSimulation(
      spring,
      position.pixels,
      bounded,
      settlingVelocity,
      tolerance: tolerance,
    );
  }
}
