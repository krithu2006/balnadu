import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Layered animated waterfall shimmer, lotus pond ripples, drifting petals,
/// butterflies, and foreground botanical framing for Adventure World.
///
/// Animations pause automatically when [TickerMode] is disabled or when
/// [reducedMotion] is true, falling back to a calm static composition.
class AdventureWorldAtmosphere extends StatefulWidget {
  const AdventureWorldAtmosphere({
    super.key,
    required this.reducedMotion,
    required this.isDark,
    required this.scrollOffset,
    this.highlightedCenter,
    this.highlightedColor,
  });

  final bool reducedMotion;
  final bool isDark;
  final ValueNotifier<double> scrollOffset;
  final Offset? highlightedCenter;
  final Color? highlightedColor;

  @override
  State<AdventureWorldAtmosphere> createState() =>
      _AdventureWorldAtmosphereState();
}

class _AdventureWorldAtmosphereState extends State<AdventureWorldAtmosphere>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 12),
  );
  late final Listenable _repaint = Listenable.merge([
    _controller,
    widget.scrollOffset,
  ]);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncTicker();
  }

  @override
  void didUpdateWidget(covariant AdventureWorldAtmosphere oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.reducedMotion != widget.reducedMotion) {
      _syncTicker();
    }
  }

  void _syncTicker() {
    final active =
        !widget.reducedMotion && TickerMode.valuesOf(context).enabled;
    if (active) {
      if (!_controller.isAnimating) {
        _controller.repeat();
      }
    } else {
      if (_controller.isAnimating) {
        _controller.stop();
      }
      _controller.value = 0.25;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: IgnorePointer(
        child: CustomPaint(
          painter: _WorldAtmospherePainter(
            animation: _controller,
            scrollOffset: widget.scrollOffset,
            repaint: _repaint,
            isDark: widget.isDark,
            reducedMotion: widget.reducedMotion,
            highlightedCenter: widget.highlightedCenter,
            highlightedColor: widget.highlightedColor,
          ),
        ),
      ),
    );
  }
}

class _WorldAtmospherePainter extends CustomPainter {
  _WorldAtmospherePainter({
    required this.animation,
    required this.scrollOffset,
    required Listenable repaint,
    required this.isDark,
    required this.reducedMotion,
    this.highlightedCenter,
    this.highlightedColor,
  }) : super(repaint: repaint);

  final Animation<double> animation;
  final ValueNotifier<double> scrollOffset;
  final bool isDark;
  final bool reducedMotion;
  final Offset? highlightedCenter;
  final Color? highlightedColor;

  @override
  void paint(Canvas canvas, Size size) {
    final t = animation.value;
    final parallax = reducedMotion
        ? 0.0
        : (scrollOffset.value * 0.14).clamp(-26.0, 26.0);

    // 1. Subtle interactive landmark sunlight/lantern glow.
    if (highlightedCenter case final center?) {
      final px = Offset(center.dx * size.width, center.dy * size.height);
      final radius = size.width * 0.25;
      final glowColor =
          highlightedColor ??
          (isDark ? const Color(0xFFFFCF6E) : const Color(0xFFFFE598));
      canvas.drawCircle(
        px,
        radius,
        Paint()
          ..shader = RadialGradient(
            colors: [
              glowColor.withValues(alpha: isDark ? 0.36 : 0.42),
              glowColor.withValues(alpha: 0),
            ],
          ).createShader(Rect.fromCircle(center: px, radius: radius)),
      );
    }

    final wide = size.width > size.height;
    _paintWaterfall(
      canvas,
      Rect.fromLTWH(
        size.width * (wide ? .53 : .51),
        size.height * .195,
        size.width * .026,
        size.height * .047,
      ),
      t,
      streams: 3,
    );
    // 3. Lotus pond gentle water shimmer ripples.
    _paintPondShimmer(canvas, size, t);

    // 4. Drifting petals & sun-motes / firefly lanterns.
    _paintPetalsAndMotes(canvas, size, t, parallax);

    // 5. Two delicate garden butterflies (static pose in reduced motion).
    _paintButterfly(
      canvas,
      size,
      base: Offset(size.width * 0.44, size.height * 0.56),
      t: t,
      phase: 0.0,
      wingColor: const Color(0xFFFFB74D),
      trimColor: const Color(0xFF7B3F00),
      parallax: parallax * 0.6,
    );
    _paintButterfly(
      canvas,
      size,
      base: Offset(size.width * 0.38, size.height * 0.80),
      t: t,
      phase: 0.52,
      wingColor: const Color(0xFFF48FB1),
      trimColor: const Color(0xFF6A1B4D),
      parallax: parallax * 0.85,
    );

    // 6. Soft foreground canopy leaves at upper/lower edges for depth parallax.
    _paintForegroundFoliage(canvas, size, parallax);
  }

  void _paintWaterfall(
    Canvas canvas,
    Rect area,
    double t, {
    required int streams,
  }) {
    final waterPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < streams; i++) {
      final frac = (i + 0.5) / streams;
      final x = area.left + area.width * frac;
      final phase = (t * 3 + i * 0.27) % 1.0;
      final segmentLen = area.height * 0.34;
      final startY = area.top + phase * (area.height - segmentLen * 0.4);
      final endY = math.min(area.bottom, startY + segmentLen);
      waterPaint
        ..strokeWidth = 1.6 + (i % 2) * 0.9
        ..color = (isDark ? const Color(0xFFB3E5FC) : Colors.white).withValues(
          alpha: reducedMotion ? 0.24 : 0.32 * math.sin(phase * math.pi),
        );
      canvas.drawLine(Offset(x, startY), Offset(x + 1.5, endY), waterPaint);
    }

    // Soft mist glow at waterfall base.
    final mistCenter = Offset(area.center.dx, area.bottom);
    final mistRadius = area.width * 0.65;
    canvas.drawCircle(
      mistCenter,
      mistRadius,
      Paint()
        ..shader = RadialGradient(
          colors: [
            (isDark ? const Color(0xFFB2DFDB) : Colors.white).withValues(
              alpha: 0.22,
            ),
            Colors.transparent,
          ],
        ).createShader(Rect.fromCircle(center: mistCenter, radius: mistRadius)),
    );
  }

  void _paintPondShimmer(Canvas canvas, Size size, double t) {
    final ripplePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    final y = size.width > size.height
        ? .59
        : isDark
        ? .59
        : .56;
    final ripples = [
      (.45, y, .04),
      (.54, y + .014, .032),
      (.49, y - .018, .045),
    ];
    for (var i = 0; i < ripples.length; i++) {
      final (rx, ry, rw) = ripples[i];
      final pulse = reducedMotion
          ? 0.6
          : 0.35 + 0.65 * math.sin((t * 2 * math.pi) + i * 1.4).abs();
      ripplePaint
        ..strokeWidth = 1.4
        ..color = (isDark ? const Color(0xFFFFE082) : const Color(0xFFFFF8E1))
            .withValues(alpha: 0.30 * pulse);
      final cx = size.width * rx;
      final cy = size.height * ry;
      final half = size.width * rw * 0.5;
      canvas.drawArc(
        Rect.fromCenter(center: Offset(cx, cy), width: half * 2, height: 7),
        0.15,
        math.pi - 0.3,
        false,
        ripplePaint,
      );
    }
  }

  void _paintPetalsAndMotes(
    Canvas canvas,
    Size size,
    double t,
    double parallax,
  ) {
    const seeds = [
      (0.18, 0.19, 0.04, 1.0),
      (0.62, 0.28, 0.05, -1.0),
      (0.36, 0.42, 0.03, 1.0),
      (0.81, 0.54, 0.04, -1.0),
      (0.51, 0.66, 0.05, 1.0),
      (0.29, 0.78, 0.04, -1.0),
      (0.74, 0.74, 0.03, 1.0),
    ];
    for (var i = 0; i < seeds.length; i++) {
      final (sx, sy, sway, dir) = seeds[i];
      final progress = reducedMotion ? 0.0 : (t + i * 0.14) % 1.0;
      final dx =
          size.width * sx +
          math.sin(progress * 2 * math.pi + i) * size.width * sway * dir;
      final dy =
          size.height * sy +
          (reducedMotion ? 0.0 : (progress - 0.5) * 44.0) -
          parallax * 0.45;
      final alpha = reducedMotion
          ? 0.55
          : (0.25 + 0.55 * math.sin(progress * math.pi));

      if (isDark) {
        // Warm firefly lantern glow in twilight mode.
        final glowR = 8.0 + (i % 3) * 2.5;
        canvas.drawCircle(
          Offset(dx, dy),
          glowR,
          Paint()
            ..shader =
                RadialGradient(
                  colors: [
                    const Color(0xFFFFD54F).withValues(alpha: 0.72 * alpha),
                    const Color(0xFFFFD54F).withValues(alpha: 0),
                  ],
                ).createShader(
                  Rect.fromCircle(center: Offset(dx, dy), radius: glowR),
                ),
        );
      } else {
        // Soft drifting pink/cream lotus petal.
        canvas.save();
        canvas.translate(dx, dy);
        canvas.rotate(progress * math.pi * dir + i * 0.7);
        final petal = Path()
          ..moveTo(0, -4.5)
          ..quadraticBezierTo(4.2, 0, 0, 4.5)
          ..quadraticBezierTo(-4.2, 0, 0, -4.5);
        canvas.drawPath(
          petal,
          Paint()
            ..color =
                (i.isEven ? const Color(0xFFF8BBD0) : const Color(0xFFFFE082))
                    .withValues(alpha: 0.78 * alpha),
        );
        canvas.restore();
      }
    }
  }

  void _paintButterfly(
    Canvas canvas,
    Size size, {
    required Offset base,
    required double t,
    required double phase,
    required Color wingColor,
    required Color trimColor,
    required double parallax,
  }) {
    final p = reducedMotion ? 0.0 : ((t + phase) % 1.0);
    final angle = p * 2 * math.pi;
    final pos = Offset(
      base.dx + math.sin(angle) * 24,
      base.dy + math.cos(angle * 2) * 11 - parallax,
    );
    final flap = reducedMotion
        ? 0.85
        : (0.45 + 0.55 * math.sin(t * 24 * math.pi + phase * 10).abs());
    canvas.save();
    canvas.translate(pos.dx, pos.dy);
    canvas.rotate(math.cos(angle) * 0.25);

    for (final side in [-1.0, 1.0]) {
      canvas.save();
      canvas.scale(side * flap, 1);
      final wing = Path()
        ..moveTo(0, 0)
        ..cubicTo(5, -7, 11, -5, 8.5, 1.5)
        ..cubicTo(10, 6, 4, 7.5, 0, 3)
        ..close();
      canvas.drawPath(wing, Paint()..color = wingColor.withValues(alpha: 0.9));
      canvas.drawPath(
        wing,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.8
          ..color = trimColor.withValues(alpha: 0.55),
      );
      canvas.restore();
    }
    canvas.restore();
  }

  void _paintForegroundFoliage(Canvas canvas, Size size, double parallax) {
    final leafColor = isDark
        ? const Color(0xFF142419).withValues(alpha: 0.52)
        : const Color(0xFF2E5B27).withValues(alpha: 0.24);
    final accentLeaf = isDark
        ? const Color(0xFF1E3724).withValues(alpha: 0.45)
        : const Color(0xFF4B7F34).withValues(alpha: 0.18);

    void drawBranch(Offset origin, double dirX, double dirY, double scale) {
      canvas.save();
      canvas.translate(origin.dx, origin.dy - parallax * 0.9);
      for (var i = 0; i < 4; i++) {
        final angle = dirX * (0.28 + i * 0.24) + dirY * 0.15;
        canvas.save();
        canvas.rotate(angle);
        final leaf = Path()
          ..moveTo(0, 0)
          ..quadraticBezierTo(
            18 * scale * dirX,
            -12 * scale,
            36 * scale * dirX,
            0,
          )
          ..quadraticBezierTo(18 * scale * dirX, 12 * scale, 0, 0);
        canvas.drawPath(
          leaf,
          Paint()..color = i.isEven ? leafColor : accentLeaf,
        );
        canvas.restore();
      }
      canvas.restore();
    }

    drawBranch(Offset(-4, size.height * 0.24), 1, 0.4, 1.15);
    drawBranch(Offset(size.width + 4, size.height * 0.36), -1, 0.4, 1.1);
    drawBranch(Offset(-4, size.height * 0.64), 1, -0.2, 1.05);
  }

  @override
  bool shouldRepaint(_WorldAtmospherePainter oldDelegate) =>
      oldDelegate.animation != animation ||
      oldDelegate.scrollOffset != scrollOffset ||
      oldDelegate.isDark != isDark ||
      oldDelegate.reducedMotion != reducedMotion ||
      oldDelegate.highlightedCenter != highlightedCenter ||
      oldDelegate.highlightedColor != highlightedColor;
}
