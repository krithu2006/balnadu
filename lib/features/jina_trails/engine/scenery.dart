part of 'game.dart';

/// A single Flame world child owns the ordered paint pass. No image decoding,
/// layout, widget construction, offscreen blurs or saveLayer in the frame loop.
class _Scenery extends Component {
  _Scenery(this.g);
  final HomeGame g;
  final _bitmap = Paint()..filterQuality = FilterQuality.low;
  final _glint = Paint();
  final _ring = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2.6;
  final _watch = Stopwatch();
  final _shade = Paint()
    ..shader = Gradient.linear(const Offset(0, 745), const Offset(0, 873), [
      const Color(0x00103028),
      const Color(0xff123e34),
    ]);
  final _sun = Paint()
    ..shader = Gradient.radial(const Offset(180, 220), 430, [
      const Color(0x28ffde7f),
      const Color(0x00ffdf67),
    ]);
  late final _actors = [g.player, ...g.cast.values.map((n) => n.walker)];
  final _rects = <String, Rect>{};
  double get time => g.reduced ? 0 : g.clock;
  void _art(
    Canvas c,
    String id,
    double x,
    double y,
    double w, {
    double sway = 0,
  }) {
    if ((x + w / 2 - g.lens.centre).abs() > g.lens.width / 2 + w * .55) return;
    final image = g.bank.images[id]!;
    final src = _rects.putIfAbsent(
      id,
      () =>
          Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
    );
    final h = w * src.height / src.width;
    if (sway != 0) {
      c.save();
      c.translate(x + w / 2, y + h);
      c.rotate(sway);
      c.drawImageRect(image, src, Rect.fromLTWH(-w / 2, -h, w, h), _bitmap);
      c.restore();
    } else {
      c.drawImageRect(image, src, Rect.fromLTWH(x, y, w, h), _bitmap);
    }
  }

  void _landscape(Canvas c) {
    final x = g.lens.centre;
    for (final l in g.scene.layers) {
      final offset = g.reduced
          ? 0.0
          : (1 - l.speed) * math.max(0.0, x - g.lens.width / 2);
      if (l.art == 'trail') {
        // Lock the playing strip to world coordinates, while the distant
        // tree line moves more slowly. Separate the two at the grass edge.
        final image = g.bank.images[l.art]!;
        final w = image.width.toDouble(), h = image.height.toDouble();
        final seam = h * .688;
        final split = l.y + seam * l.width / w;
        c.drawImageRect(
          image,
          Rect.fromLTRB(0, 0, w, seam),
          Rect.fromLTRB(l.x + offset, l.y, l.x + offset + l.width, split + .5),
          _bitmap,
        );
        c.drawImageRect(
          image,
          Rect.fromLTRB(0, seam, w, h),
          Rect.fromLTRB(l.x, split, l.x + l.width, l.y + h * l.width / w),
          _bitmap,
        );
      } else {
        _art(c, l.art, l.x + offset, l.y, l.width);
      }
    }
    for (final p in g.scene.plants) {
      _art(
        c,
        p.art,
        p.x + (1 - p.speed) * x,
        p.y,
        p.width,
        sway: math.sin(time * p.frequency) * p.angle,
      );
    }
    for (final water in g.scene.water) {
      c.save();
      c.clipRect(water);
      _glint.color = const Color(0x80fffbd9);
      for (var i = 0; i < 11; i++) {
        final dx = (i * 43 + time * 12) % water.width;
        final dy = (i * 17 + 3 * math.sin(time + i)) % water.height;
        c.drawOval(
          Rect.fromCenter(
            center: water.topLeft + Offset(dx, dy),
            width: 12 + 5 * math.cos(time + i),
            height: 1.6,
          ),
          _glint,
        );
      }
      c.restore();
    }
    if (x - g.lens.width / 2 < 620) {
      c.drawRect(const Rect.fromLTWH(-50, -80, 700, 750), _sun);
    }
    if (!g.reduced) {
      for (int i = 0; i < 24; i++) {
        final dx = (i * 137.17 + time * 5 + 4 * math.sin(i + time)) % 1460;
        if ((dx - x).abs() > g.lens.width * .52) continue;
        final dy = 580 - (time * (7 + i % 8) + i * 31) % 530;
        _glint.color = Color.fromARGB(
          (125 + 90 * math.sin(i + time * 1.3)).round(),
          255,
          246,
          177,
        );
        c.drawCircle(Offset(dx, dy), i % 3 + .65, _glint);
      }
    }
  }

  void _target(Canvas c, Offset at, {bool small = false}) {
    final r = (small ? 15.0 : 21.0) + math.sin(time * 3) * 2;
    _glint.color = const Color(0x69fff4ac);
    final oval = Rect.fromCenter(center: at, width: r * 2.55, height: r * 1.1);
    c.drawOval(oval, _glint);
    _ring.color = const Color(0xff8b5824);
    _ring.strokeWidth = 4.5;
    c.drawOval(oval, _ring);
    _ring.color = const Color(0xfffff7c5);
    _ring.strokeWidth = 2.6;
    c.drawOval(oval, _ring);
  }

  void _objects(Canvas c) {
    final props = g.scene.props;
    if (g.lens.centre + g.lens.width / 2 < 495 && g.marker == null) return;
    final at = props['visitor']!.at;
    if (!g.state.talking && g.primary == HomeAction.visitor) _target(c, at);
    _art(
      c,
      'visitor',
      at.dx - 47,
      at.dy - 41,
      94,
      sway: math.sin(time * 1.7) * .04,
    );
    final plum = props['plum']!.at, basket = props['share']!.at;
    if (g.shownFruit == 'ground') {
      _target(c, plum + const Offset(3, 14), small: true);
      g.items.draw(c, TrailItem.plum, plum, 112, TrailAnimal.minku);
    }
    if (g.shownFruit == 'paw') _target(c, basket + const Offset(0, 17));
    g.items.draw(
      c,
      TrailItem.basket,
      basket - const Offset(0, 16),
      208,
      TrailAnimal.minku,
    );
    if (g.shownFruit == 'basket') {
      g.items.draw(
        c,
        TrailItem.plum,
        basket - const Offset(4, 4),
        112,
        TrailAnimal.minku,
      );
    }
    if (!g.state.arrived && g.state.facts.contains('passed')) {
      _target(c, props['grove']!.at);
    }
    final target = g.marker;
    if (target != null) _target(c, target);
  }

  void _foreground(Canvas c) {
    final parallax = g.reduced ? 0.0 : (g.lens.centre - 200) * .105;
    for (var i = 0; i < 7; i++) {
      final x = i * 274 - 135 - parallax;
      _art(
        c,
        g.scene.foreground[i % g.scene.foreground.length],
        x,
        i.isEven ? 674 : 716,
        254,
        sway: g.reduced ? 0 : .025 * math.sin(time * 1.42 + i * 1.71),
      );
    }
    c.drawRect(const Rect.fromLTWH(-30, 745, 1500, 199), _shade);
  }

  @override
  void render(Canvas canvas) {
    if (!g.loadedScene || g._dead) return;
    if (g.measure != null) {
      _watch
        ..reset()
        ..start();
    }
    _landscape(canvas);
    _objects(canvas);
    if (g.measure != null) _watch.stop();
    _actors.sort((a, b) => a.foot.dy.compareTo(b.foot.dy));
    for (final w in _actors) {
      if ((w.foot.dx - g.lens.centre).abs() <
          g.lens.width / 2 + w.actor.width / 2) {
        w.paint(canvas);
      }
    }
    if (g.measure != null) _watch.start();
    _foreground(canvas);
    g.measure?.call('environmentUs', _watch.elapsedMicroseconds);
  }
}
