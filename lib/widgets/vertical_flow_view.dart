import 'package:flutter/material.dart';

import 'manuscript_page_view.dart';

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

class _VerticalFlowViewState extends State<VerticalFlowView> {
  late final PageController _pages;
  late int _committed;
  double? _suspendedPage;
  double _endDrag = 0;
  double _proseEdgeDrag = 0;

  bool get _reduced =>
      MediaQuery.disableAnimationsOf(context) ||
      MediaQuery.accessibleNavigationOf(context);

  @override
  void initState() {
    super.initState();
    _committed = widget.currentPage;
    _pages = PageController(initialPage: _committed);
    widget.controller._state = this;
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
      _pages.jumpToPage(_committed);
    }
    if (!widget.turnsEnabled) {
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
          duration: const Duration(milliseconds: 500),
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
        });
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
        child: LayoutBuilder(
          builder: (context, constraints) {
            // At short heights the initial lift must not delay the first visible
            // edge. Ramp it in with the first finger movement, then release it
            // as the sheet settles; the page still moves on every scroll tick.
            final entranceLift = (constraints.maxHeight * .06).clamp(0.0, 48.0);
            return ManuscriptPageView(
              key: const ValueKey('vertical_flow_viewport'),
              controller: _pages,
              anchor: _committed,
              layered: !quiet,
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
                  final page =
                      (_pages.hasClients ? _pages.page : null) ??
                      _committed.toDouble();
                  final travel = page - _committed;
                  final progress = travel.abs().clamp(0.0, 1.0);
                  final moving = !quiet && progress > 0 && progress < 1;
                  final entering = index != _committed;
                  final settle = progress * progress * (3 - 2 * progress);
                  final depth = moving ? (entering ? 1 - settle : settle) : 0.0;
                  // The sliver keeps the outgoing sheet beneath the incoming
                  // sheet. These transforms belong to the entire cached surface,
                  // including its artwork, captions and nested prose scroller.
                  // No animation controller chases the finger.
                  return Transform.translate(
                    key: ValueKey('vertical_flow_page_$index'),
                    offset: !moving
                        ? Offset.zero
                        : Offset(
                            0,
                            entering
                                ? travel.sign *
                                      entranceLift *
                                      (1 - progress) *
                                      (progress / .12).clamp(0.0, 1.0)
                                : -travel.sign * 10 * settle,
                          ),
                    child: Transform.scale(
                      key: ValueKey('vertical_flow_scale_$index'),
                      scale: 1 - (entering ? .07 : .025) * depth,
                      alignment: entering && moving
                          ? (travel > 0
                                ? Alignment.topCenter
                                : Alignment.bottomCenter)
                          : Alignment.center,
                      child: CustomPaint(
                        painter: moving && entering
                            ? _PageElevation(1 - progress, colors.shadow)
                            : null,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(14 * depth),
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              Opacity(
                                key: ValueKey('vertical_flow_opacity_$index'),
                                opacity: 1,
                                child: child,
                              ),
                              if (moving && !entering)
                                Positioned.fill(
                                  child: IgnorePointer(
                                    child: ColoredBox(
                                      color: colors.shadow.withValues(
                                        alpha: .035 * settle,
                                      ),
                                    ),
                                  ),
                                ),
                              if (moving && entering && widget.turnsEnabled)
                                Positioned.fill(
                                  child: IgnorePointer(
                                    child: CustomPaint(
                                      key: const ValueKey(
                                        'living_story_scroll_edge',
                                      ),
                                      painter: _PageEdgeReflection(
                                        progress,
                                        colors.secondary,
                                        travel.sign,
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            );
          },
        ),
      ),
    );
  }

  @override
  void dispose() {
    widget.controller._state = null;
    _pages.dispose();
    super.dispose();
  }
}

/// Graduated exterior strokes give the raised sheet a soft, bounded shadow.
/// No blur kernel, texture capture, saveLayer or extra layout is involved.
class _PageElevation extends CustomPainter {
  final double depth;
  final Color color;
  const _PageElevation(this.depth, this.color);

  @override
  void paint(Canvas canvas, Size size) {
    for (var band = 6; band >= 1; band--) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          (Offset(0, -2) & size).inflate(band * 1.5),
          const Radius.circular(14),
        ),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..color = color.withValues(alpha: depth * .16 / band),
      );
    }
  }

  @override
  bool shouldRepaint(_PageElevation oldDelegate) =>
      depth != oldDelegate.depth || color != oldDelegate.color;
}

/// A scroll-linked reflection travels along the leading paper edge. It is
/// visible during entrance in either direction, and absent at rest.
class _PageEdgeReflection extends CustomPainter {
  final double progress;
  final Color color;
  final double direction;
  const _PageEdgeReflection(this.progress, this.color, this.direction);

  @override
  void paint(Canvas canvas, Size size) {
    final t = progress;
    final strength =
        (t / .12).clamp(0.0, 1.0) * ((1 - t) / .25).clamp(0.0, 1.0);
    if (strength <= 0 || size.width < 64) return;
    final width = size.width * .48;
    final center = size.width * (.24 + .52 * t);
    final left = center - width / 2;
    final right = center + width / 2;
    final y = direction > 0 ? 1.5 : size.height - 1.5;
    canvas.drawLine(
      Offset(14, y),
      Offset(size.width - 14, y),
      Paint()
        ..strokeWidth = .8
        ..color = color.withValues(alpha: .38 * strength),
    );
    canvas.drawLine(
      Offset(left, y),
      Offset(right, y),
      Paint()
        ..strokeWidth = 1.8
        ..strokeCap = StrokeCap.round
        ..shader = LinearGradient(
          colors: [
            color.withValues(alpha: 0),
            color.withValues(alpha: .98 * strength),
            color.withValues(alpha: 0),
          ],
        ).createShader(Rect.fromLTRB(left, y - 1, right, y + 1)),
    );
  }

  @override
  bool shouldRepaint(_PageEdgeReflection oldDelegate) =>
      progress != oldDelegate.progress ||
      color != oldDelegate.color ||
      direction != oldDelegate.direction;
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
