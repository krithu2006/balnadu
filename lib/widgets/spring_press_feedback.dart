import 'glass_gesture.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/scheduler.dart';

/// Visual-only, pointer-down spring feedback around an existing control.
///
/// The child remains responsible for activation, focus, semantics, and its
/// disabled/loading behavior. [enabled] and [loading] only suppress this effect;
/// they never enable, disable, or invoke the child. Layout and logical hit-test
/// bounds stay unchanged, including during compression.
///
/// Prefer [SpringPressFeedback.builder] with Material controls: attach the
/// supplied [WidgetStatesController] to the child's `statesController` so native
/// gesture-arena cancellation also releases the effect. Do not add another tap
/// recognizer or wrap a control that already has scale feedback.
class SpringPressFeedback extends StatefulWidget {
  const SpringPressFeedback({
    super.key,
    required Widget this.child,
    this.enabled = true,
    this.loading = false,
    this.compressionScale = pressedScale,
  }) : assert(compressionScale > 0 && compressionScale <= 1),
       builder = null;

  const SpringPressFeedback.builder({
    super.key,
    required Widget Function(BuildContext, WidgetStatesController) this.builder,
    this.enabled = true,
    this.loading = false,
    this.compressionScale = pressedScale,
  }) : assert(compressionScale > 0 && compressionScale <= 1),
       child = null;

  final Widget? child;
  final Widget Function(BuildContext, WidgetStatesController)? builder;
  final bool enabled;
  final bool loading;

  /// Resting hit bounds remain fixed; navigation can opt into a .96 press.
  final double compressionScale;

  /// Let the rim follow this control's existing spring without another ticker.
  static Animation<double>? animationOf(BuildContext context) {
    // The builder can run on this element or below it.
    if (context is StatefulElement &&
        context.state is _SpringPressFeedbackState) {
      return (context.state as _SpringPressFeedbackState)._compression;
    }
    return context
        .findAncestorStateOfType<_SpringPressFeedbackState>()
        ?._compression;
  }

  static ValueNotifier<Alignment>? contactOf(BuildContext context) {
    if (context is StatefulElement &&
        context.state is _SpringPressFeedbackState) {
      return (context.state as _SpringPressFeedbackState)._spot;
    }
    return context.findAncestorStateOfType<_SpringPressFeedbackState>()?._spot;
  }

  static const double pressedScale = .97;
  static final SpringDescription pressSpring =
      SpringDescription.withDampingRatio(mass: 1, stiffness: 900, ratio: 1);
  static final SpringDescription releaseSpring =
      SpringDescription.withDampingRatio(mass: 1, stiffness: 500, ratio: .78);

  @override
  State<SpringPressFeedback> createState() => _SpringPressFeedbackState();
}

class _SpringPressFeedbackState extends State<SpringPressFeedback>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  late final AnimationController _compression = AnimationController.unbounded(
    vsync: this,
  );
  final WidgetStatesController _states = WidgetStatesController();
  int? _pointer;
  late final _motion = GlassGesture(this);
  ValueNotifier<Alignment> get _spot => _motion.contact;
  double _slop = kTouchSlop;
  bool _held = false;
  bool _nativePressed = false;
  bool _nativeUpdatePending = false;
  bool _reduceMotion = false;
  bool _tickersEnabled = true;

  bool get _canAnimate =>
      widget.enabled && !widget.loading && !_reduceMotion && _tickersEnabled;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _states.addListener(_nativeStateChanged);
  }

  void _nativeStateChanged() {
    final pressed = _states.value.contains(WidgetState.pressed);
    final released = _nativePressed && !pressed && _pointer != null;
    _nativePressed = pressed;
    if (!_states.value.contains(WidgetState.disabled) && !released) return;
    // InkWell may publish disabled/pressed changes in didUpdateWidget. Do not
    // notify our ancestor AnimatedBuilder while that descendant is building.
    if (SchedulerBinding.instance.schedulerPhase ==
        SchedulerPhase.persistentCallbacks) {
      if (_nativeUpdatePending) return;
      _nativeUpdatePending = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _nativeUpdatePending = false;
        if (mounted) _applyNativeRelease();
      });
    } else {
      _applyNativeRelease();
    }
  }

  void _applyNativeRelease() {
    if (_states.value.contains(WidgetState.disabled)) {
      _reset();
    } else if (!_states.value.contains(WidgetState.pressed) &&
        _pointer != null) {
      // Keyboard activation is owned by the child; only release a real pointer.
      _release();
    }
  }

  void _retarget(bool held) {
    if (!mounted) return;
    // Pointer-down and native highlight must not restart the same target.
    if (_held == held) return;
    _held = held;
    final value = _compression.value;
    final velocity =
        _compression.velocity -
        (held ? 0 : (_motion.releaseVelocity.distance / 240).clamp(0, 4));
    _compression.animateWith(
      SpringSimulation(
        held
            ? SpringPressFeedback.pressSpring
            : SpringPressFeedback.releaseSpring,
        value,
        held ? 1 : 0,
        velocity,
        tolerance: const Tolerance(distance: .001, velocity: .001),
        snapToEnd: true,
      ),
    );
  }

  void _down(PointerDownEvent event) {
    if (!mounted ||
        !_canAnimate ||
        _states.value.contains(WidgetState.disabled) ||
        _pointer != null ||
        event.buttons != kPrimaryButton) {
      return;
    }
    _pointer = event.pointer;
    _slop = computeHitSlop(event.kind, MediaQuery.gestureSettingsOf(context));
    _motion.sample(event, context.size!);
    _retarget(true);
  }

  void _move(PointerMoveEvent event) {
    if (event.pointer != _pointer) return;
    if ((event.position - _motion.origin).distance <= _slop) {
      _motion.sample(event, context.size!);
    } else {
      // Covers cancellation before InkWell's delayed highlight, without joining
      // the gesture arena or competing with a surrounding scroll view.
      _release();
    }
  }

  void _end(PointerEvent event) {
    if (event.pointer != _pointer) return;
    _release(event);
  }

  void _release([PointerEvent? event]) {
    _motion.release(event);
    if (!mounted) return;
    _pointer = null;
    if (_canAnimate) {
      _retarget(false);
    } else {
      _reset();
    }
  }

  void _reset() {
    _motion.reset();
    _pointer = null;
    _held = false;
    if (_compression.isAnimating || _compression.value != 0) {
      _compression.value = 0;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion =
        MediaQuery.disableAnimationsOf(context) ||
        MediaQuery.accessibleNavigationOf(context);
    _tickersEnabled = TickerMode.valuesOf(context).enabled;
    if (!_canAnimate) _reset();
  }

  @override
  void didUpdateWidget(SpringPressFeedback oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_canAnimate) _reset();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) _reset();
  }

  @override
  void dispose() {
    _pointer = null;
    _held = false;
    WidgetsBinding.instance.removeObserver(this);
    _states.removeListener(_nativeStateChanged);
    _states.dispose();
    _motion.dispose();
    _compression.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Listener(
    onPointerDown: _down,
    onPointerMove: _move,
    onPointerUp: _end,
    onPointerCancel: _end,
    child: AnimatedBuilder(
      animation: Listenable.merge([_compression, _motion.changes]),
      // The original material, glass, text, and callbacks never rebuild per tick.
      child: widget.builder?.call(context, _states) ?? widget.child!,
      builder: (context, child) {
        final t = _canAnimate ? _compression.value : 0.0;
        final base = 1 - (1 - widget.compressionScale) * t;
        final x = _motion.x.value.clamp(-1.0, 1.0),
            y = _motion.y.value.clamp(-1.0, 1.0);
        return Transform(
          alignment: Alignment.center,
          transform: Matrix4.identity()
            ..translateByDouble(3 * x, 3 * y, 0, 1)
            ..scaleByDouble(base + .038 * x.abs(), base + .038 * y.abs(), 1, 1),
          transformHitTests: false,
          child: child,
        );
      },
    ),
  );
}
