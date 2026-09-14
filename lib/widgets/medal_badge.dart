import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../models/badge_def.dart';

/// A theme-independent, vector-drawn enamel achievement medal.
///
/// The painter owns all decorative color so switching among app themes never
/// changes a badge's identity. The Material symbol is layered above the
/// painted medal to keep it crisp and accessible at every supported size.
class MedalBadge extends StatelessWidget {
  final BadgeDef badge;
  final bool earned;
  final bool pinned;
  final double size;

  const MedalBadge({
    super.key,
    required this.badge,
    required this.earned,
    this.pinned = false,
    this.size = 56,
  });

  @override
  Widget build(BuildContext context) {
    final symbol = earned ? badge.icon : Icons.lock_rounded;
    return Semantics(
      image: true,
      label: badge.titleKey.tr,
      child: SizedBox.square(
        dimension: size,
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.center,
          children: [
            Positioned.fill(
              child: CustomPaint(
                painter: _MedalPainter(tone: badge.tone, earned: earned),
              ),
            ),
            Icon(
              symbol,
              size: size * (earned ? 0.35 : 0.32),
              color: earned ? const Color(0xFFFFF2C7) : const Color(0xFF555862),
              shadows: earned
                  ? const [
                      Shadow(
                        color: Color(0x730C1118),
                        offset: Offset(0, 1.5),
                        blurRadius: 2,
                      ),
                    ]
                  : null,
            ),
            if (pinned && earned)
              Positioned(
                top: size * 0.02,
                right: size * 0.01,
                child: Container(
                  key: ValueKey('pinned_badge_${badge.id}'),
                  width: size * 0.29,
                  height: size * 0.29,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: const Color(0xFFFFDA78),
                    border: Border.all(
                      color: const Color(0xFF70420C),
                      width: math.max(1, size * 0.025),
                    ),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x55000000),
                        offset: Offset(0, 1),
                        blurRadius: 2,
                      ),
                    ],
                  ),
                  child: Icon(
                    Icons.push_pin_rounded,
                    size: size * 0.16,
                    color: const Color(0xFF6E3E08),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _EnamelColors {
  final Color light;
  final Color dark;
  final Color glow;

  const _EnamelColors(this.light, this.dark, this.glow);
}

_EnamelColors _colorsFor(BadgeTone tone) => switch (tone) {
  BadgeTone.emerald => const _EnamelColors(
    Color(0xFF2DBF88),
    Color(0xFF075840),
    Color(0xFF79F0C2),
  ),
  BadgeTone.ruby => const _EnamelColors(
    Color(0xFFE84D69),
    Color(0xFF7C102D),
    Color(0xFFFF9CAE),
  ),
  BadgeTone.amber => const _EnamelColors(
    Color(0xFFF4A62A),
    Color(0xFF9A3B0A),
    Color(0xFFFFD56C),
  ),
  BadgeTone.sapphire => const _EnamelColors(
    Color(0xFF536DE1),
    Color(0xFF202A75),
    Color(0xFF9CAEFF),
  ),
  BadgeTone.amethyst => const _EnamelColors(
    Color(0xFFAA64D6),
    Color(0xFF51216F),
    Color(0xFFE2AAFF),
  ),
  BadgeTone.teal => const _EnamelColors(
    Color(0xFF20B9C1),
    Color(0xFF075A67),
    Color(0xFF8CEBF0),
  ),
};

class _MedalPainter extends CustomPainter {
  final BadgeTone tone;
  final bool earned;

  const _MedalPainter({required this.tone, required this.earned});

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = Offset.zero & size;
    final center = bounds.center;
    final radius = size.shortestSide * 0.43;
    final outer = _scallopedPath(center, radius, 14);

    canvas.drawShadow(
      outer,
      earned ? const Color(0xFF5A310B) : const Color(0xFF30323A),
      size.shortestSide * 0.07,
      true,
    );

    final outerRect = Rect.fromCircle(center: center, radius: radius);
    canvas.drawPath(
      outer,
      Paint()
        ..shader =
            (earned
                    ? const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          Color(0xFF5B2D08),
                          Color(0xFFD58A20),
                          Color(0xFF3B1B05),
                        ],
                        stops: [0, 0.48, 1],
                      )
                    : const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          Color(0xFF494C54),
                          Color(0xFF93969E),
                          Color(0xFF30323A),
                        ],
                        stops: [0, 0.5, 1],
                      ))
                .createShader(outerRect),
    );

    final rimRadius = radius * 0.88;
    final rimRect = Rect.fromCircle(center: center, radius: rimRadius);
    canvas.drawCircle(
      center,
      rimRadius,
      Paint()
        ..shader =
            (earned
                    ? const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          Color(0xFFFFE39A),
                          Color(0xFFC87812),
                          Color(0xFFFFCC55),
                          Color(0xFF7A3C08),
                        ],
                        stops: [0, 0.36, 0.65, 1],
                      )
                    : const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          Color(0xFFD1D3D8),
                          Color(0xFF777A83),
                          Color(0xFFAFB1B7),
                          Color(0xFF4E5058),
                        ],
                      ))
                .createShader(rimRect),
    );

    canvas.drawCircle(
      center,
      radius * 0.72,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1.2, radius * 0.085)
        ..color = earned ? const Color(0xFF6E3507) : const Color(0xFF555861),
    );

    final enamelRadius = radius * 0.65;
    final enamelRect = Rect.fromCircle(center: center, radius: enamelRadius);
    final enamel = _colorsFor(tone);
    canvas.drawCircle(
      center,
      enamelRadius,
      Paint()
        ..shader =
            (earned
                    ? RadialGradient(
                        center: const Alignment(-0.35, -0.45),
                        radius: 1.15,
                        colors: [enamel.glow, enamel.light, enamel.dark],
                        stops: const [0, 0.42, 1],
                      )
                    : const RadialGradient(
                        center: Alignment(-0.35, -0.45),
                        radius: 1.15,
                        colors: [
                          Color(0xFFA8ABB2),
                          Color(0xFF747780),
                          Color(0xFF3E4149),
                        ],
                        stops: [0, 0.5, 1],
                      ))
                .createShader(enamelRect),
    );

    final glossRect = Rect.fromCircle(
      center: center.translate(-radius * 0.12, -radius * 0.1),
      radius: radius * 0.48,
    );
    canvas.drawArc(
      glossRect,
      math.pi * 1.08,
      math.pi * 0.52,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = math.max(1, radius * 0.07)
        ..color = Colors.white.withValues(alpha: earned ? 0.42 : 0.14),
    );

    canvas.drawCircle(
      center.translate(-radius * 0.28, -radius * 0.3),
      math.max(1.1, radius * 0.055),
      Paint()..color = Colors.white.withValues(alpha: earned ? 0.78 : 0.25),
    );
  }

  Path _scallopedPath(Offset center, double radius, int lobes) {
    final path = Path();
    final points = lobes * 2;
    for (var i = 0; i < points; i++) {
      final angle = -math.pi / 2 + (math.pi * 2 * i / points);
      final pointRadius = radius * (i.isEven ? 1 : 0.92);
      final point = Offset(
        center.dx + math.cos(angle) * pointRadius,
        center.dy + math.sin(angle) * pointRadius,
      );
      if (i == 0) {
        path.moveTo(point.dx, point.dy);
      } else {
        path.lineTo(point.dx, point.dy);
      }
    }
    return path..close();
  }

  @override
  bool shouldRepaint(covariant _MedalPainter oldDelegate) =>
      tone != oldDelegate.tone || earned != oldDelegate.earned;
}
