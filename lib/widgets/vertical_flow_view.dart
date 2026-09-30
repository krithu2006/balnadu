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

class _VerticalFlowViewState extends State<VerticalFlowView> {
  late final PageController _pages;
  late int _committed;
  double _endDrag = 0;
  double _proseEdgeDrag = 0;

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
      _pages.jumpToPage(_committed);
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
      _pages.animateToPage(
        target,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
      );
    }
  }

  bool _onScroll(ScrollNotification notification) {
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
        setState(() => _committed = index);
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
    final reduceMotion =
        MediaQuery.disableAnimationsOf(context) ||
        MediaQuery.accessibleNavigationOf(context);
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
            animation: _pages,
            child: Semantics(
              container: true,
              child: widget.itemBuilder(context, index),
            ),
            builder: (context, child) {
              final distance =
                  ((_pages.hasClients ? _pages.page : null) ??
                      _committed.toDouble()) -
                  index;
              final amount = reduceMotion
                  ? 0.0
                  : distance.abs().clamp(0.0, 1.0);
              final outgoing = index == _committed;
              // The PageView supplies the finger-driven travel. These local
              // transforms add a visible sheet depth without rebuilding the
              // reader chrome or running a blur on every drag frame.
              return Transform.translate(
                key: ValueKey('vertical_flow_page_$index'),
                offset: Offset(0, reduceMotion ? 0 : -distance * 18),
                child: Transform.scale(
                  key: ValueKey('vertical_flow_scale_$index'),
                  scale: 1 - amount * (outgoing ? .045 : .04),
                  child: Opacity(
                    key: ValueKey('vertical_flow_opacity_$index'),
                    opacity: 1 - amount * .40,
                    child: child,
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
    widget.controller._state = null;
    _pages.dispose();
    super.dispose();
  }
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
