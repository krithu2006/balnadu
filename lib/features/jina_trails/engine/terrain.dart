import 'dart:math' as math;
import 'dart:ui';

/// Obstacles are expanded by the actor footprint before any visibility tests.
/// The segments are tested continuously, including during long airborne hops.
class TrailGround {
  TrailGround(this.bounds, Iterable<Rect> obstacles, {double margin = 6})
    : blocked = [for (final box in obstacles) box.inflate(margin)] {
    if (bounds.isEmpty ||
        !bounds.isFinite ||
        blocked.any((b) => b.isEmpty || !b.isFinite)) {
      throw const FormatException('Invalid ground');
    }
  }
  final Rect bounds;
  final List<Rect> blocked;
  bool safe(Offset p) =>
      p.isFinite && bounds.contains(p) && !blocked.any((b) => b.contains(p));
  Offset clamp(Offset p) => Offset(
    p.dx.clamp(bounds.left, bounds.right - .01),
    p.dy.clamp(bounds.top, bounds.bottom - .01),
  );

  bool clear(Offset a, Offset b) {
    if (!safe(a) || !safe(b)) return false;
    final d = b - a;
    for (final box in blocked) {
      var lo = 0.0, hi = 1.0;
      bool axis(double p, double v, double min, double max) {
        if (v.abs() < 1e-9) return p >= min && p <= max;
        final l = (min - p) / v, r = (max - p) / v;
        lo = math.max(lo, math.min(l, r));
        hi = math.min(hi, math.max(l, r));
        return lo <= hi;
      }

      if (axis(a.dx, d.dx, box.left, box.right) &&
          axis(a.dy, d.dy, box.top, box.bottom)) {
        return false;
      }
    }
    return true;
  }

  /// Visibility graph with distance costs. Route planning runs only on intent.
  List<Offset>? plan(Offset from, Offset goal) {
    if (!safe(from) || !safe(goal)) return null;
    if (clear(from, goal)) return [goal];
    final nodes = [
      from,
      goal,
      for (final b in blocked.map((r) => r.inflate(2)))
        ...[b.topLeft, b.topRight, b.bottomLeft, b.bottomRight].where(safe),
    ];
    final dist = List.filled(nodes.length, double.infinity)..[0] = 0;
    final prev = List.filled(nodes.length, -1);
    final open = {for (int i = 0; i < nodes.length; i++) i};
    while (open.isNotEmpty) {
      final i = open.reduce((a, b) => dist[a] < dist[b] ? a : b);
      if (!dist[i].isFinite) return null;
      if (i == 1) {
        final route = <Offset>[];
        for (var k = 1; k > 0; k = prev[k]) {
          route.add(nodes[k]);
        }
        return route.reversed.toList();
      }
      open.remove(i);
      for (final j in open) {
        final cost = dist[i] + (nodes[i] - nodes[j]).distance;
        if (cost < dist[j] && clear(nodes[i], nodes[j])) {
          dist[j] = cost;
          prev[j] = i;
        }
      }
    }
    return null;
  }
}

/// Horizontal framing on a shallow oblique stage. Input and painting use
/// the same centre, anchor and scale, including during a focus pull.
class TrailLens {
  TrailLens(this.extent, this.baseline, this.centre);
  final double extent, baseline;
  double centre, velocity = 0, zoom = 1;
  Size view = const Size(400, 850);
  double get scale => math.min(view.width / 395, view.height / 650) * zoom;
  double get width => view.width / scale;
  double get anchor => view.height * .655;
  double bound(double x) =>
      width >= extent ? extent / 2 : x.clamp(width / 2, extent - width / 2);
  void resize(Size size) {
    if (!size.isEmpty) {
      view = size;
      centre = bound(centre);
    }
  }

  Offset screen(Offset p) => Offset(
    view.width / 2 + (p.dx - centre) * scale,
    anchor + (p.dy - baseline) * scale,
  );
  Offset world(Offset p) => Offset(
    centre + (p.dx - view.width / 2) / scale,
    baseline + (p.dy - anchor) / scale,
  );
  void follow(
    double dt,
    double x, {
    double? focus,
    double lead = 0,
    bool reduced = false,
    double subjectHeight = 112,
  }) {
    final targetZoom = reduced || focus == null
        ? 1.0
        : 1 + (.055 * 112 / subjectHeight).clamp(.0, .07);
    zoom += (targetZoom - zoom) * (1 - math.exp(-4 * dt));
    final target = focus ?? x + (reduced ? 0 : lead.clamp(-52.0, 52.0));
    final dead = focus != null ? 0.0 : width * (reduced ? .17 : .045);
    final delta = target - centre;
    final goal = bound(centre + delta.sign * math.max(0, delta.abs() - dead));
    final k = reduced ? 8.0 : 10.5;
    velocity +=
        ((goal - centre) * k * k - 2 * k * velocity).clamp(-1850.0, 1850.0) *
        dt;
    final next = centre + velocity.clamp(-280.0, 280.0) * dt;
    centre = bound(next);
    if (next != centre) velocity = 0;
  }
}
