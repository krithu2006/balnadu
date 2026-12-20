import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'grove_atmosphere.dart';

const String _kGroveAssets = 'assets/adventure/banyan_grove/';

/// Behavioral state of the living butterfly companion (an ordinary nature
/// guide — never a divine figure or representation of a Tirthankara).
enum ButterflyBehavior {
  resting,
  hovering,
  flying,
  exploring,
  landing,
  guiding,
  waiting,
  responding,
  hiddenBehindFoliage,
}

/// Reusable, context-aware companion controller shared across the Play map,
/// Lanchhana Forest entrance, continuous forest travel, and learning stations.
///
/// Tracks bounded perch targets, curved route waypoints, and spatial continuity
/// without creating duplicate animation controllers or teleporting randomly.
class ButterflyCompanionController extends ChangeNotifier {
  ButterflyCompanionController({
    required Offset initialAnchor,
    this.behavior = ButterflyBehavior.resting,
  }) : _anchor = initialAnchor;

  Offset _anchor;
  ButterflyBehavior behavior;
  List<Offset> _waypoints = const <Offset>[];
  int _perchIndex = 0;
  int _interactions = 0;

  Offset get anchor => _anchor;
  List<Offset> get waypoints => _waypoints;
  int get interactions => _interactions;
  bool get isHidden => behavior == ButterflyBehavior.hiddenBehindFoliage;

  void flyTo(
    Offset target, {
    List<Offset> waypoints = const <Offset>[],
    ButterflyBehavior nextBehavior = ButterflyBehavior.resting,
  }) {
    _anchor = target;
    _waypoints = waypoints;
    behavior = nextBehavior;
    notifyListeners();
  }

  /// Cycles predictably across curated environmental perches (never random).
  void cyclePerches(List<Offset> perches) {
    if (perches.isEmpty) return;
    _interactions++;
    _perchIndex = (_perchIndex + 1) % perches.length;
    final target = perches[_perchIndex];
    final nextBehavior = _perchIndex == perches.length - 1
        ? ButterflyBehavior.exploring
        : ButterflyBehavior.responding;
    flyTo(target, nextBehavior: nextBehavior);
  }

  /// Calls the butterfly softly over to inspect a flower the child tapped.
  void respondToFlower(Offset flowerAnchor) {
    _interactions++;
    flyTo(
      Offset(
        flowerAnchor.dx.clamp(0.08, 0.92),
        (flowerAnchor.dy - 0.04).clamp(0.08, 0.88),
      ),
      nextBehavior: ButterflyBehavior.landing,
    );
  }

  void guideTo(Offset target, {List<Offset> waypoints = const <Offset>[]}) {
    flyTo(
      target,
      waypoints: waypoints,
      nextBehavior: ButterflyBehavior.guiding,
    );
  }

  void resetTo(
    Offset target, {
    ButterflyBehavior nextBehavior = ButterflyBehavior.resting,
  }) {
    _anchor = target;
    _waypoints = const <Offset>[];
    behavior = nextBehavior;
    _perchIndex = 0;
    notifyListeners();
  }
}

/// Reusable articulated 3D-flapping Indian Plain Tiger butterfly companion.
///
/// Uses the existing `butterfly.webp` artwork sliced cleanly into three
/// zero-seam layers (`butterfly_wing_left.webp`, `butterfly_wing_right.webp`,
/// `butterfly_body.webp`) so both wings hinge realistically in 3D (`rotateY`)
/// around the thorax centerline rather than squishing a flat image.
///
/// Isolated inside a [RepaintBoundary] so wing flaps never rebuild the screen.
class ArticulatedButterfly extends StatefulWidget {
  const ArticulatedButterfly({
    super.key,
    required this.anchor,
    required this.flutter,
    required this.reducedMotion,
    this.behavior = ButterflyBehavior.hovering,
    this.waypoints,
    this.size = 64,
    this.onTap,
    this.semanticsLabel,
  });

  /// Normalized (0..1) resting/target position inside the parent stack.
  final Offset anchor;

  /// Shared screen ambient animation (`0..1` repeating loop).
  final Animation<double> flutter;

  final bool reducedMotion;
  final ButterflyBehavior behavior;

  /// Optional intermediate normalized waypoints when travelling along a path.
  final List<Offset>? waypoints;

  final double size;
  final VoidCallback? onTap;
  final String? semanticsLabel;

  @override
  State<ArticulatedButterfly> createState() => _ArticulatedButterflyState();
}

class _ArticulatedButterflyState extends State<ArticulatedButterfly>
    with TickerProviderStateMixin {
  late final AnimationController _flight = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
    value: 1.0,
  );
  late final AnimationController _hop = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 520),
  );

  late Offset _from = widget.anchor;
  late Offset _to = widget.anchor;
  List<Offset> _activeWaypoints = const <Offset>[];
  bool _facingRight = true;

  @override
  void didUpdateWidget(covariant ArticulatedButterfly oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.reducedMotion && !oldWidget.reducedMotion) {
      _flight.stop();
      _hop.stop();
      _from = widget.anchor;
      _to = widget.anchor;
      _activeWaypoints = const <Offset>[];
      _flight.value = 1.0;
      _hop.value = 0.0;
      return;
    }
    if (oldWidget.anchor != widget.anchor) {
      final current = _samplePath(_flight.value);
      _from = current;
      _to = widget.anchor;
      _facingRight = _to.dx >= _from.dx;
      _activeWaypoints = widget.waypoints ?? const <Offset>[];
      if (widget.reducedMotion) {
        _flight.value = 1.0;
      } else {
        _flight.forward(from: 0.0);
      }
    }
  }

  @override
  void dispose() {
    _flight.dispose();
    _hop.dispose();
    super.dispose();
  }

  Offset _samplePath(double rawT) {
    final t = Curves.easeInOutCubic.transform(rawT.clamp(0.0, 1.0));
    final pts = <Offset>[_from, ..._activeWaypoints, _to];
    if (pts.length == 2) {
      final mid = Offset(
        (_from.dx + _to.dx) / 2,
        math.min(_from.dy, _to.dy) - 0.12,
      );
      final inv = 1 - t;
      return Offset(
        inv * inv * _from.dx + 2 * inv * t * mid.dx + t * t * _to.dx,
        inv * inv * _from.dy + 2 * inv * t * mid.dy + t * t * _to.dy,
      );
    }
    // Piecewise linear interpolation across explicit waypoints (quadratic
    // Bézier arc is used above when there are zero intermediate waypoints).
    final segments = pts.length - 1;
    final scaled = t * segments;
    final idx = scaled.floor().clamp(0, segments - 1);
    final localT = (scaled - idx).clamp(0.0, 1.0);
    return Offset.lerp(pts[idx], pts[idx + 1], localT)!;
  }

  void _handleTap() {
    if (!widget.reducedMotion) {
      _hop.forward(from: 0.0);
    }
    widget.onTap?.call();
  }

  @override
  Widget build(BuildContext context) {
    final height = widget.size * (302 / 480);
    final halfW = widget.size / 2;
    final bodyW = widget.size * (40 / 480);

    final butterflyBody = SizedBox(
      width: widget.size,
      height: height,
      child: AnimatedBuilder(
        animation: Listenable.merge([_flight, _hop, widget.flutter]),
        builder: (_, _) {
          final airborne =
              !widget.reducedMotion &&
              (_flight.value < 0.99 || _hop.isAnimating);
          final resting =
              widget.behavior == ButterflyBehavior.resting && !airborne;
          final phase = widget.reducedMotion
              ? 0.0
              : widget.flutter.value * math.pi * 2;
          final hopCurve = math.sin(_hop.value * math.pi);

          // True 3D wing hinge angle (radians): fast full beat in flight,
          // slow calm wing-breathing when resting on a flower!
          final flapHz = airborne
              ? 11.0
              : switch (widget.behavior) {
                  ButterflyBehavior.guiding ||
                  ButterflyBehavior.exploring => 6.5,
                  ButterflyBehavior.responding ||
                  ButterflyBehavior.landing => 8.0,
                  ButterflyBehavior.resting => 1.6,
                  ButterflyBehavior.hovering ||
                  ButterflyBehavior.waiting ||
                  ButterflyBehavior.hiddenBehindFoliage ||
                  ButterflyBehavior.flying => 4.2,
                };
          final flapAmp = airborne ? 1.12 : (resting ? 0.28 : 0.76);
          final flapAngle = widget.reducedMotion
              ? 0.14
              : (0.08 + flapAmp * (0.5 + 0.5 * math.sin(phase * flapHz)));

          final bodyTilt = widget.reducedMotion
              ? 0.0
              : (airborne
                    ? (_facingRight ? 0.24 : -0.24) *
                          (0.65 + 0.35 * math.sin(phase * 3.0))
                    : (resting ? -0.10 : math.sin(phase * 0.7) * 0.08));

          final hoverY = widget.reducedMotion
              ? 0.0
              : (resting ? 0.0 : math.sin(phase * 1.4) * 4.5) - hopCurve * 16.0;

          return Transform.translate(
            offset: Offset(0, hoverY),
            child: Transform.rotate(
              angle: bodyTilt,
              child: Stack(
                alignment: Alignment.center,
                clipBehavior: Clip.none,
                children: [
                  // Soft warm shadow beneath resting/low-flying butterfly
                  if (!airborne && !widget.reducedMotion)
                    Positioned(
                      bottom: -3,
                      child: Container(
                        width: widget.size * 0.52,
                        height: 6,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(20),
                          color: const Color(0x360c2015),
                        ),
                      ),
                    ),
                  // Left wing hinged cleanly along thorax center (right edge)
                  Positioned(
                    left: 0,
                    top: 0,
                    width: halfW,
                    height: height,
                    child: Transform(
                      alignment: Alignment.centerRight,
                      transform: Matrix4.identity()
                        ..setEntry(3, 2, 0.004)
                        ..rotateY(flapAngle),
                      child: Image.asset(
                        '${_kGroveAssets}butterfly_wing_left.webp',
                        cacheWidth: 160,
                        fit: BoxFit.contain,
                        alignment: Alignment.centerRight,
                        excludeFromSemantics: true,
                        errorBuilder: (_, _, _) => const SizedBox.shrink(),
                      ),
                    ),
                  ),
                  // Right wing hinged cleanly along thorax center (left edge)
                  Positioned(
                    right: 0,
                    top: 0,
                    width: halfW,
                    height: height,
                    child: Transform(
                      alignment: Alignment.centerLeft,
                      transform: Matrix4.identity()
                        ..setEntry(3, 2, 0.004)
                        ..rotateY(-flapAngle),
                      child: Image.asset(
                        '${_kGroveAssets}butterfly_wing_right.webp',
                        cacheWidth: 160,
                        fit: BoxFit.contain,
                        alignment: Alignment.centerLeft,
                        excludeFromSemantics: true,
                        errorBuilder: (_, _, _) => const SizedBox.shrink(),
                      ),
                    ),
                  ),
                  // Thorax body & antennae anchored over the center seam
                  SizedBox(
                    width: bodyW,
                    height: height,
                    child: Image.asset(
                      '${_kGroveAssets}butterfly_body.webp',
                      cacheWidth: 64,
                      fit: BoxFit.contain,
                      excludeFromSemantics: true,
                      errorBuilder: (_, _, _) => const SizedBox.shrink(),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );

    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _flight,
        builder: (_, child) {
          final pos = widget.reducedMotion
              ? widget.anchor
              : _samplePath(_flight.value);
          return Align(
            alignment: Alignment(pos.dx * 2 - 1, pos.dy * 2 - 1),
            child: Transform.scale(
              scale: widget.reducedMotion ? 1.0 : 0.72 + pos.dy * 0.34,
              transformHitTests: false,
              child: child,
            ),
          );
        },
        child: widget.onTap == null
            ? IgnorePointer(child: butterflyBody)
            : Semantics(
                button: true,
                label: widget.semanticsLabel ?? 'Butterfly guide',
                onTap: _handleTap,
                child: GestureDetector(
                  key: const ValueKey('grove-butterfly-companion'),
                  behavior: HitTestBehavior.opaque,
                  onTap: _handleTap,
                  child: Padding(
                    // Ensures >= 48dp accessible touch target WITHOUT expanding
                    // across the full parent Stack (widthFactor/heightFactor: 1)!
                    padding: const EdgeInsets.all(8),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        minWidth: 48,
                        minHeight: 48,
                      ),
                      child: Center(
                        widthFactor: 1.0,
                        heightFactor: 1.0,
                        child: butterflyBody,
                      ),
                    ),
                  ),
                ),
              ),
      ),
    );
  }
}

/// Compact, dismissible floating companion narration pill near the butterfly.
/// Translucent emerald-glass — never covers the forest scene or animal artwork.
class ButterflyHintBubble extends StatelessWidget {
  const ButterflyHintBubble({
    super.key,
    required this.message,
    required this.onDismiss,
    this.dismissLabel = 'Dismiss',
    this.onAction,
    this.actionLabel,
  });

  final String message;
  final VoidCallback onDismiss;
  final String dismissLabel;
  final VoidCallback? onAction;
  final String? actionLabel;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(maxWidth: 340),
      padding: const EdgeInsets.fromLTRB(12, 7, 8, 7),
      decoration: BoxDecoration(
        color: const Color(0xbc113020),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: groveGoldBright.withValues(alpha: 0.56)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x4005130b),
            blurRadius: 14,
            offset: Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Image.asset(
            '${groveTrailAssets}butterfly.webp',
            width: 24,
            height: 16,
            cacheWidth: 72,
            fit: BoxFit.contain,
            excludeFromSemantics: true,
            errorBuilder: (_, _, _) => const Icon(
              Icons.eco_outlined,
              size: 16,
              color: groveGoldBright,
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              message,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: grovePaper,
                fontSize: 13,
                height: 1.28,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          if (onAction != null && actionLabel != null) ...[
            const SizedBox(width: 6),
            TextButton(
              onPressed: onAction,
              style: TextButton.styleFrom(
                foregroundColor: groveGoldBright,
                minimumSize: const Size(48, 48),
                padding: const EdgeInsets.symmetric(horizontal: 10),
              ),
              child: Text(
                actionLabel!,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
          IconButton(
            onPressed: onDismiss,
            tooltip: dismissLabel,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            icon: Icon(
              Icons.close_rounded,
              size: 18,
              color: grovePaper.withValues(alpha: 0.78),
            ),
          ),
        ],
      ),
    );
  }
}
