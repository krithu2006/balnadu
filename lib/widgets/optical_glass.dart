import 'dart:ui' as ui;
import 'package:flutter/material.dart';

/// Values in logical pixels. Passive cards and artwork never sample a second backdrop.
enum Lens {
  control(.085, 1.85, 4.2),
  navigation.chrome(),
  button(.14, 1.85, 3.1),
  action(.34, 1.85, 3.1),
  dock(.15, 3.2, 4.5),
  card(.28, 0, 0),
  artwork(0, 0, 0),
  field(.23, 2.2, 3.1),
  segment(.12, 1.85, 3.1),
  search.chrome(),
  panel(.84, 8, 0),
  menu(.56, 5, 0);

  const Lens.chrome() : this(.085, 1.85, 4.2);
  const Lens(this.tint, this.blur, this.depth);
  final double tint, blur, depth;
}

/// Stabilize the contrast of navigation over saturated moving illustrations.
class ArtworkNavigation extends InheritedWidget {
  const ArtworkNavigation({super.key, required super.child});
  @override
  bool updateShouldNotify(ArtworkNavigation oldWidget) => false;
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
    this.contact,
    this.displaceEdge = true,
  });
  final Lens lens;
  final BorderRadius radius;
  final Widget child;
  final Color? color;
  final double strength;
  final Animation<double>? press;
  final ValueNotifier<Alignment>? contact;
  final bool displaceEdge;
  @override
  Widget build(BuildContext context) {
    if (press == null) return _surface(context, radius, 0);
    return AnimatedBuilder(
      animation: Listenable.merge([press, contact]),
      builder: (context, _) {
        final p = press!.value.clamp(-.2, 1.1);
        final a = contact?.value ?? Alignment.center;
        // Bilinear weights keep the normal continuous across both axes.
        Radius flex(double x, double y) =>
            Radius.circular(p.abs() * (1 + x * a.x) * (1 + y * a.y));
        final r =
            radius +
            BorderRadius.only(
              topLeft: flex(-1, -1),
              topRight: flex(1, -1),
              bottomLeft: flex(-1, 1),
              bottomRight: flex(1, 1),
            );
        return _surface(context, r, p);
      },
    );
  }

  Widget _surface(BuildContext context, BorderRadius radius, double pressure) {
    final theme = Theme.of(context);

    final amount = strength;
    final artwork =
        (lens == Lens.navigation || lens == Lens.control) &&
        context.dependOnInheritedWidgetOfExactType<ArtworkNavigation>() != null;
    final high = MediaQuery.highContrastOf(context);
    final paint = color ?? theme.colorScheme.surface;
    final opacity = lens == Lens.artwork
        ? 0.0
        : high
        ? .82
        : artwork
        ? .24
        : lens.tint;
    Widget body = ColoredBox(
      color: paint.withValues(alpha: opacity * amount),
      child: child,
    );
    if (artwork) {
      body = DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.white.withValues(alpha: .29),
              paint.withValues(alpha: .12),
              theme.colorScheme.primary.withValues(alpha: .09),
            ],
            stops: const [0, .52, 1],
          ),
        ),
        child: body,
      );
    }
    if (lens.blur > 0 && amount > 0) {
      // Larger glyphs crossing the lens need a wider sampling footprint.
      // Grow continuously with text size, independent of scroll velocity.
      final extra =
          lens == Lens.navigation || lens == Lens.search || lens == Lens.control
          ? ((MediaQuery.textScalerOf(context).scale(16) - 16) / 9.6).clamp(
              0.0,
              1.0,
            )
          : 0.0;
      final sigma = ((artwork ? 3.6 : lens.blur) + .65 * extra) * amount;
      // Separate the moving backdrop from the ink. Only the outer lip samples
      // a second, shifted patch. No texture coordinates or screen captures.
      if (lens.depth > 0 &&
          displaceEdge &&
          ui.ImageFilter.isShaderFilterSupported &&
          !MediaQuery.disableAnimationsOf(context) &&
          !high &&
          !const bool.fromEnvironment('BALNADU_SIMPLE_GLASS')) {
        final shift = lens.depth * amount * (1 + .18 * pressure);
        body = Stack(
          fit: StackFit.passthrough,
          children: [
            Positioned.fill(
              child: IgnorePointer(
                child: ClipPath(
                  clipper: _Lip(radius, shift),
                  child: BackdropFilter(
                    filter: ui.ImageFilter.matrix(
                      Matrix4.translationValues(
                        shift *
                            (.65 + .22 * pressure * (contact?.value.x ?? 0)),
                        shift * (1 + .22 * pressure * (contact?.value.y ?? 0)),
                        0,
                      ).storage,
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
          contact,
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
  LensEdge(
    this.radius,
    this.lens,
    this.amount,
    this.press,
    this.accent, [
    this.contact,
  ]) : super(
         repaint: contact == null ? press : Listenable.merge([press, contact]),
       );
  final BorderRadius radius;
  final Lens lens;
  final double amount;
  final Animation<double>? press;
  final ValueNotifier<Alignment>? contact;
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

    // The pinned Search controls can receive a drag that scrolls the list.
    // Keep their contact light on the moving rim, off the live backdrop.
    if (lens != Lens.search && contact != null && t > 0) {
      canvas.drawRRect(
        contour,
        Paint()
          ..shader = RadialGradient(
            center: contact!.value,
            radius: 1.25,
            colors: [light(.18 * t), light(0)],
          ).createShader(rect),
      );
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
      contact != old.contact ||
      accent != old.accent;
}
