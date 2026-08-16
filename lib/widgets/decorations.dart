import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Deterministic pseudo-random in [0,1) so painters stay stable across
/// repaints (a real Random would make the texture shimmer every frame).
double _noise(int seed) => (math.sin(seed * 12.9898) * 43758.5453).abs() % 1;

/// Very light paper grain + a few aged blotches for the reader's text area.
/// Deliberately faint — it should read as texture, not pattern.
class ParchmentPainter extends CustomPainter {
  const ParchmentPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint();

    // Soft warm blotches, like uneven old paper.
    for (var i = 0; i < 7; i++) {
      final cx = _noise(i * 3 + 1) * size.width;
      final cy = _noise(i * 3 + 2) * size.height;
      final r = (0.18 + _noise(i * 3 + 3) * 0.22) * size.shortestSide;
      paint.shader = RadialGradient(
        colors: [
          AppColors.parchmentDeep.withValues(alpha: 0.30),
          AppColors.parchmentDeep.withValues(alpha: 0.0),
        ],
      ).createShader(Rect.fromCircle(center: Offset(cx, cy), radius: r));
      canvas.drawCircle(Offset(cx, cy), r, paint);
    }
    paint.shader = null;

    // Fine speckle grain.
    for (var i = 0; i < 130; i++) {
      final x = _noise(i * 7 + 11) * size.width;
      final y = _noise(i * 7 + 13) * size.height;
      paint.color = AppColors.maroon.withValues(alpha: 0.020);
      canvas.drawCircle(Offset(x, y), 0.7 + _noise(i) * 0.9, paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Draws a stylised lotus at the given center — the app's Jain motif.
void _drawLotus(Canvas canvas, Offset center, double radius, Paint paint) {
  const petals = 8;
  for (var i = 0; i < petals; i++) {
    final angle = (i / petals) * 2 * math.pi;
    final path = Path();
    final tip = center + Offset(math.cos(angle), math.sin(angle)) * radius;
    final leftCtrl =
        center +
        Offset(math.cos(angle - 0.42), math.sin(angle - 0.42)) * radius * 0.72;
    final rightCtrl =
        center +
        Offset(math.cos(angle + 0.42), math.sin(angle + 0.42)) * radius * 0.72;
    path.moveTo(center.dx, center.dy);
    path.quadraticBezierTo(leftCtrl.dx, leftCtrl.dy, tip.dx, tip.dy);
    path.quadraticBezierTo(rightCtrl.dx, rightCtrl.dy, center.dx, center.dy);
    canvas.drawPath(path, paint);
  }
  canvas.drawCircle(center, radius * 0.16, paint);
}

/// Faint lotus + mandala corner watermarks for the Home background.
/// Kept at very low opacity so it adds texture without competing with content.
class LotusWatermarkPainter extends CustomPainter {
  const LotusWatermarkPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final fill = Paint()
      ..color = AppColors.saffronDeep.withValues(alpha: 0.055)
      ..style = PaintingStyle.fill;
    final stroke = Paint()
      ..color = AppColors.maroon.withValues(alpha: 0.05)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    // Top-right mandala rings.
    final tr = Offset(size.width - 26, 84);
    for (var i = 1; i <= 3; i++) {
      canvas.drawCircle(tr, 22.0 * i, stroke);
    }
    _drawLotus(canvas, tr, 30, fill);

    // Bottom-left lotus.
    final bl = Offset(18, size.height - 90);
    _drawLotus(canvas, bl, 54, fill);

    // A couple of small drifting lotuses for mid-page texture.
    _drawLotus(canvas, Offset(size.width * 0.82, size.height * 0.56), 26, fill);
    _drawLotus(canvas, Offset(size.width * 0.12, size.height * 0.30), 18, fill);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Small solid lotus used as an icon (Daily Moral card header).
class LotusIcon extends StatelessWidget {
  final double size;

  /// Null means "use the theme's maroon", resolved at build time. It can't be
  /// a default parameter value any more — those must be compile-time
  /// constants, and the palette is now resolved per theme.
  final Color? color;

  const LotusIcon({super.key, this.size = 20, this.color});

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(painter: _LotusIconPainter(color ?? AppColors.maroon)),
    );
  }
}

class _LotusIconPainter extends CustomPainter {
  final Color color;

  _LotusIconPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    _drawLotus(
      canvas,
      Offset(size.width / 2, size.height / 2),
      size.width / 2,
      Paint()..color = color,
    );
  }

  @override
  bool shouldRepaint(covariant _LotusIconPainter oldDelegate) =>
      oldDelegate.color != color;
}

/// One-shot star/sparkle burst radiating outward — used on a correct answer.
class StarBurstPainter extends CustomPainter {
  final double progress;

  StarBurstPainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0 || progress >= 1) return;
    final center = Offset(size.width / 2, size.height / 2);
    final maxRadius = size.shortestSide * 1.5;
    final paint = Paint();
    const count = 12;

    for (var i = 0; i < count; i++) {
      final angle = (i / count) * 2 * math.pi;
      final jitter = _noise(i * 5 + 2);
      final distance = maxRadius * progress * (0.6 + jitter * 0.7);
      final position =
          center + Offset(math.cos(angle), math.sin(angle)) * distance;
      final opacity = (1 - progress).clamp(0.0, 1.0);
      final radius = 2.0 + 3.5 * (1 - progress) + jitter * 2;
      paint.color = (i.isEven ? AppColors.gold : AppColors.softGreen)
          .withValues(alpha: opacity * 0.95);
      canvas.drawCircle(position, radius, paint);
    }
  }

  @override
  bool shouldRepaint(StarBurstPainter oldDelegate) =>
      oldDelegate.progress != progress;
}

/// Falling confetti + floating stars for the celebratory results screen.
class ConfettiPainter extends CustomPainter {
  final double progress;
  final int pieces;

  ConfettiPainter({required this.progress, this.pieces = 34});

  static List<Color> get _palette => [
    AppColors.gold,
    AppColors.brightOrange,
    AppColors.softGreen,
    AppColors.saffron,
    AppColors.maroon,
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint();

    for (var i = 0; i < pieces; i++) {
      final seedX = _noise(i * 3 + 1);
      final seedSpeed = 0.55 + _noise(i * 3 + 2) * 0.75;
      final seedPhase = _noise(i * 3 + 3);

      // Each piece falls top -> bottom, wrapping, with a gentle horizontal sway.
      final fall = (progress * seedSpeed + seedPhase) % 1.0;
      final sway = math.sin((progress * 2 * math.pi * 1.6) + i) * 16;
      final x = seedX * size.width + sway;
      final y = fall * (size.height + 40) - 20;

      // Fade in at the top, out at the bottom.
      final opacity = (math.sin(fall * math.pi) * 1.4).clamp(0.0, 1.0);
      paint.color = _palette[i % _palette.length].withValues(alpha: opacity);

      canvas.save();
      canvas.translate(x, y);
      canvas.rotate((progress * 5 + seedPhase * 6) * math.pi);

      if (i % 3 == 0) {
        _drawStar(canvas, 5.5 + seedX * 3, paint);
      } else {
        final w = 5.0 + seedX * 4;
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset.zero, width: w, height: w * 0.55),
            const Radius.circular(1.5),
          ),
          paint,
        );
      }
      canvas.restore();
    }
  }

  void _drawStar(Canvas canvas, double radius, Paint paint) {
    final path = Path();
    const points = 5;
    for (var i = 0; i < points * 2; i++) {
      final r = i.isEven ? radius : radius * 0.45;
      final angle = (i / (points * 2)) * 2 * math.pi - math.pi / 2;
      final p = Offset(math.cos(angle), math.sin(angle)) * r;
      i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
    }
    path.close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(ConfettiPainter oldDelegate) =>
      oldDelegate.progress != progress;
}

/// Wraps [child] in a looping confetti overlay. Used on the results screen.
class ConfettiOverlay extends StatefulWidget {
  final Widget child;
  final bool active;

  const ConfettiOverlay({super.key, required this.child, this.active = true});

  @override
  State<ConfettiOverlay> createState() => _ConfettiOverlayState();
}

class _ConfettiOverlayState extends State<ConfettiOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 6),
  );

  @override
  void initState() {
    super.initState();
    if (widget.active) _controller.repeat();
  }

  @override
  void didUpdateWidget(covariant ConfettiOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active && !_controller.isAnimating) {
      _controller.repeat();
    } else if (!widget.active && _controller.isAnimating) {
      _controller.stop();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        widget.child,
        if (widget.active)
          Positioned.fill(
            child: IgnorePointer(
              child: AnimatedBuilder(
                animation: _controller,
                builder: (context, _) => CustomPaint(
                  painter: ConfettiPainter(progress: _controller.value),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Big, round, kid-friendly page arrow — 56dp, comfortably above the 48dp
/// minimum tap target. Shared by the Story Reader and Comic Reader so both
/// book-style readers turn pages the same way.
class ReaderArrowButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final bool isPrimary;
  final String semanticLabel;

  const ReaderArrowButton({
    super.key,
    required this.icon,
    required this.onTap,
    required this.isPrimary,
    required this.semanticLabel,
  });

  @override
  Widget build(BuildContext context) {
    // Gradient + shadow live on a Container rather than Material.elevation,
    // so the fill and the drop shadow both render reliably.
    return Semantics(
      button: true,
      label: semanticLabel,
      child: Container(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          // The secondary button is a plain face, not a brand fill, so it
          // follows the surface colour — a fixed white disc would glare on
          // the dark reader page.
          color: isPrimary ? null : AppColors.creamCard,
          gradient: isPrimary
              ? LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [AppColors.brightOrange, AppColors.saffronDeep],
                )
              : null,
          border: isPrimary
              ? null
              : Border.all(
                  color: AppColors.saffron.withValues(alpha: 0.55),
                  width: 1.5,
                ),
          boxShadow: [
            BoxShadow(
              color: (isPrimary ? AppColors.saffronDeep : AppColors.shadow)
                  .withValues(alpha: isPrimary ? 0.45 : 0.22),
              blurRadius: isPrimary ? 14 : 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: SizedBox.square(
              dimension: 56,
              child: Icon(
                icon,
                color: isPrimary ? Colors.white : AppColors.maroon,
                size: isPrimary ? 34 : 30,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Press-to-shrink wrapper giving cards a soft, tactile response.
class PressableScale extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final double scale;

  const PressableScale({
    super.key,
    required this.child,
    this.onTap,
    this.scale = 0.97,
  });

  @override
  State<PressableScale> createState() => _PressableScaleState();
}

class _PressableScaleState extends State<PressableScale> {
  bool _pressed = false;

  void _set(bool value) {
    if (mounted && _pressed != value) setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: widget.onTap == null ? null : (_) => _set(true),
      onTapUp: widget.onTap == null ? null : (_) => _set(false),
      onTapCancel: widget.onTap == null ? null : () => _set(false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _pressed ? widget.scale : 1.0,
        duration: const Duration(milliseconds: 130),
        curve: Curves.easeOut,
        child: widget.child,
      ),
    );
  }
}
