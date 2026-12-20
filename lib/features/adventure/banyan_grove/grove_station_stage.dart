import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';

import 'grove_atmosphere.dart';
import 'grove_content.dart';

const String _kGroveAssets = 'assets/adventure/banyan_grove/';

/// Maps each of the four candidate stations to its unique sunlit 2.5D
/// environmental background plate under `assets/adventure/banyan_grove/`.
String groveStationBgAsset(BanyanGroveRecord record) => switch (record.mechanic) {
  StationMechanic.copperShutters => '${_kGroveAssets}bg_banyan_arch.webp',
  StationMechanic.woodenSlider => '${_kGroveAssets}bg_riverside_bank.webp',
  StationMechanic.copperScreen => '${_kGroveAssets}bg_meadow_arch.webp',
  StationMechanic.foliageCanopy => '${_kGroveAssets}bg_woodland_canopy.webp',
};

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
          builder: (_, _) => CustomPaint(
            painter: _RiverShimmerPainter(animation.value),
          ),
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
  bool _animating = false;
  bool _dragging = false;
  double _dragSign = 0.0; // Locks opening polarity per gesture (prevents left-drag oscillation!)

  @override
  void didUpdateWidget(covariant InteractiveStationViewport oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.record.id != widget.record.id) {
      _animating = false;
      _dragging = false;
      _open.value = widget.revealed ? 1.0 : 0.0;
    } else if (widget.revealed && _open.value < 1.0 && !_animating) {
      _open.value = 1.0;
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
    if (_animating || widget.revealed) return;
    if (_reduce) {
      _open.value = 1.0;
      widget.onRevealed();
      return;
    }
    _animating = true;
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
      if (mounted) widget.onRevealed();
    } on TickerCanceled {
      // Interrupted safely.
    } finally {
      _animating = false;
    }
  }

  void _onDragStart() {
    if (widget.revealed || _reduce) return;
    _open.stop();
    _animating = false;
    _dragging = true;
    _dragSign = 0.0;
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
    _animating = true;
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
      // Interrupted safely by user re-grab.
    } finally {
      _animating = false;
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
              child: SingleChildScrollView(child: widget.lowerContent),
            ),
          ],
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, bounds) {
        final desired = (bounds.maxHeight * (widget.revealed ? 0.50 : 0.56))
            .clamp(160.0, 440.0);
        final stageHeight = math.min(bounds.maxHeight, desired);
        return Column(
          children: [
            SizedBox(
              height: stageHeight,
              width: double.infinity,
              child: stage,
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 14),
                child: widget.lowerContent,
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
    final animalOpacity = widget.revealed
        ? 1.0
        : ((t - 0.14) / 0.56).clamp(0.0, 1.0);
    final animalScale = widget.revealed
        ? 1.0
        : 0.92 + 0.08 * Curves.easeOutCubic.transform(t.clamp(0.0, 1.0));

    final interactive = LayoutBuilder(
      builder: (context, bounds) {
        final span = math.max(bounds.maxWidth * 0.58, 160.0);
        return Stack(
          fit: StackFit.expand,
          clipBehavior: Clip.none,
          children: [
            // 1. Soft grounded contact shadow + sunlit aura (zero rectangular card!)
            if (animalOpacity > 0.02)
              Opacity(
                opacity: animalOpacity,
                child: Align(
                  alignment: Alignment(
                    0,
                    mechanic == StationMechanic.foliageCanopy ? 0.50 : 0.72,
                  ),
                  child: Container(
                    width: math.min(bounds.maxWidth * 0.62, 260),
                    height: 36,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(100),
                      gradient: RadialGradient(
                        colors: [
                          const Color(0xff1b2b14).withValues(
                            alpha: mechanic == StationMechanic.foliageCanopy
                                ? 0.24
                                : 0.42,
                          ),
                          Colors.transparent,
                        ],
                        radius: 0.95,
                      ),
                    ),
                  ),
                ),
              ),
            // 2. High-res ordinary animal standing directly in the sunlit clearing
            if (animalOpacity > 0.01)
              Positioned.fill(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    widget.wide ? 12 : 18,
                    widget.revealed ? 8 : 16,
                    widget.wide ? 12 : 18,
                    mechanic == StationMechanic.foliageCanopy ? 18 : 10,
                  ),
                  child: Opacity(
                    opacity: animalOpacity,
                    child: Transform.scale(
                      scale: animalScale,
                      child: DiscoveryRipple(
                        active: widget.revealed && !widget.spotlight,
                        reducedMotion: _reduce,
                        child: _AnimalInHabitat(
                          record: rec,
                          languageCode: widget.languageCode,
                          cacheWidth: cacheW,
                          showSpotlight: widget.revealed && widget.spotlight,
                          reducedMotion: _reduce,
                          onTap: widget.revealed
                              ? widget.onToggleSpotlight
                              : null,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            // 3. Direct-manipulation environmental mechanism (NO outer cabinet box!)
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
                  onHorizontalDragStart: (_) => _onDragStart(),
                  onHorizontalDragUpdate: (d) =>
                      _onDragUpdate(d.delta.dx, span),
                  onHorizontalDragEnd: (d) =>
                      _onDragEnd(d.velocity.pixelsPerSecond.dx, span),
                  onHorizontalDragCancel: _onDragCancel,
                  child: Stack(
                    fit: StackFit.expand,
                    clipBehavior: Clip.none,
                    children: switch (mechanic) {
                      StationMechanic.copperShutters => _leafShutters(t),
                      StationMechanic.woodenSlider => _riverbankSlider(t),
                      StationMechanic.copperScreen => _meadowScreen(t),
                      StationMechanic.foliageCanopy => _canopyCurtains(t),
                    },
                  ),
                ),
              ),
            // 4. Floating sleek translucent drag/tap affordance pill (only when closed)
            if (!widget.revealed && t < 0.24)
              Positioned(
                left: 16,
                right: 16,
                bottom: 8,
                child: IgnorePointer(
                  child: Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xc8122b1e),
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(
                          color: groveGoldBright.withValues(alpha: 0.72),
                        ),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x4406150c),
                            blurRadius: 12,
                            offset: Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            mechanic == StationMechanic.woodenSlider
                                ? Icons.swipe_right_rounded
                                : Icons.swipe_rounded,
                            color: groveGoldBright,
                            size: 18,
                          ),
                          const SizedBox(width: 7),
                          Flexible(
                            child: Text(
                              prompt,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: grovePaper,
                                fontWeight: FontWeight.w700,
                                fontSize: 13.5,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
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
                  ),
                ),
              ),
            ),
          ),
        ),
    ];
  }

  /// Station 2 — Carved honey-teak panel riding along slim open-air bamboo-and-
  /// brass rails right across the sparkling sunlit riverbank (NO cabinet box!).
  List<Widget> _riverbankSlider(double t) {
    return [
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
                      colors: [Color(0xff5b371e), Color(0xff9a6739), Color(0xff5b371e)],
                    ),
                    border: Border(
                      bottom: BorderSide(color: groveGold.withValues(alpha: 0.65)),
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
                      colors: [Color(0xff5b371e), Color(0xff9a6739), Color(0xff5b371e)],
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
            colors: [
              Colors.white,
              Colors.white,
              Colors.transparent,
            ],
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
                          errorBuilder: (_, _, _) =>
                              const SizedBox.shrink(),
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
    required this.languageCode,
    required this.cacheWidth,
    required this.showSpotlight,
    required this.reducedMotion,
    this.onTap,
  });

  final BanyanGroveRecord record;
  final String languageCode;
  final int cacheWidth;
  final bool showSpotlight;
  final bool reducedMotion;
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
            return Stack(
              fit: StackFit.expand,
              clipBehavior: Clip.none,
              children: [
                // Subtle sunlit mist halo directly behind the silhouette so it reads
                // effortlessly over foliage while blending naturally into daylight.
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      colors: [
                        const Color(0xfffffaea).withValues(alpha: 0.42),
                        const Color(0xfffff2cd).withValues(alpha: 0.14),
                        Colors.transparent,
                      ],
                      stops: const [0.0, 0.52, 0.90],
                      radius: 0.96,
                    ),
                  ),
                ),
                Image.asset(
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
                if (onTap != null)
                  Positioned(
                    left: spotX,
                    top: spotY,
                    child: IgnorePointer(
                      child: AnimatedScale(
                        scale: showSpotlight ? 1.0 : 0.72,
                        duration: reducedMotion
                            ? Duration.zero
                            : const Duration(milliseconds: 280),
                        curve: Curves.easeOutBack,
                        child: Container(
                          width: 54,
                          height: 54,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: showSpotlight
                                  ? groveAmber
                                  : groveGoldBright.withValues(alpha: 0.78),
                              width: showSpotlight ? 3.2 : 1.9,
                            ),
                            color: showSpotlight
                                ? const Color(0x36ffd273)
                                : const Color(0x22fff6dc),
                          ),
                          child: showSpotlight
                              ? null
                              : const Icon(
                                  Icons.search_rounded,
                                  size: 20,
                                  color: groveInk,
                                ),
                        ),
                      ),
                    ),
                  ),
                if (showSpotlight)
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
