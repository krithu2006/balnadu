import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/rendering.dart';

class PageFlipViewController {
  PageFlipViewState? _state;

  void flipNext() => _state?._turn(1);
  void flipPrevious() => _state?._turn(-1);
}

/// A finger-controlled paper curl. Live widgets remain mounted during a turn
/// and resume painting/interaction afterwards. Only the two turning surfaces
/// are captured, once per turn, including the current scroll/highlight state.
class PageFlipView extends StatefulWidget {
  final List<Widget> pages;
  final PageFlipViewController? controller;
  final ValueChanged<int>? onPageChanged;
  final bool gesturesEnabled;
  final Color? paperColor;

  /// Transparent, tightly fitted comic sheet with an opaque paper reverse.
  /// The default retains the Story Reader's full-surface curl.
  final bool comicSheet;

  /// Blocks controller navigation as well as gestures (for zoom/pan mode).
  final bool turnsEnabled;
  final int initialPage;

  /// Optional externally committed page index. When supplied, state restores
  /// and parent updates stay aligned with the page geometry selected by the
  /// caller, while an in-progress curl remains owned by this view.
  final int? currentPage;
  final VoidCallback? onPastLastPage;

  const PageFlipView({
    super.key,
    required this.pages,
    this.controller,
    this.onPageChanged,
    this.onPastLastPage,
    this.initialPage = 0,
    this.gesturesEnabled = true,
    this.paperColor,
    this.comicSheet = false,
    this.turnsEnabled = true,
    this.currentPage,
  }) : assert(pages.length > 0);

  @override
  State<PageFlipView> createState() => PageFlipViewState();
}

class PageFlipViewState extends State<PageFlipView>
    with SingleTickerProviderStateMixin {
  static final Map<String, Future<ui.FragmentProgram>> _programs = {};
  static final Map<String, ui.FragmentProgram> _cachedPrograms = {};
  late final AnimationController _motion = AnimationController.unbounded(
    vsync: this,
  );
  final Map<int, GlobalKey> _pageKeys = {};
  ui.FragmentProgram? _program;
  ui.FragmentShader? _shader;
  ui.Image? _leaf;
  ui.Image? _under;
  late int _index;
  int _direction = 0;
  int _generation = 0;
  int _settleGeneration = 0;
  bool _dragging = false;
  bool _pastLastDrag = false;
  bool _programFailed = false;
  bool _captureFailed = false;
  Timer? _comicSettleGuard;
  double _extent = 0;
  double _width = 1;
  Size? _size;

  @override
  void initState() {
    super.initState();
    _index = (widget.currentPage ?? widget.initialPage).clamp(
      0,
      widget.pages.length - 1,
    );
    widget.controller?._state = this;
    _loadProgram();
  }

  Future<void> _loadProgram() async {
    try {
      final asset = widget.comicSheet
          ? 'shaders/comic_page_curl.frag'
          : 'shaders/page_curl.frag';
      final program =
          _cachedPrograms[asset] ??
          await (_programs[asset] ??= ui.FragmentProgram.fromAsset(asset));
      _cachedPrograms[asset] = program;
      if (!mounted) return;
      _program = program;
      if (_direction != 0) _captureAfterPaint();
    } catch (error) {
      // A failed renderer must never strand reading/progress navigation.
      // The same gesture uses a simple clipped reveal on unsupported devices.
      debugPrint('Page curl unavailable; using page reveal: $error');
      if (mounted) setState(() => _programFailed = true);
    }
  }

  @override
  void didUpdateWidget(covariant PageFlipView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller?._state = null;
      widget.controller?._state = this;
    }
    final requestedPage = widget.currentPage;
    if (requestedPage != null && requestedPage != oldWidget.currentPage) {
      final nextIndex = requestedPage.clamp(0, widget.pages.length - 1);
      if (nextIndex != _index) {
        _cancelTurn();
        _index = nextIndex;
        _pageKeys.clear();
      }
    }
    if (!identical(oldWidget.pages, widget.pages) ||
        oldWidget.paperColor != widget.paperColor ||
        oldWidget.gesturesEnabled != widget.gesturesEnabled ||
        oldWidget.turnsEnabled != widget.turnsEnabled) {
      _cancelTurn();
    }
    _index = _index.clamp(0, widget.pages.length - 1);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // A locale, theme, or text-scale change invalidates captured pixels.
    _cancelTurn();
  }

  void _releaseImages() {
    _shader?.dispose();
    _shader = null;
    _leaf?.dispose();
    _under?.dispose();
    _leaf = null;
    _under = null;
  }

  void _cancelTurn() {
    _comicSettleGuard?.cancel();
    _comicSettleGuard = null;
    ++_generation;
    ++_settleGeneration;
    _motion.stop();
    _direction = 0;
    _dragging = false;
    _pastLastDrag = false;
    if (widget.comicSheet) _extent = 0;
    _captureFailed = false;
    _releaseImages();
  }

  @override
  void dispose() {
    if (widget.controller?._state == this) widget.controller?._state = null;
    _cancelTurn();
    _motion.dispose();
    super.dispose();
  }

  bool _begin(int direction) {
    if (_direction != 0) return true;
    if (_index + direction < 0 || _index + direction >= widget.pages.length) {
      return false;
    }
    setState(() {
      _direction = direction;
      _motion.value = 0;
    });
    _captureAfterPaint();
    return true;
  }

  void _captureAfterPaint() {
    if (_reducedMotion) return;
    final generation = _generation;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted ||
          generation != _generation ||
          _direction == 0 ||
          _program == null ||
          _shader != null) {
        return;
      }
      try {
        final current =
            _pageKeys[_index]!.currentContext!.findRenderObject()
                as RenderRepaintBoundary;
        final next =
            _pageKeys[_index + _direction]!.currentContext!.findRenderObject()
                as RenderRepaintBoundary;
        // Two surfaces, at most 1.5 million pixels each (~12 MB total RGBA).
        // toImageSync queues raster work without an asynchronous GPU readback.
        final ratio = math.min(
          2.0,
          math.min(
            MediaQuery.devicePixelRatioOf(context),
            math.sqrt(1500000 / (current.size.width * current.size.height)),
          ),
        );
        final first = current.toImageSync(pixelRatio: ratio);
        _leaf =
            first; // Own immediately, including if the second capture fails.
        final second = next.toImageSync(pixelRatio: ratio);
        if (_direction == 1) {
          _under = second;
        } else {
          _leaf = second;
          _under = first;
        }
        setState(() => _shader = _program!.fragmentShader());
      } catch (error) {
        _releaseImages();
        setState(() => _captureFailed = true);
        debugPrint('Page capture unavailable; using page reveal: $error');
      }
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  void _turn(int direction) {
    if (!widget.turnsEnabled || _direction != 0) return;
    if (_index + direction == widget.pages.length) {
      widget.onPastLastPage?.call();
      return;
    }
    if (_begin(direction)) _settle(1, .5);
  }

  void _catchPage(PointerDownEvent event) {
    _comicSettleGuard?.cancel();
    _comicSettleGuard = null;
    ++_settleGeneration;
    _motion.stop();
    _motion.value = _motion.value.clamp(0.0, 1.0);
    _extent = 0;
    _pastLastDrag = false;
    _dragging = false;
  }

  void _drag(DragUpdateDetails details) {
    final dx = details.primaryDelta ?? 0;
    _extent += dx;
    if (_direction == 0) {
      if (_extent.abs() < 4) return;
      final direction = _extent < 0 ? 1 : -1;
      _pastLastDrag = direction == 1 && _index == widget.pages.length - 1;
      if (!_begin(direction)) return;
    }
    _motion.value = (_motion.value - _direction * dx / _width).clamp(0.0, 1.0);
  }

  void _release(double pixelsPerSecond) {
    _dragging = false;
    if (_pastLastDrag) {
      _pastLastDrag = false;
      if (_extent < -60) widget.onPastLastPage?.call();
      _extent = 0;
      return;
    }
    if (_direction == 0) {
      if (widget.comicSheet) _extent = 0;
      return;
    }
    final velocity = -_direction * pixelsPerSecond / _width;
    _settle(_motion.value + velocity * .16 > .48 ? 1 : 0, velocity);
  }

  bool get _reducedMotion =>
      MediaQuery.disableAnimationsOf(context) ||
      MediaQuery.accessibleNavigationOf(context);

  Future<void> _settle(double target, double velocity) async {
    final generation = ++_settleGeneration;
    if (_reducedMotion) {
      _finish(target);
      return;
    }
    // A canceled/muted ticker must not leave a captured comic backside on
    // screen indefinitely. Normal spring turns finish well before this guard.
    if (widget.comicSheet) {
      _comicSettleGuard?.cancel();
      _comicSettleGuard = Timer(const Duration(seconds: 2), () {
        if (mounted && generation == _settleGeneration && _direction != 0) {
          _finish(target);
        }
      });
    }
    try {
      await _motion
          .animateWith(
            SpringSimulation(
              SpringDescription(
                mass: 1,
                stiffness: 240,
                damping: 2 * math.sqrt(240),
              ),
              _motion.value,
              target,
              velocity.clamp(-5.0, 5.0),
              tolerance: const Tolerance(distance: .001, velocity: .01),
            ),
          )
          .orCancel;
      if (mounted && generation == _settleGeneration) _finish(target);
    } on TickerCanceled {
      // A finger, content update, or disposal invalidated this completion.
    }
  }

  void _finish(double target) {
    final next = _index + (target == 1 ? _direction : 0);
    final changed = next != _index;
    setState(() {
      _index = next;
      _cancelTurn();
      _pageKeys.removeWhere((index, _) => index != _index);
    });
    // Reader progress is saved once, only after commit.
    if (changed) widget.onPageChanged?.call(_index);
  }

  @override
  Widget build(BuildContext context) {
    final paper = widget.paperColor ?? Theme.of(context).colorScheme.surface;
    final reducedMotion = _reducedMotion;
    return LayoutBuilder(
      builder: (context, constraints) {
        if (_size != constraints.biggest) {
          _cancelTurn();
          _size = constraints.biggest;
        }
        _width = math.max(1, constraints.maxWidth);
        return Listener(
          onPointerDown: (widget.gesturesEnabled && widget.turnsEnabled)
              ? _catchPage
              : null,
          onPointerUp: (widget.gesturesEnabled && widget.turnsEnabled)
              ? (_) {
                  if (!_dragging && _direction != 0 && !_motion.isAnimating) {
                    _release(0);
                  }
                }
              : null,
          onPointerCancel: (widget.gesturesEnabled && widget.turnsEnabled)
              ? (_) {
                  if (!_dragging && _direction != 0) _release(0);
                }
              : null,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onHorizontalDragStart:
                (widget.gesturesEnabled && widget.turnsEnabled)
                ? (_) => _dragging = true
                : null,
            onHorizontalDragUpdate:
                (widget.gesturesEnabled && widget.turnsEnabled) ? _drag : null,
            onHorizontalDragEnd: (widget.gesturesEnabled && widget.turnsEnabled)
                ? (d) => _release(d.velocity.pixelsPerSecond.dx)
                : null,
            onHorizontalDragCancel:
                (widget.gesturesEnabled && widget.turnsEnabled)
                ? () {
                    _pastLastDrag = false;
                    _release(0);
                  }
                : null,
            child: AnimatedBuilder(
              animation: _motion,
              builder: (context, _) {
                final p = _motion.value.clamp(0.0, 1.0);
                final turning = _direction != 0;
                final hasCurl = turning && _shader != null && !reducedMotion;
                final reveal =
                    turning &&
                    (_programFailed || _captureFailed) &&
                    !reducedMotion;
                // Paint both full surfaces before capture, including a backward
                // turn at zero progress. An empty clip would skip painting it.
                final order = !turning
                    ? [_index]
                    : reveal && _direction == -1
                    ? [_index, _index - 1]
                    : [_index + _direction, _index];
                return ClipRect(
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      for (final index in order)
                        ClipRect(
                          key: ValueKey(index),
                          clipper: reveal && index == order.last
                              ? _PageReveal(_direction == 1 ? 1 - p : p)
                              : null,
                          child: ExcludeSemantics(
                            excluding: index != _index,
                            child: IgnorePointer(
                              ignoring: turning || index != _index,
                              child: Opacity(
                                opacity: widget.comicSheet && hasCurl ? 0 : 1,
                                child: RepaintBoundary(
                                  key: _pageKeys.putIfAbsent(
                                    index,
                                    GlobalKey.new,
                                  ),
                                  child: ColoredBox(
                                    color: widget.comicSheet
                                        ? Colors.transparent
                                        : paper,
                                    child: widget.pages[index],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      if (hasCurl)
                        Positioned.fill(
                          child: IgnorePointer(
                            child: CustomPaint(
                              key: const ValueKey('page_turn_curl'),
                              painter: _CurlPainter(
                                _shader!,
                                _leaf!,
                                _under!,
                                _direction == 1 ? p : 1 - p,
                                paper,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                );
              },
            ),
          ),
        );
      },
    );
  }
}

class _PageReveal extends CustomClipper<Rect> {
  final double fraction;
  _PageReveal(this.fraction);
  @override
  Rect getClip(Size size) =>
      Rect.fromLTWH(0, 0, size.width * fraction, size.height);
  @override
  bool shouldReclip(_PageReveal oldClipper) => fraction != oldClipper.fraction;
}

class _CurlPainter extends CustomPainter {
  final ui.FragmentShader shader;
  final ui.Image leaf;
  final ui.Image under;
  final double progress;
  final Color paper;
  _CurlPainter(this.shader, this.leaf, this.under, this.progress, this.paper);
  @override
  void paint(Canvas canvas, Size size) {
    shader
      ..setFloat(0, size.width)
      ..setFloat(1, size.height)
      ..setFloat(2, progress)
      ..setFloat(3, paper.r)
      ..setFloat(4, paper.g)
      ..setFloat(5, paper.b)
      ..setImageSampler(0, leaf)
      ..setImageSampler(1, under);
    canvas.drawRect(Offset.zero & size, Paint()..shader = shader);
  }

  @override
  bool shouldRepaint(_CurlPainter oldDelegate) => true;
}
