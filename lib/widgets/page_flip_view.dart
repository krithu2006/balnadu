import 'dart:math' as math;

import 'package:flutter/material.dart';

/// External handle for triggering flips from outside [PageFlipView] (e.g. a
/// corner "Next" button that lives as a sibling, not a child).
class PageFlipViewController {
  PageFlipViewState? _state;

  void flipNext() => _state?._flipNext();
  void flipPrevious() => _state?._flipPrevious();
}

/// A book-style page view with a lightweight, perspective leaf turn.
///
/// The visible page rotates around its bound edge while the next page settles
/// beneath it. This deliberately stops at 90 degrees rather than pretending
/// to be a mesh curl: it gives a convincing book-like hinge while remaining a
/// small, transform-only animation that is comfortable on older phones.
class PageFlipView extends StatefulWidget {
  final List<Widget> pages;
  final PageFlipViewController? controller;
  final ValueChanged<int>? onPageChanged;
  final bool gesturesEnabled;

  /// Page to open on. Only read once, when the view is first created — later
  /// changes are ignored so a rebuild (e.g. a language toggle) doesn't yank
  /// the reader back.
  final int initialPage;

  /// Called when the user drags/flings forward past the very last page.
  final VoidCallback? onPastLastPage;

  const PageFlipView({
    super.key,
    required this.pages,
    this.controller,
    this.onPageChanged,
    this.onPastLastPage,
    this.initialPage = 0,
    this.gesturesEnabled = true,
  });

  @override
  State<PageFlipView> createState() => PageFlipViewState();
}

class PageFlipViewState extends State<PageFlipView>
    with SingleTickerProviderStateMixin {
  static const _turnDuration = Duration(milliseconds: 360);
  static const _turnCurve = Curves.easeInOutCubic;

  late final AnimationController _controller;
  int _currentIndex = 0;
  int _direction = 0; // -1 back, 0 idle, 1 forward
  double _dragExtent = 0;
  bool _isDragging = false;

  /// A forward drag that can't commit — either past the last page, or held
  /// at a chapter boundary. Tracked so the drag doesn't animate anywhere and
  /// the matching callback fires once, on release.
  bool _isRefusedForwardDrag = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: _turnDuration);
    widget.controller?._state = this;
    _currentIndex = widget.initialPage.clamp(0, widget.pages.length - 1);
  }

  @override
  void didUpdateWidget(covariant PageFlipView oldWidget) {
    super.didUpdateWidget(oldWidget);
    widget.controller?._state = this;
    if (_currentIndex >= widget.pages.length) {
      _currentIndex = widget.pages.length - 1;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  bool get _isLast => _currentIndex == widget.pages.length - 1;
  bool get _isFirst => _currentIndex == 0;

  void _flipNext() {
    if (_controller.isAnimating) return;
    if (_isLast) {
      widget.onPastLastPage?.call();
      return;
    }
    setState(() {
      _direction = 1;
      _isDragging = false;
    });
    _controller.forward(from: 0).whenComplete(_commit);
  }

  void _flipPrevious() {
    if (_controller.isAnimating || _isFirst) return;
    setState(() {
      _direction = -1;
      _isDragging = false;
    });
    _controller.forward(from: 0).whenComplete(_commit);
  }

  void _commit() {
    if (!mounted) return;
    setState(() {
      _currentIndex += _direction;
      _direction = 0;
      _controller.value = 0;
    });
    widget.onPageChanged?.call(_currentIndex);
  }

  void _onDragStart(DragStartDetails details) {
    if (_controller.isAnimating) return;
    _dragExtent = 0;
    _direction = 0;
    _isRefusedForwardDrag = false;
    _isDragging = true;
  }

  void _onDragUpdate(DragUpdateDetails details, double width) {
    if (_controller.isAnimating || width <= 0) return;
    _dragExtent += details.primaryDelta ?? 0;

    if (_direction == 0 && _dragExtent.abs() > 4) {
      if (_dragExtent < 0) {
        if (_isLast) {
          _isRefusedForwardDrag = true;
          return;
        }
        _direction = 1;
      } else {
        if (_isFirst) return;
        _direction = -1;
      }
    }
    if (_isRefusedForwardDrag || _direction == 0) return;

    final progress = (_direction == 1 ? -_dragExtent : _dragExtent) / width;
    setState(() => _controller.value = progress.clamp(0.0, 1.0));
  }

  void _onDragEnd(DragEndDetails details) {
    _isDragging = false;
    if (_isRefusedForwardDrag) {
      final passedThreshold = _dragExtent.abs() > 60;
      _isRefusedForwardDrag = false;
      _dragExtent = 0;
      // Only set when the drag started on the last page, so a committed
      // one means the reader dragged past the end of the book.
      if (passedThreshold) widget.onPastLastPage?.call();
      return;
    }
    if (_direction == 0) {
      _dragExtent = 0;
      return;
    }
    final fling = details.velocity.pixelsPerSecond.dx;
    final shouldCommit =
        _controller.value > 0.4 ||
        (_direction == 1 && fling < -600) ||
        (_direction == -1 && fling > 600);

    if (shouldCommit) {
      _controller
          .animateTo(1, duration: _turnDuration, curve: _turnCurve)
          .whenComplete(_commit);
    } else {
      _controller
          .animateBack(
            0,
            duration: const Duration(milliseconds: 260),
            curve: _turnCurve,
          )
          .whenComplete(() {
            if (mounted) setState(() => _direction = 0);
          });
    }
    _dragExtent = 0;
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onHorizontalDragStart: widget.gesturesEnabled ? _onDragStart : null,
          onHorizontalDragUpdate: widget.gesturesEnabled
              ? (d) => _onDragUpdate(d, width)
              : null,
          onHorizontalDragEnd: widget.gesturesEnabled ? _onDragEnd : null,
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, _) => _buildStack(width),
          ),
        );
      },
    );
  }

  Widget _buildStack(double width) {
    // Ease the animated turn; while a finger is down, track it linearly so the
    // page stays glued to the drag.
    final raw = _controller.value.clamp(0.0, 1.0);
    final t = _isDragging ? raw : _turnCurve.transform(raw);
    final turning = _direction != 0;

    // Every page is wrapped in the same widget type and keyed by its own
    // index, so when the turn commits and the incoming page becomes the
    // current one, its element (and its already-decoded illustration) is
    // reused instead of being torn down and rebuilt — otherwise the artwork
    // blanks out for a frame on every page turn.
    return Stack(
      fit: StackFit.expand,
      children: [
        if (turning)
          _IncomingPage(
            key: ValueKey('page_${_currentIndex + _direction}'),
            progress: t,
            direction: _direction,
            width: width,
            child: widget.pages[_currentIndex + _direction],
          ),
        _PerspectiveLeaf(
          key: ValueKey('page_$_currentIndex'),
          progress: turning ? t : 0,
          direction: turning ? _direction : 1,
          child: widget.pages[_currentIndex],
        ),
      ],
    );
  }
}

/// The page revealed under the turning leaf. Its tiny settle motion makes the
/// transition feel physical without adding a second expensive animation.
class _IncomingPage extends StatelessWidget {
  final Widget child;
  final double progress;
  final int direction;
  final double width;

  const _IncomingPage({
    super.key,
    required this.child,
    required this.progress,
    required this.direction,
    required this.width,
  });

  @override
  Widget build(BuildContext context) {
    return Transform.translate(
      offset: Offset(direction * width * .025 * (1 - progress), 0),
      child: Transform.scale(
        scale: .985 + (.015 * progress),
        child: Opacity(opacity: .5 + (.5 * progress), child: child),
      ),
    );
  }
}

/// The outgoing paper leaf. The only per-frame work is a matrix transform,
/// an opacity change, and one simple directional gradient for the fold shade.
class _PerspectiveLeaf extends StatelessWidget {
  final Widget child;
  final double progress;
  final int direction;

  const _PerspectiveLeaf({
    super.key,
    required this.child,
    required this.progress,
    required this.direction,
  });

  @override
  Widget build(BuildContext context) {
    final clockwise = direction == 1;
    final matrix = Matrix4.identity()
      ..setEntry(3, 2, .00115)
      ..rotateY((clockwise ? -1 : 1) * math.pi * .5 * progress);
    final shade = (.34 * progress).clamp(0.0, .34);

    return Transform(
      key: const ValueKey('page_turn_leaf'),
      alignment: clockwise ? Alignment.centerLeft : Alignment.centerRight,
      transform: matrix,
      child: Opacity(
        opacity: (1 - (.82 * progress)).clamp(.0, 1.0),
        child: DecoratedBox(
          decoration: BoxDecoration(
            boxShadow: progress == 0
                ? null
                : [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: .20 * progress),
                      blurRadius: 16,
                      offset: Offset(clockwise ? -7 : 7, 0),
                    ),
                  ],
          ),
          child: Stack(
            fit: StackFit.expand,
            children: [
              child,
              IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: clockwise
                          ? Alignment.centerRight
                          : Alignment.centerLeft,
                      end: clockwise
                          ? Alignment.centerLeft
                          : Alignment.centerRight,
                      colors: [
                        Colors.black.withValues(alpha: shade),
                        Colors.transparent,
                      ],
                      stops: const [.0, .72],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
