import 'dart:ui' as ui;
import 'package:flutter/material.dart';

/// Values in logical pixels. Tiles and artwork never sample a second backdrop.
enum Lens {
  control(.065, 2.1, 4.1),
  navigation(.095, 2.5, 4.8),
  button(.14, 0, 0),
  action(.34, 0, 0),
  dock(.15, 3.2, 4.5),
  card(.28, 0, 0),
  artwork(0, 0, 0),
  field(.23, 2.2, 0),
  segment(.12, 0, 0),
  menu(.39, 5, 0);

  const Lens(this.tint, this.blur, this.depth);
  final double tint, blur, depth;
}

class OpticalGlass extends StatelessWidget {
  const OpticalGlass({
    super.key,
    required this.lens,
    required this.radius,
    required this.child,
    this.color,
    this.strength = 1,
    this.press,
    this.displaceEdge = true,
  });
  final Lens lens;
  final BorderRadius radius;
  final Widget child;
  final Color? color;
  final double strength;
  final Animation<double>? press;
  final bool displaceEdge;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final amount = strength;
    final high = MediaQuery.highContrastOf(context);
    final paint = color ?? theme.colorScheme.surface;
    final opacity = lens == Lens.artwork
        ? 0.0
        : high
        ? .82
        : lens.tint;
    Widget body = ColoredBox(
      color: paint.withValues(alpha: opacity * amount),
      child: child,
    );
    if (lens.blur > 0 && amount > 0) {
      final sigma = lens.blur * amount;
      // Separate the moving backdrop from the ink. Only the outer lip samples
      // a second, shifted patch. No texture coordinates or screen captures.
      if (lens.depth > 0 &&
          displaceEdge &&
          ui.ImageFilter.isShaderFilterSupported &&
          !MediaQuery.disableAnimationsOf(context) &&
          !high &&
          !const bool.fromEnvironment('BALNADU_SIMPLE_GLASS')) {
        final shift = lens.depth * amount;
        body = Stack(
          fit: StackFit.passthrough,
          children: [
            Positioned.fill(
              child: IgnorePointer(
                child: ClipPath(
                  clipper: _Lip(radius, shift),
                  child: BackdropFilter(
                    filter: ui.ImageFilter.matrix(
                      Matrix4.translationValues(shift * .65, shift, 0).storage,
                      filterQuality: FilterQuality.low,
                    ),
                    child: const SizedBox.expand(),
                  ),
                ),
              ),
            ),
            body,
          ],
        );
      }
      body = BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
        child: body,
      );
    }
    return ClipRRect(
      borderRadius: radius,
      child: CustomPaint(
        foregroundPainter: LensEdge(
          radius,
          lens,
          amount,
          press,
          theme.colorScheme.primary,
        ),
        child: body,
      ),
    );
  }
}

class _Lip extends CustomClipper<Path> {
  const _Lip(this.radius, this.width);
  final BorderRadius radius;
  final double width;
  @override
  Path getClip(Size size) {
    final outer = radius.toRRect(Offset.zero & size).scaleRadii();
    return Path()
      ..fillType = PathFillType.evenOdd
      ..addRRect(outer)
      ..addRRect(outer.deflate(width.clamp(0, size.shortestSide * .22)));
  }

  @override
  bool shouldReclip(_Lip old) => old.radius != radius || old.width != width;
}

class LensEdge extends CustomPainter {
  LensEdge(this.radius, this.lens, this.amount, this.press, this.accent)
    : super(repaint: press);
  final BorderRadius radius;
  final Lens lens;
  final double amount;
  final Animation<double>? press;
  final Color accent;
  @override
  void paint(Canvas canvas, Size size) {
    if (size.shortestSide < 5 || amount == 0) return;
    final rect = Offset.zero & size;
    final contour = radius.toRRect(rect).scaleRadii();
    final t = (press?.value ?? 0).clamp(0.0, 1.0);
    final gain = amount * (lens == Lens.card ? .90 : 1);
    Color light(double a) => Colors.white.withValues(alpha: a * gain);
    Color shade(double a) =>
        const Color(0xff283744).withValues(alpha: a * gain);
    void ring(double inset, double width, List<Color> colors) {
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..shader = LinearGradient(
          begin: Alignment(-.85 + t * .65, -1),
          end: const Alignment(.74, 1),
          colors: colors,
          stops: const [0, .29, .52, .8, 1],
        ).createShader(rect);
      canvas.drawRRect(contour.deflate(inset + width / 2), paint);
    }

    ring(0, 1.15 + .48 * t, [
      light(.98),
      light(.54),
      shade(.13),
      light(.74),
      shade(.26),
    ]);
    ring(1.25, 1.4 + t * .8, [
      light(.28),
      shade(.08),
      light(.04),
      accent.withValues(alpha: .075 * gain),
      light(.48),
    ]);
  }

  @override
  bool shouldRepaint(LensEdge old) =>
      radius != old.radius ||
      lens != old.lens ||
      amount != old.amount ||
      press != old.press ||
      accent != old.accent;
}
