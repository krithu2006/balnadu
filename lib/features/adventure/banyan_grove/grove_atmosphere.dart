import 'dart:math' as math;

import 'package:flutter/material.dart';

const groveInk = Color(0xff10261c);
const groveDeepForest = Color(0xff0b1b13);
const groveTeak = Color(0xff4a2d1b);
const groveTeakMid = Color(0xff6b4227);
const groveTeakLight = Color(0xff8e5d38);
const groveCopper = Color(0xff9e5d2c);
const groveVerdigris = Color(0xff2e5c4a);
const grovePaper = Color(0xfffff5e0);
const groveParchment = Color(0xfffaf0d9);
const groveParchmentDeep = Color(0xffecdab2);
const groveGold = Color(0xffefc070);
const groveGoldBright = Color(0xffffe2a4);
const groveAmber = Color(0xffcf822b);
const groveMoss = Color(0xff204231);
const groveTrailAssets = 'assets/adventure/butterfly_trail/';

/// Subtle diagonal morning sunlight shafts drifting softly across the canopy.
/// Uses gradient polygons without expensive blur filters so frame cost stays low.
class SunbeamShaftsLayer extends StatelessWidget {
  const SunbeamShaftsLayer({
    super.key,
    required this.animation,
    required this.enabled,
    this.intensity = 1.0,
  });

  final Animation<double> animation;
  final bool enabled;
  final double intensity;

  @override
  Widget build(BuildContext context) {
    if (!enabled) return const SizedBox.shrink();
    return IgnorePointer(
      child: RepaintBoundary(
        child: AnimatedBuilder(
          animation: animation,
          builder: (_, _) => CustomPaint(
            painter: _SunbeamPainter(animation.value, intensity),
          ),
        ),
      ),
    );
  }
}

class _SunbeamPainter extends CustomPainter {
  const _SunbeamPainter(this.t, this.intensity);
  final double t;
  final double intensity;

  @override
  void paint(Canvas canvas, Size size) {
    final waveA = 0.5 + 0.5 * math.sin(t * math.pi * 2);
    final waveB = 0.5 + 0.5 * math.cos(t * math.pi * 2 + 1.1);

    void drawBeam(double topX, double widthTop, double slant, double alpha) {
      final path = Path()
        ..moveTo(size.width * topX, 0)
        ..lineTo(size.width * (topX + widthTop), 0)
        ..lineTo(size.width * (topX + widthTop + slant), size.height * 0.85)
        ..lineTo(size.width * (topX + slant - 0.04), size.height * 0.85)
        ..close();
      final rect = Offset.zero & size;
      final paint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            groveGoldBright.withValues(alpha: alpha * intensity),
            groveGold.withValues(alpha: alpha * 0.45 * intensity),
            Colors.transparent,
          ],
          stops: const [0.0, 0.48, 1.0],
        ).createShader(rect);
      canvas.drawPath(path, paint);
    }

    drawBeam(0.18, 0.14, 0.24, 0.06 + waveA * 0.05);
    drawBeam(0.56, 0.11, 0.22, 0.05 + waveB * 0.045);
    drawBeam(0.79, 0.09, 0.18, 0.04 + waveA * 0.035);
  }

  @override
  bool shouldRepaint(covariant _SunbeamPainter old) =>
      old.t != t || old.intensity != intensity;
}

/// Drifting warm golden pollen motes isolated inside a [RepaintBoundary].
class AmbientPollenLayer extends StatelessWidget {
  const AmbientPollenLayer({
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
          builder: (_, _) => CustomPaint(painter: _PollenPainter(animation.value)),
        ),
      ),
    );
  }
}

class _PollenPainter extends CustomPainter {
  const _PollenPainter(this.t);
  final double t;

  static const _seeds = <(double, double, double, double)>[
    (0.12, 0.20, 2.3, 0.3),
    (0.29, 0.37, 1.8, 1.2),
    (0.52, 0.17, 2.7, 2.1),
    (0.71, 0.30, 1.9, 3.0),
    (0.86, 0.47, 2.4, 4.2),
    (0.22, 0.61, 1.7, 5.1),
    (0.63, 0.56, 2.1, 0.9),
    (0.41, 0.71, 1.6, 3.7),
    (0.78, 0.74, 2.0, 2.6),
    (0.16, 0.44, 1.5, 4.8),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final haloPaint = Paint()..style = PaintingStyle.fill;
    final corePaint = Paint()..style = PaintingStyle.fill;
    for (final (bx, by, r, phase) in _seeds) {
      final angle = t * math.pi * 2 + phase;
      final x = size.width * bx + math.sin(angle) * 16;
      final y = size.height * by + math.cos(angle * 0.85) * 12;
      final alpha = 0.14 + 0.26 * (0.5 + 0.5 * math.sin(angle * 1.4));
      haloPaint.color = groveGold.withValues(alpha: alpha * 0.38);
      corePaint.color = groveGoldBright.withValues(alpha: alpha);
      canvas.drawCircle(Offset(x, y), r * 2.4, haloPaint);
      canvas.drawCircle(Offset(x, y), r, corePaint);
    }
  }

  @override
  bool shouldRepaint(covariant _PollenPainter old) => old.t != t;
}

/// Ordinary nature butterfly guide that flies along a graceful curved quadratic
/// Bézier arc between normalized forest anchors, banking naturally into turns
/// with faster wing beats while airborne.
class CurvedButterflyGuide extends StatefulWidget {
  const CurvedButterflyGuide({
    super.key,
    required this.anchor,
    required this.flutter,
    required this.reducedMotion,
    this.size = 56,
  });

  final Offset anchor;
  final Animation<double> flutter;
  final bool reducedMotion;
  final double size;

  @override
  State<CurvedButterflyGuide> createState() => _CurvedButterflyGuideState();
}

class _CurvedButterflyGuideState extends State<CurvedButterflyGuide>
    with SingleTickerProviderStateMixin {
  late final AnimationController _flight = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 820),
    value: 1.0,
  );
  late Offset _from = widget.anchor;
  late Offset _to = widget.anchor;

  @override
  void didUpdateWidget(covariant CurvedButterflyGuide oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.anchor != widget.anchor) {
      _from = _currentAnchor(_flight.value);
      _to = widget.anchor;
      if (widget.reducedMotion) {
        _flight.value = 1.0;
      } else {
        _flight.forward(from: 0.0);
      }
    }
  }

  Offset _currentAnchor(double rawT) {
    final t = Curves.easeInOutCubic.transform(rawT.clamp(0.0, 1.0));
    final mid = Offset(
      (_from.dx + _to.dx) / 2,
      math.min(_from.dy, _to.dy) - 0.11,
    );
    final inv = 1 - t;
    return Offset(
      inv * inv * _from.dx + 2 * inv * t * mid.dx + t * t * _to.dx,
      inv * inv * _from.dy + 2 * inv * t * mid.dy + t * t * _to.dy,
    );
  }

  @override
  void dispose() {
    _flight.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: Listenable.merge([_flight, widget.flutter]),
        builder: (_, child) {
          final pos = widget.reducedMotion
              ? widget.anchor
              : _currentAnchor(_flight.value);
          final traveling = !widget.reducedMotion && _flight.value < 0.99;
          final phase = widget.reducedMotion
              ? 0.0
              : widget.flutter.value * math.pi * 2;
          final bobY = widget.reducedMotion ? 0.0 : math.sin(phase * 1.3) * 6.0;
          final wingSpeed = traveling ? 9.0 : 4.5;
          final wing = widget.reducedMotion
              ? 1.0
              : 1.0 - 0.28 * math.pow(math.sin(phase * wingSpeed), 2);
          final tilt = widget.reducedMotion
              ? 0.0
              : (traveling
                    ? (_to.dx >= _from.dx ? 0.18 : -0.18) *
                          math.sin(_flight.value * math.pi)
                    : math.sin(phase * 0.65) * 0.11);
          return Align(
            alignment: Alignment(pos.dx * 2 - 1, pos.dy * 2 - 1),
            child: IgnorePointer(
              child: Transform.translate(
                offset: Offset(0, bobY),
                child: Transform.rotate(
                  angle: tilt,
                  child: Transform.scale(scaleX: wing, child: child),
                ),
              ),
            ),
          );
        },
        child: SizedBox(
          width: widget.size,
          height: widget.size,
          child: Image.asset(
            '${groveTrailAssets}butterfly.webp',
            cacheWidth: 180,
            fit: BoxFit.contain,
            excludeFromSemantics: true,
            errorBuilder: (_, _, _) => const SizedBox.shrink(),
          ),
        ),
      ),
    );
  }
}

/// Subtle one-shot golden botanical ring ripple when an animal or match is
/// discovered. Non-blocking, calm, and automatically disabled under reduced
/// motion.
class DiscoveryRipple extends StatelessWidget {
  const DiscoveryRipple({
    super.key,
    required this.active,
    required this.child,
    this.reducedMotion = false,
  });

  final bool active;
  final Widget child;
  final bool reducedMotion;

  @override
  Widget build(BuildContext context) {
    if (!active || reducedMotion) return child;
    return TweenAnimationBuilder<double>(
      key: ValueKey(active),
      tween: Tween<double>(begin: 0.0, end: 1.0),
      duration: const Duration(milliseconds: 780),
      curve: Curves.easeOutCubic,
      builder: (_, t, inner) => CustomPaint(
        painter: _RipplePainter(t),
        child: inner,
      ),
      child: child,
    );
  }
}

class _RipplePainter extends CustomPainter {
  const _RipplePainter(this.t);
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    if (t <= 0 || t >= 1) return;
    final center = Offset(size.width / 2, size.height / 2);
    final maxR = math.max(size.width, size.height) * 0.56;
    final alpha = (1.0 - t) * 0.45;
    final ringPaint = Paint()
      ..color = groveGoldBright.withValues(alpha: alpha)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0 * (1.0 - t * 0.6);
    canvas.drawCircle(center, maxR * (0.45 + t * 0.55), ringPaint);

    // 8 quiet radiating pollen flecks
    final fleckPaint = Paint()
      ..color = groveGoldBright.withValues(alpha: alpha * 1.15);
    for (var i = 0; i < 8; i++) {
      final a = i * math.pi / 4 + 0.25;
      final r = maxR * (0.42 + t * 0.62);
      canvas.drawCircle(
        Offset(center.dx + math.cos(a) * r, center.dy + math.sin(a) * r),
        3.2 * (1.0 - t * 0.5),
        fleckPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _RipplePainter old) => old.t != t;
}
