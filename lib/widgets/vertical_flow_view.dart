import 'package:flutter/material.dart';

/// Commands only: the reader's committed index remains the source of truth.
class VerticalFlowController {
  _VerticalFlowViewState? _state;
  void next() => _state?._turn(1);
  void previous() => _state?._turn(-1);
}

/// Lazy, full-page vertical navigation. Commits only after scrolling stops,
/// never at PageView's halfway crossing (which may still be cancelled).
class VerticalFlowView extends StatefulWidget {
  final VerticalFlowController controller;
  final int currentPage;
  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;
  final ValueChanged<int> onPageChanged;
  final VoidCallback onPastLastPage;
  final bool turnsEnabled;
  final String Function(int)? pageLabel;

  const VerticalFlowView({
    super.key,
    required this.controller,
    required this.currentPage,
    required this.itemCount,
    required this.itemBuilder,
    required this.onPageChanged,
    required this.onPastLastPage,
    this.turnsEnabled = true,
    this.pageLabel,
  });

  @override
  State<VerticalFlowView> createState() => _VerticalFlowViewState();
}

class _VerticalFlowViewState extends State<VerticalFlowView>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final PageController _pages;
  late final AnimationController _reflection;
  late int _committed;
  int? _reflectionPage;
  double? _suspendedPage;
  double _endDrag = 0;
  double _proseEdgeDrag = 0;

  bool get _reduced =>
      MediaQuery.disableAnimationsOf(context) ||
      MediaQuery.accessibleNavigationOf(context);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _committed = widget.currentPage;
    _pages = PageController(initialPage: _committed);
    _reflection =
        AnimationController(
          vsync: this,
          duration: const Duration(milliseconds: 280),
          value: 1,
        )..addStatusListener((status) {
          if (status == AnimationStatus.completed && _reflectionPage != null) {
            setState(() => _reflectionPage = null);
          }
        });
    widget.controller._state = this;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_reduced) _clearReflection();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed && _reflectionPage != null) {
      setState(_clearReflection);
    }
  }

  @override
  void didUpdateWidget(covariant VerticalFlowView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller._state = null;
      widget.controller._state = this;
    }
    if (widget.currentPage != _committed) {
      _committed = widget.currentPage;
      _suspendedPage = null;
      _clearReflection();
      _pages.jumpToPage(_committed);
    }
    if (!widget.turnsEnabled) {
      _clearReflection();
      if (oldWidget.turnsEnabled &&
          _pages.hasClients &&
          _pages.position.isScrollingNotifier.value) {
        _suspendedPage = _pages.page;
        // Cancel driven/ballistic travel at its exact current offset. Merely
        // installing NeverScrollable physics does not cancel animateToPage.
        // jumpTo starts a new ballistic simulation; goIdle preserves pixels
        // without initiating another snap while the handle owns the pointer.
        (_pages.position as ScrollPositionWithSingleContext).goIdle();
      }
    } else if (!oldWidget.turnsEnabled && _suspendedPage != null) {
      final paused = _suspendedPage!;
      _suspendedPage = null;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted ||
            !widget.turnsEnabled ||
            !_pages.hasClients ||
            _pages.position.isScrollingNotifier.value ||
            ((_pages.page ?? paused) - paused).abs() > .0001) {
          return;
        }
        final target = paused.round().clamp(0, widget.itemCount - 1);
        if (_reduced) {
          _pages.jumpToPage(target);
        } else {
          _pages.animateToPage(
            target,
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOutCubic,
          );
        }
      });
    }
  }

  void _clearReflection() {
    _reflection.stop();
    _reflectionPage = null;
  }

  void _turn(int direction) {
    if (!widget.turnsEnabled ||
        !_pages.hasClients ||
        _pages.position.isScrollingNotifier.value) {
      return;
    }
    final target = _committed + direction;
    if (target >= widget.itemCount) {
      widget.onPastLastPage();
    } else if (target >= 0) {
      if (_reduced) {
        _pages.jumpToPage(target);
      } else {
        _pages.animateToPage(
          target,
          duration: const Duration(milliseconds: 440),
          curve: Curves.easeInOutCubic,
        );
      }
    }
  }

  bool _onScroll(ScrollNotification notification) {
    if (!widget.turnsEnabled) {
      _endDrag = _proseEdgeDrag = 0;
      return false;
    }
    // Long prose keeps its existing internal scrolling. Once the reader
    // deliberately swipes beyond that text's edge, continue to an adjacent
    // page on release. This affects only content inside Vertical Flow.
    if (notification.depth != 0) {
      if (notification is ScrollStartNotification) _proseEdgeDrag = 0;
      if (notification is ScrollUpdateNotification &&
          notification.dragDetails != null) {
        _proseEdgeDrag = 0;
      }
      if (notification is OverscrollNotification &&
          notification.dragDetails != null) {
        _proseEdgeDrag += notification.overscroll;
      }
      if (notification is ScrollEndNotification) {
        final direction = _proseEdgeDrag.sign.toInt();
        final turn = _proseEdgeDrag.abs() >= 64;
        _proseEdgeDrag = 0;
        if (turn) _turn(direction);
      }
      return false;
    }
    if (notification is ScrollStartNotification ||
        notification is ScrollUpdateNotification) {
      _endDrag = 0;
    }
    if (notification is ScrollStartNotification && _reflectionPage != null) {
      setState(_clearReflection);
    }
    if (notification is OverscrollNotification &&
        notification.dragDetails != null &&
        _committed == widget.itemCount - 1) {
      _endDrag = (_endDrag + notification.overscroll).clamp(0.0, 1000.0);
    }
    if (notification is ScrollEndNotification) {
      final index = (_pages.page ?? _committed.toDouble()).round().clamp(
        0,
        widget.itemCount - 1,
      );
      if (index != _committed) {
        setState(() {
          _committed = index;
          // Commit-on-settle is the hysteresis: crossing halfway while held,
          // tiny reversals and cancelled turns never acknowledge a page.
          _reflectionPage = !_reduced && widget.turnsEnabled ? index : null;
        });
        if (_reflectionPage != null) _reflection.forward(from: 0);
        widget.onPageChanged(index);
      } else if (widget.turnsEnabled && _endDrag >= 64) {
        widget.onPastLastPage();
      }
      _endDrag = 0;
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    // A mid-turn takeover freezes both travel and its existing paint transform;
    // forcing that partial sheet to identity would move text under the finger.
    final quiet = _reduced || (!widget.turnsEnabled && _suspendedPage == null);
    final colors = Theme.of(context).colorScheme;
    return Semantics(
      container: true,
      liveRegion: true,
      label: widget.pageLabel?.call(_committed),
      child: NotificationListener<ScrollNotification>(
        onNotification: _onScroll,
        child: PageView.builder(
          controller: _pages,
          scrollDirection: Axis.vertical,
          // The custom physics owns snapping and clamps even a very long drag.
          pageSnapping: false,
          physics: widget.turnsEnabled
              ? _SinglePagePhysics(anchor: () => _committed)
              : const NeverScrollableScrollPhysics(),
          itemCount: widget.itemCount,
          itemBuilder: (context, index) => AnimatedBuilder(
            key: ValueKey('living_story_scroll_surface_$index'),
            animation: _pages,
            child: RepaintBoundary(
              child: Semantics(
                container: true,
                child: widget.itemBuilder(context, index),
              ),
            ),
            builder: (context, child) {
              final distance =
                  ((_pages.hasClients ? _pages.page : null) ??
                      _committed.toDouble()) -
                  index;
              final visible = (1 - distance.abs()).clamp(0.0, 1.0);
              // Living Story Scroll: only the incoming sheet reveals. The
              // outgoing reading surface stays sharp and completely opaque.
              // Both are already at identity before a commit changes roles.
              final entering = !quiet && index != _committed;
              final progress = (visible / .72).clamp(0.0, 1.0);
              final settle = progress * progress * (3 - 2 * progress);
              final depth = entering ? 1 - settle : 0.0;
              final opacity = entering
                  ? .92 + .08 * (visible / .38).clamp(0.0, 1.0)
                  : 1.0;
              // Travel belongs exclusively to PageController. No ticker or
              // interpolation chases the finger; these are paint transforms,
              // never layout changes or separate artwork/text transforms.
              return Transform.translate(
                key: ValueKey('vertical_flow_page_$index'),
                offset: Offset(0, -distance.sign * 14 * depth),
                child: Transform.scale(
                  key: ValueKey('vertical_flow_scale_$index'),
                  scale: 1 - .025 * depth,
                  child: CustomPaint(
                    painter: depth > 0
                        ? _PageElevation(depth, colors.shadow)
                        : null,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        Opacity(
                          key: ValueKey('vertical_flow_opacity_$index'),
                          // Alpha compositing is confined to the incoming
                          // sliver; at 38% visibility it becomes a no-op.
                          opacity: opacity,
                          child: child,
                        ),
                        if (!quiet && index == _reflectionPage)
                          Positioned.fill(
                            child: IgnorePointer(
                              child: RepaintBoundary(
                                child: CustomPaint(
                                  key: const ValueKey(
                                    'living_story_scroll_edge',
                                  ),
                                  painter: _PageEdgeReflection(
                                    _reflection,
                                    colors.secondary,
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.controller._state = null;
    _reflection.dispose();
    _pages.dispose();
    super.dispose();
  }
}

/// Three faint exterior strokes suggest elevation without a per-frame blur,
/// saveLayer, changing shadow kernel, perspective, or extra layout space.
class _PageElevation extends CustomPainter {
  final double depth;
  final Color color;
  const _PageElevation(this.depth, this.color);

  @override
  void paint(Canvas canvas, Size size) {
    for (var band = 3; band >= 1; band--) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          (Offset(0, 2) & size).inflate(band.toDouble()),
          const Radius.circular(18),
        ),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = color.withValues(alpha: depth * .035 / band),
      );
    }
  }

  @override
  bool shouldRepaint(_PageElevation oldDelegate) =>
      depth != oldDelegate.depth || color != oldDelegate.color;
}

/// Reflection lives only in the upper 3 dp border, never on page content.
/// Its own paint listener runs for one acknowledgment; page content/chrome
/// do not rebuild for the sweep. The active theme supplies the accent.
class _PageEdgeReflection extends CustomPainter {
  final Animation<double> progress;
  final Color color;
  _PageEdgeReflection(this.progress, this.color) : super(repaint: progress);

  @override
  void paint(Canvas canvas, Size size) {
    final t = progress.value;
    final strength = t < .28 ? t / .28 : (1 - t) / .72;
    if (strength <= 0 || size.width < 64) return;
    final width = (size.width * .32).clamp(56.0, 180.0);
    final center = size.width * (.36 + .28 * Curves.easeOut.transform(t));
    final left = center - width / 2;
    final right = center + width / 2;
    canvas.drawLine(
      Offset(left, 2),
      Offset(right, 2),
      Paint()
        ..strokeWidth = 1.4
        ..strokeCap = StrokeCap.round
        ..shader = LinearGradient(
          colors: [
            color.withValues(alpha: 0),
            color.withValues(alpha: .76 * strength),
            color.withValues(alpha: 0),
          ],
        ).createShader(Rect.fromLTRB(left, 1, right, 3)),
    );
  }

  @override
  bool shouldRepaint(_PageEdgeReflection oldDelegate) =>
      progress != oldDelegate.progress || color != oldDelegate.color;
}

class _SinglePagePhysics extends ScrollPhysics {
  final int Function() anchor;
  const _SinglePagePhysics({required this.anchor, super.parent});

  @override
  _SinglePagePhysics applyTo(ScrollPhysics? ancestor) =>
      _SinglePagePhysics(anchor: anchor, parent: buildParent(ancestor));

  double _min(ScrollMetrics p) => ((anchor() - 1) * p.viewportDimension).clamp(
    p.minScrollExtent,
    p.maxScrollExtent,
  );
  double _max(ScrollMetrics p) => ((anchor() + 1) * p.viewportDimension).clamp(
    p.minScrollExtent,
    p.maxScrollExtent,
  );

  @override
  double applyBoundaryConditions(ScrollMetrics position, double value) {
    return value - value.clamp(_min(position), _max(position));
  }

  @override
  Simulation? createBallisticSimulation(
    ScrollMetrics position,
    double velocity,
  ) {
    var page = position.pixels / position.viewportDimension;
    if (velocity.abs() > toleranceFor(position).velocity) {
      page += velocity.sign * .5;
    }
    final target = (page.round() * position.viewportDimension).clamp(
      _min(position),
      _max(position),
    );
    if ((target - position.pixels).abs() < .01) return null;
    return _SnapSimulation(position.pixels, target);
  }

  @override
  bool get allowImplicitScrolling => false;
}

/// A bounded, non-bouncing 300ms settle, independent of fling velocity.
class _SnapSimulation extends Simulation {
  final double start;
  final double end;
  _SnapSimulation(this.start, this.end);
  @override
  double x(double time) =>
      start +
      (end - start) *
          Curves.easeOutCubic.transform((time / .3).clamp(0.0, 1.0));
  @override
  double dx(double time) =>
      isDone(time) ? 0 : (x(time + .0001) - x(time)) / .0001;
  @override
  bool isDone(double time) => time >= .3;
}
