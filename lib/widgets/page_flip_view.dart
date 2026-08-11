import 'package:flutter/material.dart';

/// External handle for triggering flips from outside [PageFlipView] (e.g. a
/// corner "Next" button that lives as a sibling, not a child).
class PageFlipViewController {
  PageFlipViewState? _state;

  void flipNext() => _state?._flipNext();
  void flipPrevious() => _state?._flipPrevious();
}

/// A book-style page view with an Apple-Books-like turn: the incoming page
/// slides over the outgoing one, casting a soft shadow from its leading edge,
/// while the outgoing page recedes (scales down, drifts, tilts a couple of
/// degrees). No 3D hinge — a real curl needs a fragment shader to look right,
/// and a half-faked one reads as a swinging door, so this aims for smooth and
/// pleasant instead.
class PageFlipView extends StatefulWidget {
  final List<Widget> pages;
  final PageFlipViewController? controller;
  final ValueChanged<int>? onPageChanged;

  /// Page to open on. Only read once, when the view is first created — later
  /// changes are ignored so a rebuild (e.g. a language toggle) doesn't yank
  /// the reader back.
  final int initialPage;

  /// Called when the user drags/flings forward past the very last page.
  final VoidCallback? onPastLastPage;

  /// Optional gate on forward turns. When it returns false for the current
  /// page, the turn is refused and [onForwardBlocked] fires instead — used
  /// to interrupt at a chapter boundary. Applies to the buttons and to
  /// drags alike, so there's no way to swipe past the interruption.
  final bool Function(int currentIndex)? canFlipForwardFrom;
  final ValueChanged<int>? onForwardBlocked;

  const PageFlipView({
    super.key,
    required this.pages,
    this.controller,
    this.onPageChanged,
    this.onPastLastPage,
    this.initialPage = 0,
    this.canFlipForwardFrom,
    this.onForwardBlocked,
  });

  @override
  State<PageFlipView> createState() => PageFlipViewState();
}

class PageFlipViewState extends State<PageFlipView>
    with SingleTickerProviderStateMixin {
  static const _turnDuration = Duration(milliseconds: 400);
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

  bool get _canFlipForward =>
      widget.canFlipForwardFrom?.call(_currentIndex) ?? true;

  /// Runs whatever should happen instead of a forward turn. The gate is
  /// checked before the end-of-book case so the last chapter still gets its
  /// interruption before the quiz.
  void _refuseForward() {
    if (!_canFlipForward) {
      widget.onForwardBlocked?.call(_currentIndex);
    } else if (_isLast) {
      widget.onPastLastPage?.call();
    }
  }

  void _flipNext() {
    if (_controller.isAnimating) return;
    if (!_canFlipForward || _isLast) {
      _refuseForward();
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
        if (!_canFlipForward || _isLast) {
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
      if (passedThreshold) _refuseForward();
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
          onHorizontalDragStart: _onDragStart,
          onHorizontalDragUpdate: (d) => _onDragUpdate(d, width),
          onHorizontalDragEnd: _onDragEnd,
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
        _TurningPage(
          key: ValueKey('page_$_currentIndex'),
          progress: turning ? t : 0,
          direction: turning ? _direction : 1,
          width: width,
          isIncoming: false,
          child: widget.pages[_currentIndex],
        ),
        if (turning)
          _TurningPage(
            key: ValueKey('page_${_currentIndex + _direction}'),
            progress: t,
            direction: _direction,
            width: width,
            isIncoming: true,
            child: widget.pages[_currentIndex + _direction],
          ),
      ],
    );
  }
}

/// One page during a turn. [isIncoming] picks between the two roles:
/// sliding in over the top, or receding underneath.
class _TurningPage extends StatelessWidget {
  final Widget child;
  final double progress;
  final int direction;
  final double width;
  final bool isIncoming;

  const _TurningPage({
    super.key,
    required this.child,
    required this.progress,
    required this.direction,
    required this.width,
    required this.isIncoming,
  });

  @override
  Widget build(BuildContext context) {
    if (isIncoming) {
      final remaining = 1.0 - progress;
      // Shadow falls from the edge leading the motion, fading as it settles.
      return Transform.translate(
        offset: Offset(direction * width * remaining, 0),
        child: Transform.rotate(
          angle: direction * 0.03 * remaining, // settles to 0
          child: Transform.scale(
            scale: 0.96 + 0.04 * progress,
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(22),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(
                      alpha: (0.38 * remaining).clamp(0.0, 0.38),
                    ),
                    blurRadius: 26,
                    spreadRadius: 1,
                    offset: Offset(-direction * 12, 0),
                  ),
                ],
              ),
              child: child,
            ),
          ),
        ),
      );
    }

    // Receding: drifts opposite the turn, shrinks slightly, tilts ~2°.
    return Transform.translate(
      offset: Offset(-direction * width * 0.22 * progress, 0),
      child: Transform.rotate(
        angle: -direction * 0.035 * progress,
        child: Transform.scale(
          scale: 1.0 - 0.07 * progress,
          child: Opacity(
            opacity: (1.0 - 0.25 * progress).clamp(0.0, 1.0),
            child: child,
          ),
        ),
      ),
    );
  }
}
