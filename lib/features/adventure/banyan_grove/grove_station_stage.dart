import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';

import 'grove_atmosphere.dart';
import 'grove_butterfly.dart';
import 'grove_config.dart';
import 'grove_content.dart';
import 'grove_flora.dart';
import 'grove_flow_viewport.dart';
import 'grove_flower_cover.dart';

const String _kGroveAssets = 'assets/adventure/banyan_grove/';

/// Maps each of the four candidate stations to its unique sunlit 2.5D
/// environmental background plate under `assets/adventure/banyan_grove/`.
String groveStationBgAsset(BanyanGroveRecord record) =>
    groveStationConfigFor(record).backgroundAsset;

/// Gentle animated morning sunlight reflections rippling across the turquoise
/// forest stream in Station 2 (riverside elephant habitat).
class RiverShimmerLayer extends StatelessWidget {
  const RiverShimmerLayer({
    super.key,
    required this.animation,
    required this.enabled,
  });

  final Animation<double> animation;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    if (!enabled) return const SizedBox.shrink();
    return IgnorePointer(
      child: RepaintBoundary(
        child: AnimatedBuilder(
          animation: animation,
          builder: (_, _) =>
              CustomPaint(painter: _RiverShimmerPainter(animation.value)),
        ),
      ),
    );
  }
}

class _RiverShimmerPainter extends CustomPainter {
  const _RiverShimmerPainter(this.t);
  final double t;

  static const _glints = <(double, double, double, double)>[
    (0.22, 0.72, 0.14, 0.0),
    (0.48, 0.75, 0.18, 1.4),
    (0.73, 0.78, 0.13, 2.7),
    (0.32, 0.82, 0.20, 4.1),
    (0.60, 0.86, 0.16, 0.8),
    (0.18, 0.90, 0.15, 3.2),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    for (final (bx, by, w, phase) in _glints) {
      final wave = math.sin(t * math.pi * 2 * 2 + phase);
      final alpha = 0.14 + 0.18 * (0.5 + 0.5 * wave);
      paint
        ..color = const Color(0xfffff6d6).withValues(alpha: alpha)
        ..strokeWidth = 2.0;
      final cx = size.width * bx + wave * 8;
      final cy = size.height * by;
      final halfW = size.width * w * 0.45;
      canvas.drawLine(Offset(cx - halfW, cy), Offset(cx + halfW, cy), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _RiverShimmerPainter old) => old.t != t;
}

/// Full-bleed 2.5D interactive forest station viewport (Phase 10C.1F).
///
/// Replaces the previous dark cabinet box with:
/// - A sunlit, full-screen painted ecosystem behind every mechanism.
/// - **True direct manipulation** on ALL 4 mechanisms (drag/swipe left-right
///   progressively opens shutters, slides teak door, swings copper fern screen,
///   and parts two-layer parallax foliage curtains — reversible, interruptible,
///   with velocity-preserving spring settle & accessible tap fallback).
/// - Grounded animal illustration standing naturally in the clearing with a
///   soft contact shadow (zero rectangular panel or beige sticker card).
class InteractiveStationViewport extends StatefulWidget {
  const InteractiveStationViewport({
    super.key,
    required this.record,
    required this.languageCode,
    required this.revealed,
    required this.spotlight,
    required this.reducedMotion,
    required this.ambient,
    required this.wide,
    required this.onRevealed,
    required this.onToggleSpotlight,
    required this.lowerContent,
  });

  final BanyanGroveRecord record;
  final String languageCode;
  final bool revealed;
  final bool spotlight;
  final bool reducedMotion;
  final Animation<double> ambient;
  final bool wide;
  final VoidCallback onRevealed;
  final VoidCallback onToggleSpotlight;
  final Widget lowerContent;

  @override
  State<InteractiveStationViewport> createState() =>
      _InteractiveStationViewportState();
}

class _InteractiveStationViewportState extends State<InteractiveStationViewport>
    with SingleTickerProviderStateMixin {
  late final AnimationController _open = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 560),
    value: widget.revealed ? 1.0 : 0.0,
  );
  bool _openingAnim = false;
  int _animGen = 0;
  bool _dragging = false;
  double _dragSign =
      0.0; // Locks opening polarity per gesture (prevents left-drag oscillation!)
  Offset? _lensPos;
  Offset? _butterflyTargetOverride;
  bool _showBubble = false;

  @override
  void didUpdateWidget(covariant InteractiveStationViewport oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.record.id != widget.record.id) {
      _animGen++;
      _openingAnim = false;
      _dragging = false;
      _dragSign = 0.0;
      _lensPos = null;
      _butterflyTargetOverride = null;
      _showBubble = false;
      _open.value = widget.revealed ? 1.0 : 0.0;
    } else {
      if (!oldWidget.revealed && widget.revealed) {
        _butterflyTargetOverride = null;
      }
      if (oldWidget.spotlight && !widget.spotlight) {
        _lensPos = null;
      }
      if (widget.revealed && _open.value < 1.0 && !_openingAnim) {
        _butterflyTargetOverride = null;
        _showBubble = false;
        _open.value = 1.0;
      }
    }
  }

  @override
  void dispose() {
    _open.dispose();
    super.dispose();
  }

  bool get _reduce =>
      widget.reducedMotion ||
      MediaQuery.disableAnimationsOf(context) ||
      MediaQuery.accessibleNavigationOf(context);

  Future<void> _triggerReveal({double velocity = 0.0}) async {
    if (_openingAnim || widget.revealed) return;
    if (_reduce) {
      _open.value = 1.0;
      widget.onRevealed();
      return;
    }
    _open.stop();
    final gen = ++_animGen;
    _openingAnim = true;
    try {
      const spring = SpringDescription(mass: 1.0, stiffness: 155, damping: 21);
      await _open
          .animateWith(
            SpringSimulation(
              spring,
              _open.value,
              1.0,
              velocity,
              snapToEnd: true,
            ),
          )
          .orCancel;
      if (mounted && gen == _animGen) widget.onRevealed();
    } on TickerCanceled {
      // Interrupted safely.
    } finally {
      if (gen == _animGen) _openingAnim = false;
    }
  }

  void _onDragStart() {
    if (widget.revealed || _reduce) return;
    _animGen++;
    _open.stop();
    _openingAnim = false;
    _dragging = true;
    _dragSign = 0.0;
    if (widget.record.mechanic.usesFlowerCover) {
      setState(() => _butterflyTargetOverride = const Offset(0.89, 0.84));
    }
  }

  void _onDragUpdate(double dx, double span) {
    if (widget.revealed || _reduce || !_dragging || dx == 0) return;
    final mechanic = widget.record.mechanic;
    final double delta;
    if (mechanic == StationMechanic.woodenSlider) {
      delta = dx / span;
    } else if (mechanic == StationMechanic.copperScreen) {
      delta = -dx / span;
    } else {
      // Shutters and foliage curtains open smoothly in whichever horizontal
      // direction the child starts dragging, and reversing direction smoothly
      // closes them back without oscillating around 0.02.
      if (_dragSign == 0.0) {
        _dragSign = _open.value > 0.08 ? 1.0 : (dx < 0 ? -1.0 : 1.0);
      }
      delta = (dx * _dragSign) / span;
    }
    _open.value = (_open.value + delta).clamp(0.0, 1.0);
  }

  Future<void> _settleClosed(double velocity) async {
    if (_reduce) {
      _open.value = 0.0;
      return;
    }
    final gen = ++_animGen;
    try {
      const spring = SpringDescription(mass: 1.0, stiffness: 210, damping: 24);
      await _open
          .animateWith(
            SpringSimulation(
              spring,
              _open.value,
              0.0,
              velocity.clamp(-4.0, 0.0),
              snapToEnd: true,
            ),
          )
          .orCancel;
    } on TickerCanceled {
      // Interrupted safely by user re-grab or reveal tap.
    } finally {
      // Keeps close settle non-blocking for subsequent reveal taps.
      if (gen == _animGen) _openingAnim = false;
    }
  }

  void _onDragEnd(double vx, double span) {
    if (widget.revealed || !_dragging) return;
    final sign = _dragSign == 0.0 ? 1.0 : _dragSign;
    _dragging = false;
    _dragSign = 0.0;
    final mechanic = widget.record.mechanic;
    final directionalV = mechanic == StationMechanic.woodenSlider
        ? (vx / math.max(span, 1.0)).clamp(-5.0, 5.0)
        : (mechanic == StationMechanic.copperScreen
              ? (-vx / math.max(span, 1.0)).clamp(-5.0, 5.0)
              : ((vx * sign) / math.max(span, 1.0)).clamp(-5.0, 5.0));
    if (_open.value >= 0.36 || directionalV > 1.15) {
      _triggerReveal(velocity: math.max(0.0, directionalV));
    } else {
      _settleClosed(directionalV);
    }
  }

  void _onDragCancel() {
    if (widget.revealed || !_dragging) return;
    _dragging = false;
    _dragSign = 0.0;
    _settleClosed(0.0);
  }

  @override
  Widget build(BuildContext context) {
    final rec = widget.record;
    final mechanic = rec.mechanic;
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final cacheW = (440 * dpr).round().clamp(480, 960);
    final prompt = groveText(rec.mechanicPrompt, widget.languageCode);
    final hint = groveText(rec.mechanicHint, widget.languageCode);

    // Scope AnimatedBuilder strictly to the interactive stage so lowerContent
    // never rebuilds on drag or spring ticks!
    final stage = AnimatedBuilder(
      animation: _open,
      builder: (context, _) => _buildInteractiveStage(
        context: context,
        rec: rec,
        mechanic: mechanic,
        t: _open.value,
        cacheW: cacheW,
        prompt: prompt,
        hint: hint,
      ),
    );

    if (widget.wide) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(22, 6, 22, 12),
        child: Row(
          children: [
            Expanded(flex: 6, child: stage),
            const SizedBox(width: 22),
            Expanded(
              flex: 5,
              child: GroveFlowViewport(
                padding: const EdgeInsets.symmetric(vertical: 4),
                body: (_, _) => widget.lowerContent,
              ),
            ),
          ],
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, bounds) {
        final standardText = MediaQuery.textScalerOf(context).scale(1) <= 1.25;
        final fraction = widget.revealed
            ? (standardText && bounds.maxHeight >= 630 ? 0.49 : 0.40)
            : 0.58;
        final desired = (bounds.maxHeight * fraction).clamp(130.0, 490.0);
        final stageHeight = math.min(bounds.maxHeight, desired);
        return Column(
          children: [
            SizedBox(height: stageHeight, width: double.infinity, child: stage),
            Expanded(
              child: GroveFlowViewport(
                padding: const EdgeInsets.fromLTRB(18, 4, 18, 10),
                body: (_, _) => widget.lowerContent,
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildInteractiveStage({
    required BuildContext context,
    required BanyanGroveRecord rec,
    required StationMechanic mechanic,
    required double t,
    required int cacheW,
    required String prompt,
    required String hint,
  }) {
    final cfg = groveStationConfigFor(rec);
    final animalOpacity = widget.revealed
        ? 1.0
        : ((t - 0.14) / 0.56).clamp(0.0, 1.0);
    final butterflyAnchor =
        _butterflyTargetOverride ??
        (widget.revealed ? cfg.revealPerchAnchor : cfg.perchAnchor);
    final bubbleMsg = groveText(rec.featureHint, widget.languageCode);

    final interactive = LayoutBuilder(
      builder: (context, bounds) {
        final vertical = mechanic.verticalDrag;
        final lane = math.min(74.0, bounds.maxWidth * 0.24);
        final span = math.max(
          vertical ? bounds.maxHeight * 0.52 : bounds.maxWidth * 0.58,
          120.0,
        );
        return Stack(
          fit: StackFit.expand,
          clipBehavior: Clip.none,
          children: [
            // 1. Soft unclipped elliptical contact shadow beneath hooves/paws
            if (animalOpacity > 0.02 &&
                cfg.category != LanchhanaCategory.celestial)
              Opacity(
                opacity: animalOpacity,
                child: Align(
                  alignment: Alignment(0, cfg.groundShadowY * 2 - 1),
                  child: CustomPaint(
                    size: Size(math.min(bounds.maxWidth * 0.62, 260), 26),
                    painter: _ContactShadowPainter(alpha: cfg.shadowOpacity),
                  ),
                ),
              ),
            // 2. High-res ordinary animal with subtle respectful breathing idle
            if (animalOpacity > 0.01)
              Positioned.fill(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    widget.wide ? 14 : 20,
                    widget.revealed ? 12 : 20,
                    lane + 4,
                    cfg.animalBottomPadding,
                  ),
                  child: Opacity(
                    opacity: animalOpacity,
                    child: ClipPath(
                      clipper: widget.revealed ? null : _ObservationAperture(t),
                      child: DiscoveryRipple(
                        active: widget.revealed && !widget.spotlight,
                        reducedMotion: _reduce,
                        child: _AnimalInHabitat(
                          record: rec,
                          config: cfg,
                          languageCode: widget.languageCode,
                          cacheWidth: cacheW,
                          ambient: widget.ambient,
                          showSpotlight: widget.revealed && widget.spotlight,
                          reducedMotion: _reduce,
                          lensPos: widget.revealed ? _lensPos : null,
                          onLensDrag:
                              widget.revealed &&
                                  !_reduce &&
                                  cfg.category != LanchhanaCategory.traditional
                              ? (p) => setState(() => _lensPos = p)
                              : null,
                          onTap:
                              widget.revealed &&
                                  cfg.category != LanchhanaCategory.traditional
                              ? () {
                                  setState(() => _lensPos = null);
                                  widget.onToggleSpotlight();
                                }
                              : null,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            // 3. Direct-manipulation environmental mechanism (physically anchored!)
            if (!widget.revealed)
              Semantics(
                label: prompt,
                hint: hint,
                button: true,
                onTap: _triggerReveal,
                child: GestureDetector(
                  key: ValueKey('station-mechanic-${rec.id}'),
                  behavior: HitTestBehavior.opaque,
                  onTap: _triggerReveal,
                  onHorizontalDragStart: vertical
                      ? null
                      : (_) => _onDragStart(),
                  onHorizontalDragUpdate: vertical
                      ? null
                      : (d) => _onDragUpdate(d.delta.dx, span),
                  onHorizontalDragEnd: vertical
                      ? null
                      : (d) => _onDragEnd(d.velocity.pixelsPerSecond.dx, span),
                  onHorizontalDragCancel: vertical ? null : _onDragCancel,
                  onVerticalDragStart: vertical ? (_) => _onDragStart() : null,
                  onVerticalDragUpdate: vertical
                      ? (d) => _onDragUpdate(d.delta.dy, span)
                      : null,
                  onVerticalDragEnd: vertical
                      ? (d) => _onDragEnd(d.velocity.pixelsPerSecond.dy, span)
                      : null,
                  onVerticalDragCancel: vertical ? _onDragCancel : null,
                  child: Stack(
                    fit: StackFit.expand,
                    clipBehavior: Clip.none,
                    children: switch (mechanic) {
                      StationMechanic.copperShutters => _leafShutters(t),
                      StationMechanic.woodenSlider => _riverbankSlider(t),
                      StationMechanic.copperScreen => _meadowScreen(t),
                      StationMechanic.foliageCanopy => _canopyCurtains(t),
                      _ => const [],
                    },
                  ),
                ),
              ),
            // 4. Interactive swaying wildflowers & riverbank lotus pads (never block closed mechanism!)
            IgnorePointer(
              ignoring: !widget.revealed,
              child: InteractiveFloraLayer(
                specs: cfg.flora,
                ambient: widget.ambient,
                reducedMotion: _reduce,
                foregroundOnly: true,
                flowerLabel: groveText((
                  'Garden flower',
                  'ಹೂವು',
                  'फूल',
                ), widget.languageCode),
                foliageLabel: groveText((
                  'Foliage',
                  'ಎಲೆಗಳು',
                  'पत्तियाँ',
                ), widget.languageCode),
                onFloraTap: widget.revealed
                    ? (spec) {
                        if (spec.isPerch) {
                          setState(
                            () => _butterflyTargetOverride = spec.anchor,
                          );
                        }
                      }
                    : null,
              ),
            ),
            // 5. Living articulated 3D-flapping butterfly companion (non-blocking while mechanism closed)
            Positioned(
              top: 4,
              bottom: 4,
              right: 2,
              width: lane,
              child: ArticulatedButterfly(
                key: ValueKey('station-butterfly-${rec.id}'),
                anchor: butterflyAnchor,
                flutter: widget.ambient,
                reducedMotion: _reduce,
                waypoints: widget.revealed ? null : cfg.pathWaypoints,

                behavior: widget.revealed
                    ? ButterflyBehavior.resting
                    : ButterflyBehavior.guiding,
                size: math.min(lane - 12, widget.revealed ? 52 : 57),
                semanticsLabel: groveText((
                  'Butterfly companion',
                  'ಚಿಟ್ಟೆ ಮಿತ್ರ',
                  'तितली मित्र',
                ), widget.languageCode),
                onTap: widget.revealed
                    ? () {
                        setState(() {
                          _showBubble = !_showBubble;
                          _butterflyTargetOverride = cfg.revealPerchAnchor;
                        });
                      }
                    : null,
              ),
            ),
            if (mechanic.usesFlowerCover)
              IgnorePointer(
                child: GroveFlowerCover(mechanic: mechanic, progress: t),
              ),
            // 6. Foreground occluding foliage (butterfly can glide behind it; excluded from TalkBack!)
            IgnorePointer(
              child: ExcludeSemantics(
                child: InteractiveFloraLayer(
                  specs: cfg.flora,
                  ambient: widget.ambient,
                  reducedMotion: _reduce,
                  occlusionOnly: true,
                ),
              ),
            ),
            // 7. Compact dismissible butterfly narration pill after reveal (never blocks closed mechanism or duplicates instruction)
            if (widget.revealed && _showBubble)
              Positioned(
                left: 12,
                right: 12,
                top: 6,
                child: Align(
                  alignment: Alignment.topCenter,
                  child: ButterflyHintBubble(
                    message: bubbleMsg,
                    dismissLabel: groveText((
                      'Dismiss',
                      'ಮುಚ್ಚಿ',
                      'बंद करें',
                    ), widget.languageCode),
                    onDismiss: () => setState(() => _showBubble = false),
                  ),
                ),
              ),
          ],
        );
      },
    );

    return interactive;
  }

  /// Station 1 — Dual hinged copper leaf shutters mounted organically inside
  /// the sunlit ancient banyan tree-root arch (NO black chamber, NO box!).
  List<Widget> _leafShutters(double t) {
    final swing = ((t - 0.10) / 0.90).clamp(0.0, 1.0);
    final turn = (t / 0.22).clamp(0.0, 1.0);
    return [
      Positioned.fill(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 36),
          child: Row(
            children: [
              Expanded(
                child: Transform(
                  alignment: Alignment.centerLeft,
                  transform: Matrix4.identity()
                    ..setEntry(3, 2, 0.0020)
                    ..rotateY(-swing * 1.48),
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: Image.asset(
                      '${groveTrailAssets}shutter.webp',
                      cacheWidth: 460,
                      fit: BoxFit.contain,
                      excludeFromSemantics: true,
                      errorBuilder: (_, _, _) => const SizedBox.shrink(),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: Transform(
                  alignment: Alignment.centerRight,
                  transform: Matrix4.identity()
                    ..setEntry(3, 2, 0.0020)
                    ..rotateY(swing * 1.48),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Image.asset(
                      '${groveTrailAssets}shutter-right.webp',
                      cacheWidth: 460,
                      fit: BoxFit.contain,
                      excludeFromSemantics: true,
                      errorBuilder: (_, _, _) => const SizedBox.shrink(),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      if (swing < 0.62)
        Center(
          child: Padding(
            padding: const EdgeInsets.only(bottom: 18),
            child: Opacity(
              opacity: (1 - swing * 1.6).clamp(0.0, 1.0),
              child: Transform.rotate(
                angle: -0.45 * turn,
                child: SizedBox(
                  width: 78,
                  height: 50,
                  child: Image.asset(
                    '${groveTrailAssets}latch.webp',
                    cacheWidth: 200,
                    fit: BoxFit.contain,
                    excludeFromSemantics: true,
                    errorBuilder: (_, _, _) => const SizedBox.shrink(),
                  ),
                ),
              ),
            ),
          ),
        ),
    ];
  }

  /// Station 2 — Carved honey-teak panel riding along grounded mossy timber
  /// posts and slim brass-tipped rails across the sunlit riverbank.
  List<Widget> _riverbankSlider(double t) {
    Widget post() => Container(
      width: 10,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xff4a2d1b), Color(0xff7d5030), Color(0xff3c2313)],
        ),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: groveGold.withValues(alpha: 0.45),
          width: 0.8,
        ),
      ),
    );
    return [
      // Grounded left & right timber posts anchoring rails into the grassy bank
      Positioned(left: 16, top: 14, bottom: 18, child: post()),
      Positioned(right: 16, top: 14, bottom: 18, child: post()),
      Positioned(
        left: 22,
        right: 22,
        top: 18,
        bottom: 42,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: Stack(
            fit: StackFit.expand,
            children: [
              FractionalTranslation(
                translation: Offset(t * 1.04, 0),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.asset(
                      '${_kGroveAssets}wooden_slider_door.webp',
                      cacheWidth: 720,
                      fit: BoxFit.cover,
                      excludeFromSemantics: true,
                      errorBuilder: (_, _, _) => const SizedBox.shrink(),
                    ),
                    // Soft left shadow rim giving natural wood-plank depth
                    Positioned(
                      left: 0,
                      top: 0,
                      bottom: 0,
                      width: 14,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              Colors.black.withValues(alpha: 0.36),
                              Colors.transparent,
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              // Slim natural upper and lower brass-tipped guide rails
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: 7,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [
                        Color(0xff5b371e),
                        Color(0xff9a6739),
                        Color(0xff5b371e),
                      ],
                    ),
                    border: Border(
                      bottom: BorderSide(
                        color: groveGold.withValues(alpha: 0.65),
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                height: 7,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [
                        Color(0xff5b371e),
                        Color(0xff9a6739),
                        Color(0xff5b371e),
                      ],
                    ),
                    border: Border(
                      top: BorderSide(color: groveGold.withValues(alpha: 0.65)),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      // Floating carved amber knob riding along a slender brass groove
      Positioned(
        left: 34,
        right: 34,
        bottom: 66,
        child: LayoutBuilder(
          builder: (_, bounds) {
            final travel = math.max(0.0, bounds.maxWidth - 54);
            final x = travel * t;
            return SizedBox(
              height: 54,
              child: Stack(
                alignment: Alignment.centerLeft,
                children: [
                  Container(
                    height: 10,
                    decoration: BoxDecoration(
                      color: const Color(0xb82e180b),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: groveGoldBright.withValues(alpha: 0.72),
                        width: 1.2,
                      ),
                    ),
                  ),
                  Positioned(
                    left: x,
                    child: DecoratedBox(
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Color(0x881a0c04),
                            blurRadius: 10,
                            offset: Offset(0, 4),
                          ),
                        ],
                      ),
                      child: SizedBox(
                        width: 54,
                        height: 54,
                        child: Image.asset(
                          '${groveTrailAssets}knob.webp',
                          cacheWidth: 140,
                          fit: BoxFit.contain,
                          excludeFromSemantics: true,
                          errorBuilder: (_, _, _) => const SizedBox.shrink(),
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
    ];
  }

  /// Station 3 — Verdigris-copper fern leaf screen hinged naturally inside the
  /// scalloped sandstone meadow arch (NO dark box!).
  List<Widget> _meadowScreen(double t) {
    return [
      Positioned.fill(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(32, 18, 32, 36),
          child: Transform(
            alignment: Alignment.centerLeft,
            transform: Matrix4.identity()
              ..setEntry(3, 2, 0.0020)
              ..rotateY(-t * 1.48),
            child: Image.asset(
              '${groveTrailAssets}screen.webp',
              cacheWidth: 640,
              fit: BoxFit.contain,
              excludeFromSemantics: true,
              errorBuilder: (_, _, _) => const SizedBox.shrink(),
            ),
          ),
        ),
      ),
    ];
  }

  /// Station 4 — Two-depth parallax painted banyan foliage curtains draping
  /// across the luminous upper canopy (NO black backdrop!).
  List<Widget> _canopyCurtains(double t) {
    final veilFade = (1.0 - t * 1.32).clamp(0.0, 1.0);
    return [
      Positioned.fill(
        child: ShaderMask(
          shaderCallback: (rect) => const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Colors.white, Colors.white, Colors.transparent],
            stops: [0.0, 0.72, 1.0],
          ).createShader(rect),
          blendMode: BlendMode.dstIn,
          child: ClipRect(
            child: Stack(
              fit: StackFit.expand,
              children: [
                // Midground soft-parallax leafy veil (0.58x speed)
                if (veilFade > 0.01)
                  Opacity(
                    opacity: veilFade,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          child: FractionalTranslation(
                            translation: Offset(-t * 0.72, -t * 0.03),
                            child: Transform.flip(
                              flipX: true,
                              child: Image.asset(
                                '${_kGroveAssets}foliage_curtain_left.webp',
                                height: double.infinity,
                                cacheWidth: 520,
                                fit: BoxFit.cover,
                                alignment: Alignment.centerLeft,
                                excludeFromSemantics: true,
                                errorBuilder: (_, _, _) =>
                                    const SizedBox.shrink(),
                              ),
                            ),
                          ),
                        ),
                        Expanded(
                          child: FractionalTranslation(
                            translation: Offset(t * 0.72, -t * 0.03),
                            child: Image.asset(
                              '${_kGroveAssets}foliage_curtain_left.webp',
                              height: double.infinity,
                              cacheWidth: 520,
                              fit: BoxFit.cover,
                              alignment: Alignment.centerLeft,
                              excludeFromSemantics: true,
                              errorBuilder: (_, _, _) =>
                                  const SizedBox.shrink(),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                // Foreground banyan arches parting faster (1.0x speed) with lift
                Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: FractionalTranslation(
                        translation: Offset(-t * 1.12, -t * 0.06),
                        child: Transform.rotate(
                          angle: -t * 0.16,
                          alignment: Alignment.topLeft,
                          child: Image.asset(
                            '${_kGroveAssets}foliage_curtain_left.webp',
                            height: double.infinity,
                            cacheWidth: 520,
                            fit: BoxFit.cover,
                            alignment: Alignment.centerLeft,
                            excludeFromSemantics: true,
                            errorBuilder: (_, _, _) => const SizedBox.shrink(),
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: FractionalTranslation(
                        translation: Offset(t * 1.12, -t * 0.06),
                        child: Transform.rotate(
                          angle: t * 0.16,
                          alignment: Alignment.topRight,
                          child: Transform.flip(
                            flipX: true,
                            child: Image.asset(
                              '${_kGroveAssets}foliage_curtain_left.webp',
                              height: double.infinity,
                              cacheWidth: 520,
                              fit: BoxFit.cover,
                              alignment: Alignment.centerLeft,
                              excludeFromSemantics: true,
                              errorBuilder: (_, _, _) =>
                                  const SizedBox.shrink(),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    ];
  }
}

/// Ordinary animal illustration rendered seamlessly inside its natural habitat
/// with soft sunlit bloom, grounded placement, and interactive anatomy hotspot
/// ring (ZERO cream rectangular box or card border).
class _AnimalInHabitat extends StatelessWidget {
  const _AnimalInHabitat({
    required this.record,
    required this.config,
    required this.languageCode,
    required this.cacheWidth,
    required this.ambient,
    required this.showSpotlight,
    required this.reducedMotion,
    this.lensPos,
    this.onLensDrag,
    this.onTap,
  });

  final BanyanGroveRecord record;
  final GroveStationConfig config;
  final String languageCode;
  final int cacheWidth;
  final Animation<double> ambient;
  final bool showSpotlight;
  final bool reducedMotion;
  final Offset? lensPos;
  final ValueChanged<Offset>? onLensDrag;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final content = Center(
      child: AspectRatio(
        aspectRatio: record.aspectRatio,
        child: LayoutBuilder(
          builder: (context, bounds) {
            final spotX = (record.spotlight.dx * bounds.maxWidth - 27)
                .clamp(0.0, math.max(0.0, bounds.maxWidth - 54))
                .toDouble();
            final spotY = (record.spotlight.dy * bounds.maxHeight - 27)
                .clamp(0.0, math.max(0.0, bounds.maxHeight - 54))
                .toDouble();
            final activeLens = lensPos;
            final lensX =
                ((activeLens?.dx ?? record.spotlight.dx) * bounds.maxWidth - 30)
                    .clamp(0.0, math.max(0.0, bounds.maxWidth - 60));
            final lensY =
                ((activeLens?.dy ?? record.spotlight.dy) * bounds.maxHeight -
                        30)
                    .clamp(0.0, math.max(0.0, bounds.maxHeight - 60));
            final distToFeature = activeLens == null
                ? 999.0
                : (activeLens - record.spotlight).distance;
            final featureLit = showSpotlight || distToFeature < 0.16;

            return GestureDetector(
              behavior: HitTestBehavior.translucent,
              onPanUpdate:
                  onLensDrag == null ||
                      bounds.maxWidth <= 0 ||
                      bounds.maxHeight <= 0
                  ? null
                  : (d) => onLensDrag!(
                      Offset(
                        (d.localPosition.dx / bounds.maxWidth).clamp(
                          0.05,
                          0.95,
                        ),
                        (d.localPosition.dy / bounds.maxHeight).clamp(
                          0.05,
                          0.95,
                        ),
                      ),
                    ),
              child: Stack(
                fit: StackFit.expand,
                clipBehavior: Clip.none,
                children: [
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: RadialGradient(
                        colors: [
                          const Color(0xfffffaea).withValues(alpha: 0.36),
                          const Color(0xfffff2cd).withValues(alpha: 0.10),
                          Colors.transparent,
                        ],
                        stops: const [0.0, 0.54, 0.90],
                        radius: 0.96,
                      ),
                    ),
                  ),
                  // Gentle breathing idle motion anchored at feet (never distorts anatomy)
                  AnimatedBuilder(
                    animation: ambient,
                    builder: (_, child) {
                      final breathe =
                          (reducedMotion ||
                              config.idleMotion !=
                                  EmblemIdleMotion.gentleBreathing)
                          ? 1.0
                          : 1.0 +
                                0.014 *
                                    math.sin(ambient.value * math.pi * 2 * 1.1);
                      return Transform.scale(
                        scaleX: 1.0,
                        scaleY: breathe,
                        alignment: Alignment.bottomCenter,
                        child: child,
                      );
                    },
                    child: Image.asset(
                      record.assetPath,
                      cacheWidth: cacheWidth,
                      fit: BoxFit.contain,
                      semanticLabel: groveText(record.lanchhana, languageCode),
                      errorBuilder: (_, _, _) => Center(
                        child: Text(
                          groveText(record.lanchhana, languageCode),
                          style: const TextStyle(
                            color: grovePaper,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ),
                  // Movable discovery lens ring (drag anywhere OR tap hotspot!)
                  if (onTap != null)
                    Positioned(
                      left: activeLens != null ? lensX.toDouble() : spotX,
                      top: activeLens != null ? lensY.toDouble() : spotY,
                      child: IgnorePointer(
                        child: AnimatedScale(
                          scale: featureLit ? 1.08 : 0.78,
                          duration: reducedMotion
                              ? Duration.zero
                              : const Duration(milliseconds: 260),
                          curve: Curves.easeOutBack,
                          child: Container(
                            width: activeLens != null ? 60 : 54,
                            height: activeLens != null ? 60 : 54,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              boxShadow: const [
                                BoxShadow(
                                  color: Color(0x5509180e),
                                  blurRadius: 8,
                                  offset: Offset(0, 3),
                                ),
                              ],
                              border: Border.all(
                                color: featureLit
                                    ? groveGoldBright
                                    : groveGoldBright.withValues(alpha: 0.78),
                                width: featureLit ? 3.2 : 2.0,
                              ),
                              color: featureLit
                                  ? const Color(0x28ffd878)
                                  : const Color(0x46102a1d),
                            ),
                            child: activeLens != null
                                ? ClipOval(
                                    child: Stack(
                                      clipBehavior: Clip.hardEdge,
                                      children: [
                                        Positioned(
                                          left: -lensX.toDouble(),
                                          top: -lensY.toDouble(),
                                          width: bounds.maxWidth,
                                          height: bounds.maxHeight,
                                          child: Transform.scale(
                                            scale: 1.55,
                                            alignment: Alignment(
                                              (lensX + 30) *
                                                      2 /
                                                      bounds.maxWidth -
                                                  1,
                                              (lensY + 30) *
                                                      2 /
                                                      bounds.maxHeight -
                                                  1,
                                            ),
                                            child: Image.asset(
                                              record.assetPath,
                                              cacheWidth: cacheWidth,
                                              fit: BoxFit.contain,
                                              excludeFromSemantics: true,
                                              errorBuilder: (_, _, _) =>
                                                  const SizedBox.shrink(),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  )
                                : featureLit
                                ? null
                                : const Icon(
                                    Icons.search_rounded,
                                    size: 20,
                                    color: groveGoldBright,
                                  ),
                          ),
                        ),
                      ),
                    ),
                  if (featureLit)
                    Positioned(
                      right: 4,
                      bottom: 4,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 13,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xd8102a1d),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: groveGoldBright),
                        ),
                        child: Text(
                          groveText(record.featureLabel, languageCode),
                          style: const TextStyle(
                            color: groveGoldBright,
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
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

    if (onTap == null) return content;
    return Semantics(
      button: true,
      label: groveText(record.featureHint, languageCode),
      child: GestureDetector(onTap: onTap, child: content),
    );
  }
}

class _ContactShadowPainter extends CustomPainter {
  const _ContactShadowPainter({required this.alpha});
  final double alpha;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final rx = size.width * 0.48;
    final ry = size.height * 0.42;
    if (rx <= 0 || ry <= 0) return;
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.scale(1.0, ry / rx);
    final paint = Paint()
      ..shader = RadialGradient(
        colors: [
          const Color(0xff142611).withValues(alpha: alpha),
          const Color(0xff142611).withValues(alpha: alpha * 0.42),
          Colors.transparent,
        ],
        stops: const [0.0, 0.52, 1.0],
      ).createShader(Rect.fromCircle(center: Offset.zero, radius: rx));
    canvas.drawCircle(Offset.zero, rx, paint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _ContactShadowPainter old) => old.alpha != alpha;
}

/// Touch-responsive riverbank water zone (Station 2): tapping anywhere on the
/// turquoise stream spawns gentle concentric sunlit ripple rings (Ahimsa-safe
/// environmental feedback, never intercepts controls above the water band).
class InteractiveWaterRippleZone extends StatefulWidget {
  const InteractiveWaterRippleZone({
    super.key,
    required this.reducedMotion,
    this.semanticsLabel = 'River water',
  });

  final bool reducedMotion;
  final String semanticsLabel;

  @override
  State<InteractiveWaterRippleZone> createState() =>
      _InteractiveWaterRippleZoneState();
}

class _InteractiveWaterRippleZoneState extends State<InteractiveWaterRippleZone>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ripple = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 950),
  );
  Offset _origin = const Offset(0.5, 0.5);

  void _spawn(TapDownDetails d, Size size) {
    if (size.width <= 0 || size.height <= 0 || widget.reducedMotion) return;
    _origin = Offset(
      (d.localPosition.dx / size.width).clamp(0.08, 0.92),
      (d.localPosition.dy / size.height).clamp(0.15, 0.85),
    );
    _ripple.forward(from: 0.0);
  }

  @override
  void dispose() {
    _ripple.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (_, bounds) {
        final sz = Size(bounds.maxWidth, bounds.maxHeight);
        return GestureDetector(
          behavior: HitTestBehavior.translucent,
          excludeFromSemantics: true,
          onTapDown: (d) => _spawn(d, sz),
          child: RepaintBoundary(
            child: AnimatedBuilder(
              animation: _ripple,
              builder: (_, _) => CustomPaint(
                painter: _WaterTouchRipplePainter(
                  t: _ripple.value,
                  origin: _origin,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _WaterTouchRipplePainter extends CustomPainter {
  const _WaterTouchRipplePainter({required this.t, required this.origin});
  final double t;
  final Offset origin;

  @override
  void paint(Canvas canvas, Size size) {
    if (t <= 0 || t >= 1 || size.isEmpty) return;
    final c = Offset(origin.dx * size.width, origin.dy * size.height);
    for (var ring = 0; ring < 2; ring++) {
      final rt = ((t - ring * 0.22) / 0.78).clamp(0.0, 1.0);
      if (rt <= 0) continue;
      final alpha = (1.0 - rt) * 0.62;
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0 * (1.0 - rt * 0.5)
        ..color = const Color(0xfffff9e2).withValues(alpha: alpha);
      canvas.drawOval(
        Rect.fromCenter(center: c, width: 24 + rt * 116, height: 10 + rt * 40),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _WaterTouchRipplePainter old) =>
      old.t != t || old.origin != origin;
}

/// A closed reveal exposes no part of the illustration at any aspect ratio.
class _ObservationAperture extends CustomClipper<Path> {
  const _ObservationAperture(this.progress);

  final double progress;

  @override
  Path getClip(Size size) {
    final area = Rect.fromCenter(
      center: size.center(Offset.zero),
      width: size.width * progress,
      height: size.height,
    );
    return Path()..addRRect(
      RRect.fromRectAndRadius(
        area,
        Radius.circular(math.min(area.width * 0.28, 28) * (1 - progress)),
      ),
    );
  }

  @override
  bool shouldReclip(_ObservationAperture oldClipper) =>
      oldClipper.progress != progress;
}
