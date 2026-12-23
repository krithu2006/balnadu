import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

enum HeritageFamily { grantha, shilpakala, garden, padma }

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

  @override
  void paint(Canvas c, Size size) {
    final w = size.width, h = size.height;
    c.clipRect(Offset.zero & size);
    final unit = (w / 390).clamp(.74, 1.35);
    if (divider) {
      c.translate(w / 2, h * .80);
      for (final side in [-1.0, 1.0]) {
        c.save();
        c.scale(side, 1);
        c.drawLine(
          const Offset(18, -2),
          Offset(w * .43, -2),
          _cut(ink, .34, .8),
        );
        c.drawLine(const Offset(48, 1), Offset(w * .37, 1), _cut(ink, .31, .6));
        c.drawCircle(Offset(w * .43, -2), 1.8, _fill(jade, .6));
        c.translate(17, -5);
        _spray(c, .61);
        c.restore();
      }
      _bloom(c, 0, 0, .67, fan: true);
      return;
    }
    if (family == HeritageFamily.padma) {
      // Leave the entire prose column untouched.
      for (final flip in [false, true]) {
        c.save();
        c.translate(w / 2, flip ? h : 0);
        c.scale(unit, flip ? -unit : unit);
        c.drawLine(Offset(-w / 2, 6), Offset(w / 2, 6), _cut(ink, .23, .7));
        for (final side in [-1.0, 1.0]) {
          c.save();
          c.scale(side, 1);
          for (var i = 1; i <= 3; i++) {
            c.drawCircle(Offset(12 + i * 5, 10), 2 - i * .38, _fill(ink, .56));
          }
          c.restore();
        }
        c.scale(1, -1);
        _bloom(c, 0, -3, .53, fan: true);
        c.restore();
      }
      return;
    }
    final stone = family == HeritageFamily.shilpakala;
    final garden = family == HeritageFamily.garden;
    c.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            ink.withValues(alpha: .105),
            p.background.withValues(alpha: .15),
            jade.withValues(alpha: .095),
          ],
        ).createShader(Offset.zero & size),
    );
    for (final side in [1.0, -1.0]) {
      c.save();
      c.translate(side == 1 ? 0 : w, 0);
      c.scale(side, 1);
      if (stone) {
        // Scalloped lintel with a recessed, beaded outer moulding.
        final span = w / 2;
        final arch = Path()
          ..moveTo(4, 152)
          ..quadraticBezierTo(4, 82, span * .21, 78)
          ..quadraticBezierTo(span * .28, 44, span * .53, 56)
          ..quadraticBezierTo(span * .66, 24, span * .82, 32)
          ..quadraticBezierTo(span * .92, 28, span, 8);
        for (final dy in [0.0, 5.0, 10.0]) {
          c.translate(0, dy);
          c.drawPath(arch, _cut(ink, .16, 2));
          c.translate(0, 1.6);
          c.drawPath(arch, _cut(Colors.white, .77, 1.6));
          c.translate(0, -dy - 1.6);
        }
        _roundel(c, 0, h * .32, 60 * unit);
        _roundel(c, 0, h * .83, 39 * unit);
      } else if (!garden) {
        for (final x in [4.0, 8.0]) {
          c.drawLine(
            Offset(x, 0),
            Offset(x, h),
            _cut(ink, .42, x == 4 ? 1.8 : .65),
          );
        }
        for (double y = 62; y < h + 40; y += 164 * unit) {
          c.save();
          c.translate(8, y);
          c.rotate(math.pi / 2);
          _spray(c, .67 * unit);
          c.restore();
          _bloom(c, 9, y + 70 * unit, .34 * unit);
        }
      } else {
        c.translate(0, side == 1 ? 68 : h - 10);
        _spray(c, unit * 1.3);
        _bloom(c, 88 * unit, -18 * unit, .49 * unit);
      }
      c.restore();
    }
  }

  @override
  bool shouldRepaint(_Carving old) =>
      old.divider != divider ||
      old.family != family ||
      old.ink != ink ||
      old.jade != jade ||
      old.p.background != p.background;
}
