import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/physics.dart';
import '../theme/app_theme.dart';
import 'glass.dart';

/// Existing destination indices: Home 0, Search 1, Profile 2.
class GlassNavCluster extends StatefulWidget {
  static const double height = 64, gap = 12, maxWidth = 520, frostedBlur = 20;
  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;
  final String homeLabel, searchLabel, profileLabel;
  const GlassNavCluster({
    super.key,
    required this.selectedIndex,
    required this.onDestinationSelected,
    required this.homeLabel,
    required this.searchLabel,
    required this.profileLabel,
  });
  static Color frostedFill(BuildContext context) =>
      AppColors.creamCard.withValues(
        alpha: Theme.of(context).brightness == Brightness.dark ? .62 : .28,
      );
  @override
  State<GlassNavCluster> createState() => _GlassNavClusterState();
}

class _GlassNavClusterState extends State<GlassNavCluster>
    with SingleTickerProviderStateMixin {
  late final AnimationController _motion;
  double _from = 0, _to = 0;
  double _travel = 1, _dragStartX = 0, _dragStartProgress = 0;
  double _dragStretch = 0, _lastDragX = 0;
  bool _isDragging = false, _releasing = false;
  int _animationRequest = 0;
  int _liveDestination = 0, _dragOriginDestination = 0;
  double get _position => _motion.value;
  double get _selectedPosition => widget.selectedIndex == 2 ? 1 : 0;
  bool get _reducedMotion => MediaQuery.disableAnimationsOf(context);

  @override
  void initState() {
    super.initState();
    _from = _to = _selectedPosition;
    _motion = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 340),
      value: _to,
    );
  }

  @override
  void didUpdateWidget(covariant GlassNavCluster oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedIndex == widget.selectedIndex) return;
    if (_isDragging) {
      // Acknowledge our live switch without interrupting direct manipulation.
      if (widget.selectedIndex == _liveDestination) return;
      // External selection (including Search) invalidates the held gesture.
      _isDragging = false;
      _dragStretch = 0;
    }
    if (widget.selectedIndex == 1) {
      _animationRequest++;
      _motion.stop();
      return;
    }
    // A release already started the same settling animation before invoking
    // the parent callback. Do not restart it when the parent acknowledges it.
    if (_motion.isAnimating && _to == _selectedPosition) return;
    _animateTo(_selectedPosition);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_reducedMotion && !_isDragging) {
      _animationRequest++;
      _motion.stop();
      _motion.value = _to;
    }
  }

  void _animateTo(double target, {bool release = false, double velocity = 0}) {
    final request = ++_animationRequest;
    _from = _position;
    _to = target;
    _releasing = release;
    _motion.stop();
    if (_reducedMotion || (_from - target).abs() < .001) {
      _motion.value = target;
      return;
    }
    final future = release
        ? _motion.animateWith(
            SpringSimulation(
              const SpringDescription(mass: 1, stiffness: 600, damping: 49),
              _from,
              target,
              velocity.clamp(-8.0, 8.0),
              tolerance: const Tolerance(distance: .002, velocity: .02),
            ),
          )
        : _motion.animateTo(
            target,
            duration: const Duration(milliseconds: 340),
            curve: Curves.easeInOutCubic,
          );
    future.whenCompleteOrCancel(() {
      if (mounted && request == _animationRequest && !_isDragging) {
        _motion.value = target;
      }
    });
  }

  void _dragStart(DragStartDetails details) {
    if (widget.selectedIndex == 1) return;
    _animationRequest++;
    _motion.stop();
    _dragStartX = details.globalPosition.dx;
    _dragStartProgress = _position;
    _liveDestination = _dragOriginDestination = widget.selectedIndex;
    setState(() {
      _isDragging = true;
      _dragStretch = 0;
    });
  }

  void _dragUpdate(DragUpdateDetails details) {
    if (!_isDragging) return;
    _dragStretch = _reducedMotion
        ? 0
        : (details.delta.dx.abs() / 12).clamp(0.0, 1.0) * .25;
    // Retain the initial finger-to-lens offset: no jump when grabbed on an
    // icon, label or edge. One logical pixel of finger movement is one pixel
    // of center movement, including the initial drag-slop distance.
    _motion.value =
        (_dragStartProgress +
                (details.globalPosition.dx - _dragStartX) / _travel)
            .clamp(0.0, 1.0);
    if (_liveDestination == 0 && _position >= .55) {
      _selectDuringDrag(2);
    } else if (_liveDestination == 2 && _position < .45) {
      _selectDuringDrag(0);
    }
  }

  void _selectDuringDrag(int destination) {
    // Track the last emitted destination, including before the parent rebuilds.
    if (_liveDestination == destination) return;
    _liveDestination = destination;
    widget.onDestinationSelected(destination);
  }

  void _dragEnd(DragEndDetails details) {
    if (!_isDragging) return;
    final velocity = details.primaryVelocity ?? 0;
    final displacement = (_position - _dragStartProgress).abs() * _travel;
    final flick = velocity.abs() >= 650 && displacement >= 10;
    final target = flick
        ? (velocity > 0 ? 1.0 : 0.0)
        : (_position >= .5 ? 1.0 : 0.0);
    setState(() {
      _isDragging = false;
      _dragStretch = 0;
    });
    _animateTo(target, release: true, velocity: velocity / _travel);
    final destination = target == 1 ? 2 : 0;
    _selectDuringDrag(destination);
  }

  void _dragCancel() {
    if (!_isDragging) return;
    setState(() {
      _isDragging = false;
      _dragStretch = 0;
    });
    _animateTo(_dragOriginDestination == 2 ? 1 : 0, release: true);
    _selectDuringDrag(_dragOriginDestination);
  }

  void _tap(int index) {
    if (index != 1) {
      _isDragging = false;
      _animateTo(index == 2 ? 1 : 0);
    }
    // Repeated taps intentionally still reach the existing quick-switch and
    // Search focus behavior. Only drag commits suppress duplicate callbacks.
    widget.onDestinationSelected(index);
  }

  @override
  void dispose() {
    _motion.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final search = widget.selectedIndex == 1;
    return SafeArea(
      top: false,
      child: Align(
        alignment: Alignment.bottomCenter,
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: GlassNavCluster.maxWidth),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 0, 14, GlassNavCluster.gap),
            child: SizedBox(
              height: GlassNavCluster.height,
              child: Row(
                children: [
                  Expanded(
                    child: GlassSurface(
                      key: const ValueKey('nav_home_profile_glass'),
                      blurSigma: GlassNavCluster.frostedBlur,
                      fill: GlassNavCluster.frostedFill(context),
                      borderRadius: BorderRadius.circular(32),
                      padding: const EdgeInsets.all(5),
                      child: LayoutBuilder(
                        builder: (context, bounds) {
                          final travel = bounds.maxWidth / 2;
                          if (_isDragging && _travel != travel) {
                            // A new orientation keeps normalized progress; the
                            // next movement uses a fresh anchor in the new track.
                            _dragStartProgress = _position;
                            _dragStartX = _lastDragX;
                          }
                          _travel = travel;
                          return Listener(
                            onPointerCancel: (_) => _dragCancel(),
                            child: RawGestureDetector(
                              behavior: HitTestBehavior.opaque,
                              gestures: search
                                  ? const {}
                                  : {
                                      HorizontalDragGestureRecognizer:
                                          GestureRecognizerFactoryWithHandlers<
                                            HorizontalDragGestureRecognizer
                                          >(
                                            () =>
                                                HorizontalDragGestureRecognizer(),
                                            (recognizer) => recognizer
                                              ..gestureSettings =
                                                  const DeviceGestureSettings(
                                                    touchSlop: 8,
                                                  )
                                              ..dragStartBehavior =
                                                  DragStartBehavior.down
                                              ..onStart = (details) {
                                                _lastDragX =
                                                    details.globalPosition.dx;
                                                _dragStart(details);
                                              }
                                              ..onUpdate = (details) {
                                                _lastDragX =
                                                    details.globalPosition.dx;
                                                _dragUpdate(details);
                                              }
                                              ..onEnd = _dragEnd
                                              ..onCancel = _dragCancel,
                                          ),
                                    },
                              child: AnimatedBuilder(
                                animation: _motion,
                                builder: (context, _) {
                                  final fraction = (_to - _from).abs() < .001
                                      ? 1.0
                                      : ((_position - _from) / (_to - _from))
                                            .clamp(0.0, 1.0);
                                  final deformation = _reducedMotion
                                      ? 0.0
                                      : _isDragging
                                      ? _dragStretch
                                      : math.sin(math.pi * fraction) *
                                            (_to - _from).abs() *
                                            (_releasing ? .25 : 1);
                                  final width =
                                      travel * (1 + .24 * deformation);
                                  final center =
                                      travel / 2 + _position * travel;
                                  final left = (center - width / 2).clamp(
                                    0.0,
                                    bounds.maxWidth - width,
                                  );
                                  return Stack(
                                    children: [
                                      if (!search)
                                        Positioned(
                                          left: left,
                                          top: 1.5 * deformation,
                                          bottom: 1.5 * deformation,
                                          width: width,
                                          child: IgnorePointer(
                                            child: CustomPaint(
                                              key: navToggleThumbKey,
                                              painter: _lens(
                                                context,
                                                deformation,
                                              ),
                                            ),
                                          ),
                                        ),
                                      Row(
                                        children: [
                                          Expanded(
                                            child: _destination(
                                              0,
                                              widget.homeLabel,
                                              Icons.home_outlined,
                                              Icons.home_rounded,
                                              activation: search
                                                  ? 0
                                                  : 1 - _position,
                                            ),
                                          ),
                                          Expanded(
                                            child: _destination(
                                              2,
                                              widget.profileLabel,
                                              Icons.person_outline_rounded,
                                              Icons.person_rounded,
                                              activation: search
                                                  ? 0
                                                  : _position,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  );
                                },
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  SizedBox.square(
                    dimension: GlassNavCluster.height,
                    child: GlassSurface(
                      key: const ValueKey('nav_search_glass'),
                      blurSigma: GlassNavCluster.frostedBlur,
                      fill: GlassNavCluster.frostedFill(context),
                      borderRadius: BorderRadius.circular(32),
                      padding: const EdgeInsets.all(5),
                      child: Stack(
                        children: [
                          if (search)
                            Positioned.fill(
                              child: IgnorePointer(
                                child: CustomPaint(painter: _lens(context, 0)),
                              ),
                            ),
                          _destination(
                            1,
                            widget.searchLabel,
                            Icons.search_outlined,
                            Icons.search_rounded,
                            iconOnly: true,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  _LiquidLensPainter _lens(BuildContext context, double deformation) =>
      _LiquidLensPainter(
        accent: AppColors.softGreen,
        rim: AppColors.glassSpecular,
        dark: Theme.of(context).brightness == Brightness.dark,
        deformation: deformation,
      );
  Widget _destination(
    int index,
    String label,
    IconData icon,
    IconData activeIcon, {
    bool iconOnly = false,
    double? activation,
  }) {
    final selected = widget.selectedIndex == index;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final amount = activation ?? (selected ? 1.0 : 0.0);
    final color = Color.lerp(
      dark ? AppColors.inkSoft : AppColors.ink,
      AppColors.maroon,
      amount,
    )!;
    // A local highlight protects lettering over dark artwork without filling
    // the whole glass surface with an opaque panel.
    final legibility = dark
        ? null
        : [
            Shadow(
              color: AppColors.glassSpecular.withValues(alpha: .8),
              blurRadius: 2,
            ),
          ];
    final target = Semantics(
      button: true,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      label: label,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: () => _tap(index),
          borderRadius: BorderRadius.circular(27),
          child: ExcludeSemantics(
            child: SizedBox.expand(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (iconOnly)
                    Icon(
                      selected ? activeIcon : icon,
                      size: 27,
                      color: color,
                      shadows: legibility,
                    )
                  else
                    SizedBox.square(
                      dimension: 22,
                      child: Stack(
                        children: [
                          Opacity(
                            opacity: 1 - amount,
                            child: Icon(
                              icon,
                              size: 22,
                              color: color,
                              shadows: legibility,
                            ),
                          ),
                          Opacity(
                            opacity: amount,
                            child: Icon(
                              activeIcon,
                              size: 22,
                              color: color,
                              shadows: legibility,
                            ),
                          ),
                        ],
                      ),
                    ),
                  if (!iconOnly) ...[
                    const SizedBox(height: 3),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 5),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          label,
                          maxLines: 1,
                          style: Theme.of(context).textTheme.labelMedium
                              ?.copyWith(
                                color: color,
                                shadows: legibility,
                                fontSize: 11,
                                height: 1,
                                fontWeight: FontWeight.lerp(
                                  FontWeight.w600,
                                  FontWeight.w800,
                                  amount,
                                ),
                              ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
    return iconOnly
        ? Tooltip(message: label, excludeFromSemantics: true, child: target)
        : target;
  }
}

/// Transparent center, curved rim and inset reflections, with a shallow waist
/// during travel. The capsule supplies blur; the lens needs no second filter.
class _LiquidLensPainter extends CustomPainter {
  final Color accent, rim;
  final bool dark;
  final double deformation;
  const _LiquidLensPainter({
    required this.accent,
    required this.rim,
    required this.dark,
    required this.deformation,
  });
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height, r = size.height / 2;
    final waist = 3 * deformation;
    final path = Path()
      ..moveTo(r, 1)
      ..cubicTo(w * .43, 1 + waist, w * .57, 1 + waist, w - r, 1)
      ..cubicTo(w + r * .28, 1, w + r * .28, h - 1, w - r, h - 1)
      ..cubicTo(w * .57, h - 1 - waist, w * .43, h - 1 - waist, r, h - 1)
      ..cubicTo(-r * .28, h - 1, -r * .28, 1, r, 1)
      ..close();
    canvas.drawPath(
      path,
      Paint()..color = accent.withValues(alpha: dark ? .12 : .08),
    );
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            rim.withValues(alpha: .78),
            rim.withValues(alpha: .12),
            rim.withValues(alpha: .55),
          ],
          stops: const [0, .52, 1],
        ).createShader(Offset.zero & size),
    );
    canvas.save();
    canvas.clipPath(path);
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            rim.withValues(alpha: dark ? .14 : .26),
            rim.withValues(alpha: 0),
            rim.withValues(alpha: 0),
            rim.withValues(alpha: .12),
          ],
          stops: const [0, .18, .78, 1],
        ).createShader(Offset.zero & size),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _LiquidLensPainter old) =>
      accent != old.accent ||
      rim != old.rim ||
      dark != old.dark ||
      deformation != old.deformation;
}

const double kGlassNavClusterInset =
    GlassNavCluster.height + GlassNavCluster.gap;
const double kGlassNavContentUnderlapPadding = kGlassNavClusterInset + 24;
const Key navToggleThumbKey = ValueKey('nav_toggle_thumb');
