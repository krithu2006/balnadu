import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

enum HeritageFamily { grantha, shilpakala, garden, padma, paper }

/// Non-interactive, native ornament. A preview supplies its own palette so
/// trying a different colour never mutates the running application's tokens.
class JainHeritage extends StatelessWidget {
  const JainHeritage(this.family, {super.key, this.palette});
  final HeritageFamily family;
  final AppPalette? palette;

  @override
  Widget build(BuildContext context) {
    Theme.of(context);
    return IgnorePointer(
      child: RepaintBoundary(
        child: CustomPaint(
          isComplex: true,
          size: Size.infinite,
          painter: _Carving(family, palette ?? AppColors.palette),
        ),
      ),
    );
  }
}

class GranthaDivider extends StatelessWidget {
  const GranthaDivider({super.key, this.palette});
  final AppPalette? palette;
  @override
  Widget build(BuildContext context) {
    Theme.of(context);
    return SizedBox(
      height: 28,
      width: double.infinity,
      child: CustomPaint(
        painter: _Carving(
          HeritageFamily.grantha,
          palette ?? AppColors.palette,
          divider: true,
        ),
      ),
    );
  }
}

class _Carving extends CustomPainter {
  _Carving(this.family, this.p, {this.divider = false});
  final bool divider;
  final HeritageFamily family;
  final AppPalette p;

  // Paths in local craft units. The same dies are used at different scales
  // for the incised petals, two-tone leaves and fine marginal sprays.
  static final _petal = Path()
    ..moveTo(0, 0)
    ..cubicTo(-13, -10, -10, -21, 0, -32)
    ..cubicTo(10, -21, 13, -10, 0, 0)
    ..close();
  static final _facet = Path()
    ..moveTo(0, -3)
    ..quadraticBezierTo(-12, -15, 0, -29)
    ..quadraticBezierTo(-3, -14, 0, -3);
  static final _leaf = Path()
    ..moveTo(0, 0)
    ..cubicTo(-3, -14, 10, -19, 21, -20)
    ..cubicTo(13, -15, 19, -2, 0, 0)
    ..close();
  static final _vine = Path()
    ..moveTo(0, 0)
    ..cubicTo(24, -22, 51, 11, 72, -7)
    ..cubicTo(83, -18, 61, -24, 64, -12)
    ..cubicTo(65, -9, 69, -9, 69, -12);
  static final _vein = Path()
    ..moveTo(0, 0)
    ..quadraticBezierTo(6, -11, 17, -17);

  Color get ink => p.primaryAccent;
  Color get jade => p.secondaryAccent;
  Paint _fill(Color c, double a) => Paint()..color = c.withValues(alpha: a);
  Paint _cut(Color c, double a, [double width = 1]) => _fill(c, a)
    ..style = PaintingStyle.stroke
    ..strokeWidth = width
    ..strokeCap = StrokeCap.round;

  void _bloom(Canvas c, double x, double y, double scale, {bool fan = false}) {
    c.save();
    c.translate(x, y);
    c.scale(scale);
    final glaze = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          ink.withValues(alpha: .78),
          p.highlight.withValues(alpha: .52),
          p.surface,
        ],
      ).createShader(const Rect.fromLTWH(-10, -32, 20, 32));
    for (final i in fan ? [-2, 2, -1, 1, 0] : List.generate(10, (i) => i)) {
      c.save();
      c.rotate(i * (fan ? .61 : math.pi / 5));
      if (fan) c.scale(1.0 - i.abs() * .11);
      c.drawPath(_petal, glaze);
      c.drawPath(_petal, _cut(ink, .68, .9));
      c.drawPath(_facet, _fill(Colors.white, .57));
      c.restore();
    }
    c.drawCircle(Offset.zero, 6, _fill(p.highlight, 1));
    c.drawCircle(Offset.zero, 6, _cut(Colors.white, .9, 1.6));
    c.drawCircle(Offset.zero, 3, _fill(ink, .83));
    c.restore();
  }

  void _spray(Canvas c, double scale) {
    c.save();
    c.scale(scale);
    c.drawPath(_vine, _cut(jade, .74, 1.4));
    for (final (x, y, a) in [
      (9.0, -6.0, -.36),
      (26.0, -8.0, .12),
      (36.0, -4.0, 1.37),
      (52.0, -1.0, 1.15),
    ]) {
      c.save();
      c.translate(x, y);
      c.rotate(a);
      c.scale(.72);
      c.drawPath(_leaf, _fill(jade, .48));
      c.drawPath(_leaf, _cut(jade, .8));
      c.drawPath(_vein, _cut(p.surface, .9, 1.5));
      c.restore();
    }
    for (final x in [22.0, 28.0, 34.0]) {
      c.drawCircle(
        Offset(x, -22 + (28 - x).abs() * .65),
        2.3,
        _fill(p.highlight, .95),
      );
    }
    c.restore();
  }

  void _roundel(Canvas c, double x, double y, double radius) {
    c.save();
    c.translate(x, y);
    c.scale(radius / 50);
    for (final r in [49.0, 45.0, 35.0]) {
      c.drawCircle(const Offset(0, 1.4), r, _cut(Colors.white, .84, 2));
      c.drawCircle(Offset.zero, r, _cut(ink, .34, 1.2));
    }
    for (var i = 0; i < 24; i++) {
      c.rotate(math.pi / 12);
      c.drawCircle(const Offset(0, -40), 2.2, _fill(ink, .36));
    }
    _bloom(c, 0, 0, 1);
    c.restore();
  }

  // A common 80 × 36 engraving block, with theme-specific silhouettes.
  void _seal(Canvas c, double x, double y, double scale) {
    c.save();
    c.translate(x, y);
    c.scale(scale);
    switch (p.identity) {
      case AppColorTheme.signature:
        for (final side in [-1.0, 1.0]) {
          c.save();
          c.scale(side, 1);
          final arch = Path()
            ..moveTo(0, -15)
            ..quadraticBezierTo(6, -9, 15, -9)
            ..quadraticBezierTo(17, -4, 25, -5)
            ..quadraticBezierTo(28, 2, 37, 2);
          c.drawPath(arch, _cut(ink, .85, 1.6));
          c.translate(0, 2);
          c.drawPath(arch, _cut(Colors.white, .95, 1.6));
          c.restore();
        }
        _bloom(c, 0, 12, .68, fan: true);
      case AppColorTheme.peacock:
        for (final i in [-2, 2, -1, 1, 0]) {
          c.save();
          c.translate(0, 14);
          c.rotate(i * .55);
          c.drawPath(_petal, _fill(jade, .32));
          c.drawPath(_petal, _cut(jade, .92));
          c.drawLine(Offset.zero, const Offset(0, -16), _cut(ink, .8));
          c.drawOval(
            const Rect.fromLTWH(-5, -26, 10, 13),
            _fill(p.highlight, .94),
          );
          c.drawCircle(const Offset(0, -19), 3.5, _fill(ink, 1));
          c.restore();
        }
      case AppColorTheme.forest:
        for (final side in [-1.0, 1.0]) {
          c.save();
          c.scale(side, 1);
          c.translate(4, 7);
          _spray(c, .49);
          c.restore();
        }
        _bloom(c, 0, -3, .35);
      case AppColorTheme.lotus:
        _bloom(c, 0, 12, .94, fan: true);
        _bloom(c, 0, 14, .56, fan: true);
      case AppColorTheme.mango:
        for (final i in [-1, 1]) {
          c.save();
          c.translate(i * 12, 6);
          c.scale(i.toDouble(), 1);
          final paisley = Path()
            ..moveTo(0, 0)
            ..cubicTo(5, -24, 26, -19, 24, -10)
            ..cubicTo(10, -17, 24, 16, 0, 0);
          c.drawPath(paisley, _fill(p.highlight, .6));
          c.drawPath(paisley, _cut(ink, .8));
          _bloom(c, 10, -5, .2);
          c.restore();
        }
        _bloom(c, 0, 0, .4);
      case AppColorTheme.ruby:
        for (final i in [-2, -1, 0, 1, 2]) {
          c.save();
          c.translate(i * 14, 0);
          c.rotate(math.pi / 4);
          final edge = 18.0 - 6 * i.abs();
          final square = Rect.fromCenter(
            center: Offset.zero,
            width: edge,
            height: edge,
          );
          c.drawRect(square, _fill(ink, .14));
          c.drawRect(square, _cut(ink, .84));
          c.drawCircle(Offset.zero, edge / 5, _fill(jade, .8));
          c.restore();
        }
        _bloom(c, 0, 0, .29);
      case AppColorTheme.amethyst:
        _roundel(c, 0, 0, 17);
        for (final x in [-26.0, 26.0]) {
          _roundel(c, x, 0, 8);
        }
      case AppColorTheme.ocean:
        for (final i in [0.0, 4.0, 8.0]) {
          final wave = Path()
            ..moveTo(-40, i + 4)
            ..cubicTo(-24, i - 5, -16, i + 13, 0, i + 4)
            ..cubicTo(16, i - 5, 24, i + 13, 40, i + 4);
          c.drawPath(wave, _cut(jade, .75 - i * .05, 1.5));
        }
        _bloom(c, 0, 4, .64, fan: true);
    }
    c.restore();
  }

  @override
  void paint(Canvas c, Size size) {
    final w = size.width, h = size.height;
    c.clipRect(Offset.zero & size);
    if (divider) {
      final scale = math.min(h / 39, w / 88);
      for (final side in [-1.0, 1.0]) {
        c.save();
        c.translate(w / 2, h / 2);
        c.scale(side, 1);
        if (w > 120) {
          final reach = math.min(122.0, w * .39);
          c.drawLine(const Offset(38, 0), Offset(reach, 0), _cut(ink, .42, .8));
          c.drawLine(
            const Offset(45, 3),
            Offset(reach * .84, 3),
            _cut(ink, .23, .6),
          );
          c.drawCircle(Offset(reach, 0), 1.8, _fill(jade, .65));
        }
        c.restore();
      }
      _seal(c, w / 2, h / 2, scale);
      return;
    }
    if (family == HeritageFamily.padma) {
      _seal(c, w / 2, 10, .45);
      for (final side in [-1.0, 1.0]) {
        c.save();
        c.translate(w / 2, 10);
        c.scale(side, 1);
        c.drawLine(const Offset(23, 0), Offset(w * .32, 0), _cut(ink, .25, .7));
        c.drawCircle(const Offset(26, 0), 1.25, _fill(ink, .55));
        c.restore();
      }
      _bloom(c, w / 2, h - 3, .36, fan: true);
      return;
    }
    final paper = family == HeritageFamily.paper;
    final stone = family == HeritageFamily.shilpakala;
    final garden = family == HeritageFamily.garden;
    final unit = (w / 390).clamp(.78, 1.28);
    c.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [
            ink.withValues(alpha: paper ? .04 : .105),
            p.background.withValues(alpha: .05),
            jade.withValues(alpha: paper ? .03 : .09),
          ],
        ).createShader(Offset.zero & size),
    );
    if (paper) return;
    if (stone) {
      for (final side in [-1.0, 1.0]) {
        c.save();
        c.translate(w / 2, 0);
        c.scale(side, 1);
        final span = w / 2;
        final arch = Path()
          ..moveTo(0, 7)
          ..quadraticBezierTo(span * .14, 31, span * .31, 28)
          ..quadraticBezierTo(span * .38, 54, span * .63, 49)
          ..quadraticBezierTo(span * .7, 71, span * .88, 69)
          ..quadraticBezierTo(span * .96, 70, span - 10, 97);
        for (final dy in [0.0, 5.0]) {
          c.save();
          c.translate(0, dy);
          c.drawPath(arch, _cut(ink, .24, 1.4));
          c.translate(0, 1.5);
          c.drawPath(arch, _cut(Colors.white, .86, 1.6));
          c.restore();
        }
        if (h > 145) _roundel(c, span - 13, 108, 11);
        c.restore();
      }
      _seal(c, w / 2, 48, .6);
      return;
    }
    c.save();
    if (garden) {
      // Keep the spray inside the outer gutter as the theme list moves.
      c.translate(w - 3, h * .68);
      c.rotate(-math.pi / 2);
      _spray(c, .43);
      _bloom(c, 39, -5, .20);
      c.restore();
      return;
    }
    c.translate(w - 8, 60);
    c.scale(-unit, unit);
    _spray(c, 1.04);
    _bloom(c, 88, -12, .44);
    c.restore();
    if (h > 240) {
      c.save();
      c.translate(8, h - 10);
      c.scale(unit);
      _spray(c, 1.4);
      _bloom(c, 111, -19, .55);
      c.rotate(-math.pi / 2);
      _spray(c, 1.05);
      c.restore();
    }
    if (h > 380) {
      c.save();
      c.translate(w - 9, h * .55);
      c.rotate(-math.pi / 2);
      _spray(c, .89);
      c.restore();
    }
  }

  @override
  bool shouldRepaint(_Carving old) =>
      old.divider != divider ||
      old.family != family ||
      old.p.identity != p.identity ||
      old.ink != ink ||
      old.jade != jade ||
      old.p.background != p.background;
}
