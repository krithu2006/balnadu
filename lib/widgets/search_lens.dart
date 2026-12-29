import 'glass_gesture.dart';
import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import '../theme/app_theme.dart';
import 'optical_glass.dart';
import 'spring_press_feedback.dart';

/// Observes the contact without joining the gesture arena. The native field,
/// button or scrollable still owns selection, cancellation and activation.
class SearchLens extends StatefulWidget {
  const SearchLens({
    super.key,
    required this.child,
    this.onTap,
    this.radius = 20,
    this.lens = Lens.card,
    this.tint,
  });
  final Widget child;
  final VoidCallback? onTap;
  final double radius;
  final Lens lens;
  final Color? tint;
  @override
  State<SearchLens> createState() => _SearchLensState();
}

class _SearchLensState extends State<SearchLens> with TickerProviderStateMixin {
  late final _pressure = AnimationController.unbounded(vsync: this);
  static final _release = SpringDescription.withDampingRatio(
    mass: 1,
    stiffness: 520,
    ratio: .56,
  );
  int? _pointer;
  late final _motion = GlassGesture(this);
  bool _reduce = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduce =
        MediaQuery.disableAnimationsOf(context) ||
        MediaQuery.accessibleNavigationOf(context);
    if (_reduce) {
      _pointer = null;
      _pressure.value = 0;
      _motion.reset();
    }
  }

  void _track(PointerEvent e) {
    if (e.pointer == _pointer) _motion.sample(e, context.size!);
  }

  void _animate(bool down) {
    if (_reduce) return;
    _pressure.animateWith(
      SpringSimulation(
        down ? SpringPressFeedback.pressSpring : _release,
        _pressure.value,
        down ? 1 : 0,
        (_pressure.velocity -
                (down
                    ? 0
                    : (_motion.releaseVelocity.distance / 240).clamp(0, 5)))
            .clamp(-8, 8),
        snapToEnd: true,
      ),
    );
  }

  void _end(PointerEvent e) {
    if (e.pointer != _pointer) return;
    _motion.release(e);
    _pointer = null;

    _animate(false);
  }

  @override
  void dispose() {
    _motion.dispose();
    _pressure.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(widget.radius);

    final tappable = widget.onTap != null;
    final content = tappable
        ? Semantics(
            button: true,
            child: Material(
              type: MaterialType.transparency,
              child: InkWell(
                onTap: widget.onTap,
                borderRadius: radius,
                enableFeedback: false,
                focusColor: AppColors.saffron.withValues(alpha: .23),
                splashFactory: NoSplash.splashFactory,
                highlightColor: Colors.transparent,
                child: widget.child,
              ),
            ),
          )
        : widget.child;
    return Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: (e) {
        if (_reduce || _pointer != null) return;
        _pointer = e.pointer;

        _track(e);
        _animate(true);
      },
      onPointerMove: _track,
      onPointerUp: _end,
      onPointerCancel: _end,
      child: AnimatedBuilder(
        animation: Listenable.merge([_pressure, _motion.changes]),
        child: content,
        builder: (context, child) {
          final t = _pressure.value;
          final d = _motion.strain;
          final scale = 1 - (widget.lens == Lens.card ? .017 : .031) * t;
          final editing = widget.onTap == null && widget.lens == Lens.search;
          final surface = Transform(
            alignment: Alignment.center,
            transformHitTests: false,
            transform: Matrix4.identity()
              ..translateByDouble(d.dx * 4, d.dy * 4, 0, 1)
              ..scaleByDouble(
                scale + .042 * d.dx.abs() - .012 * d.dy.abs(),
                scale + .042 * d.dy.abs() - .012 * d.dx.abs(),
                1,
                1,
              ),
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: radius,
                boxShadow: widget.lens == Lens.search
                    ? const []
                    : [
                        BoxShadow(
                          color: AppColors.ink.withValues(
                            alpha: widget.lens == Lens.card ? .048 : .085,
                          ),
                          offset: Offset(0, 4 - 2 * t),
                          blurRadius: 12,
                        ),
                      ],
              ),
              child: OpticalGlass(
                lens: widget.lens,
                radius: radius,
                color: widget.tint ?? AppColors.creamCard,
                press: _pressure,
                contact: _motion.contact,
                child: editing ? const SizedBox.expand() : child!,
              ),
            ),
          );
          // Keep caret, selection handles and EditableText in one fixed space.
          if (!editing) return surface;
          return Stack(fit: StackFit.expand, children: [surface, child!]);
        },
      ),
    );
  }
}
