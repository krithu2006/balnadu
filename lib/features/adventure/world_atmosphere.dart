import 'dart:math' as math;
import 'dart:ui' show PathMetric;

import 'package:flutter/material.dart';

import 'world_artwork.dart';

/// Runs only while the illustrated map is visible and the app is active.
class AdventureWorldAtmosphere extends StatefulWidget {
  const AdventureWorldAtmosphere({
    super.key,
    required this.artwork,
    required this.guide,
    this.hideAmbientButterfly = false,
  });

  final WorldArtwork artwork;
  final bool guide;
  final bool hideAmbientButterfly;

  @override
  State<AdventureWorldAtmosphere> createState() =>
      _AdventureWorldAtmosphereState();
}

class _AdventureWorldAtmosphereState extends State<AdventureWorldAtmosphere>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final AnimationController _clock = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 24),
  );
  bool _visible = false;
  bool _reduced = false;
  bool _foreground = true;

  @override
  void initState() {
    super.initState();
    final binding = WidgetsBinding.instance;
    binding.addObserver(this);
    final lifecycle = binding.lifecycleState;
    _foreground = lifecycle == null || lifecycle == AppLifecycleState.resumed;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduced =
        MediaQuery.disableAnimationsOf(context) ||
        MediaQuery.accessibleNavigationOf(context);
    final current = ModalRoute.isCurrentOf(context) ?? true;
    _visible = current && TickerMode.valuesOf(context).enabled;
    _syncClock();
  }

  @override
  void didUpdateWidget(covariant AdventureWorldAtmosphere oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.guide && !oldWidget.guide) {
      _clock.reset();
      _syncClock();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    _syncClock();
  }

  void _syncClock() {
    if (_visible && _foreground && !_reduced) {
      if (!_clock.isAnimating) _clock.repeat();
    } else {
      _clock.stop();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: RepaintBoundary(
      child: CustomPaint(
        painter: _WorldAtmospherePainter(
          artwork: widget.artwork,
          clock: _clock,
          reduced: _reduced,
          guide: widget.guide,
          hideAmbientButterfly: widget.hideAmbientButterfly,
        ),
      ),
    ),
  );
}

class _WorldAtmospherePainter extends CustomPainter {
  _WorldAtmospherePainter({
    required this.artwork,
    required this.clock,
    required this.reduced,
    required this.guide,
    this.hideAmbientButterfly = false,
  }) : super(repaint: clock);

  final WorldArtwork artwork;
  final Animation<double> clock;
  final bool reduced;
  final bool guide;
  final bool hideAmbientButterfly;

  Size? _size;
  late PathMetric _waterfall;
  late List<PathMetric> _river;
  late PathMetric _trail;

  void _fit(Size size) {
    _size = size;
    _waterfall = _trace(artwork.waterfall, size);
    _river = [for (final reach in artwork.river) _trace(reach, size)];
    _trail = _trace(artwork.trail.reversed.toList(), size);
  }

  static Offset _point(Offset point, Size size) =>
      Offset(point.dx * size.width, point.dy * size.height);

  // Round each waypoint while keeping the joins on the painted corridor.
  static PathMetric _trace(List<Offset> anchors, Size size) {
    final points = anchors.map((point) => _point(point, size)).toList();
    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (var i = 1; i < points.length - 1; i++) {
      final p = points[i];
      final mid = Offset.lerp(p, points[i + 1], .5)!;
      path.quadraticBezierTo(p.dx, p.dy, mid.dx, mid.dy);
    }
    path.lineTo(points.last.dx, points.last.dy);
    return path.computeMetrics().single;
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    if (_size != size) _fit(size);

    final t = reduced ? 0.0 : clock.value;
    final unit = (size.width / (artwork.wide ? 650 : 430)).clamp(.65, 1.4);
    canvas.save();
    canvas.clipRect(Offset.zero & size);

    if (artwork.night) {
      _lanterns(canvas, size, t, unit);
    }
    if (!reduced) {
      _flow(canvas, _waterfall, t * 15, 4, 2.8 * unit, .49, lanes: 3);
      for (var i = 0; i < _river.length; i++) {
        _flow(canvas, _river[i], t * 7 + i * .13, 4, 1.65 * unit, .34);
      }
      _ripples(canvas, size, t, unit);
      _leaves(canvas, size, t, unit);
      if (artwork.night) _fireflies(canvas, size, t, unit);
    }
    if (guide) {
      final p = (t / .78).clamp(0.0, 1.0);
      final pose = _trail.getTangentForOffset(p * _trail.length)!;
      final opacity = reduced ? 1.0 : math.min(1.0, (1 - p) * 10);
      _butterfly(
        canvas,
        pose.position,
        pose.angle + math.pi / 2,
        t,
        unit,
        opacity,
      );
    } else if (!reduced && !artwork.night && !hideAmbientButterfly) {
      final p = ((t - .24) / .27).clamp(0.0, 1.0);
      final opacity = math.sin(p * math.pi);
      final center = _point(artwork.pond.center, size);
      final position =
          center +
          Offset(
            (p - .55) * 80 * unit,
            (-12 - 22 * math.sin(p * math.pi)) * unit,
          );
      _butterfly(canvas, position, .34, t, unit * .83, opacity);
    }
    canvas.restore();
  }

  void _flow(
    Canvas canvas,
    PathMetric path,
    double time,
    int count,
    double width,
    double intensity, {
    int lanes = 1,
  }) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = width;
    final color = artwork.night
        ? const Color(0xff94d3e9)
        : const Color(0xffd6f3e9);
    for (var lane = 0; lane < lanes; lane++) {
      canvas.save();
      canvas.translate((lane - (lanes - 1) / 2) * width * 1.3, 0);
      for (var i = 0; i < count; i++) {
        final phase = (time + i / count + lane * .127) % 1.0;
        final position = (phase * 1.20 - .10) * path.length;
        final start = math.max(0.0, position - path.length * .15);
        final end = math.min(path.length, position);
        if (start >= end) continue;
        paint.color = color.withValues(
          alpha: intensity * math.sin(phase * math.pi),
        );
        canvas.drawPath(path.extractPath(start, end), paint);
      }
      canvas.restore();
    }
  }

  void _ripples(Canvas canvas, Size size, double t, double unit) {
    final pond = artwork.pond;
    final bounds = Rect.fromPoints(
      _point(pond.topLeft, size),
      _point(pond.bottomRight, size),
    );
    canvas.save();
    canvas.clipPath(Path()..addOval(bounds));
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = unit;
    for (var i = 0; i < 3; i++) {
      final phase = (t * 6 + i * .34) % 1;
      final center =
          bounds.center +
          Offset(
            (i - 1) * bounds.width * .22,
            (i.isEven ? .13 : -.18) * bounds.height,
          );
      paint.color = const Color(
        0xffe1f7e6,
      ).withValues(alpha: .43 * math.sin(phase * math.pi));
      canvas.drawOval(
        Rect.fromCenter(
          center: center,
          width: (7 + 26 * phase) * unit,
          height: (2 + 8 * phase) * unit,
        ),
        paint,
      );
    }
    canvas.restore();
  }

  void _lanterns(Canvas canvas, Size size, double t, double unit) {
    for (var i = 0; i < artwork.lanterns.length; i++) {
      final shimmer = .75 + .25 * math.sin(t * (i % 2 + 4) * 2 * math.pi + i);
      _glow(canvas, _point(artwork.lanterns[i], size), 8 * unit, .32 * shimmer);
    }
  }

  void _fireflies(Canvas canvas, Size size, double t, double unit) {
    for (final (i, p) in artwork.foliage.indexed) {
      for (var j = 0; j < 2; j++) {
        final theta = (t * (3 + j) + (i + j) * .43) * 2 * math.pi;
        final point =
            _point(p, size) +
            Offset(14 * math.sin(theta), -14 + j * 12 + 7 * math.cos(theta)) *
                unit;
        _glow(
          canvas,
          point,
          4.5 * unit,
          .47 * math.pow(math.max(0, math.sin(theta)), 2),
        );
      }
    }
  }

  void _glow(Canvas canvas, Offset point, double radius, num alpha) {
    final bounds = Rect.fromCircle(center: point, radius: radius);
    canvas.drawCircle(
      point,
      radius,
      Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xffffc05b).withValues(alpha: alpha.toDouble()),
            Colors.transparent,
          ],
        ).createShader(bounds),
    );
  }

  void _leaves(Canvas canvas, Size size, double t, double unit) {
    final paint = Paint()
      ..color = artwork.night
          ? const Color(0x4529442c)
          : const Color(0x4a436626);
    for (final (i, p) in artwork.foliage.indexed) {
      canvas.save();
      final anchor = _point(p, size);
      canvas.translate(anchor.dx, anchor.dy);
      canvas.scale(i.isEven ? unit : -unit, unit);
      canvas.rotate(.34 + .14 * math.sin(t * 8 * math.pi + i));
      canvas.drawPath(
        Path()
          ..moveTo(0, 0)
          ..quadraticBezierTo(6, -6, 17, -4)
          ..quadraticBezierTo(12, 2, 0, 0),
        paint,
      );
      canvas.restore();
    }
  }

  void _butterfly(
    Canvas canvas,
    Offset point,
    double angle,
    double t,
    double unit,
    double opacity,
  ) {
    if (opacity < .01) return;
    final flap = .40 + .60 * math.sin(t * 2 * math.pi * 72).abs();
    canvas.save();
    canvas.translate(point.dx, point.dy);
    canvas.rotate(angle);
    canvas.scale(unit);
    final wing = Path()
      ..moveTo(0, 0)
      ..cubicTo(3, -6, 8, -6, 6, 0)
      ..cubicTo(8, 4, 3, 5, 0, 2)
      ..close();
    final fill = Paint()
      ..color = const Color(0xffdf9e53).withValues(alpha: opacity);
    final edge = Paint()
      ..color = const Color(0xff55392e).withValues(alpha: opacity)
      ..style = PaintingStyle.stroke
      ..strokeWidth = .7;
    for (final side in [-1, 1]) {
      canvas.save();
      canvas.scale(flap * side, 1);
      canvas.drawPath(wing, fill);
      canvas.drawPath(wing, edge);
      canvas.restore();
    }
    canvas.drawLine(const Offset(0, -2), const Offset(0, 4), edge);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_WorldAtmospherePainter oldDelegate) =>
      oldDelegate.artwork != artwork ||
      oldDelegate.clock != clock ||
      oldDelegate.reduced != reduced ||
      oldDelegate.guide != guide;
}
