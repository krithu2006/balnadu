import 'balnadu_motion.dart';
import 'dart:ui' show PointerDeviceKind;
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';

/// Two signed strain axes. Pointer samples own the shape until lift, then
/// the springs inherit its position and velocity. No idle frame callback.
class GlassGesture {
  GlassGesture(TickerProvider vsync)
    : x = AnimationController.unbounded(vsync: vsync),
      y = AnimationController.unbounded(vsync: vsync);
  final AnimationController x, y;
  final contact = ValueNotifier(Alignment.center);
  late final changes = Listenable.merge([x, y, contact]);
  Offset get strain => Offset(x.value, y.value);
  Offset origin = Offset.zero,
      position = Offset.zero,
      instantaneous = Offset.zero,
      velocity = Offset.zero,
      releaseVelocity = Offset.zero;
  Duration started = Duration.zero,
      last = Duration.zero,
      elapsed = Duration.zero;
  double distance = 0;
  Offset _carry = Offset.zero;

  Alignment _anchor = Alignment.center;
  double _low = 1, _high = 0, _filtered = 0;
  int _samples = 0;
  double _load = 0;
  double? get measuredPressure =>
      _samples >= 3 && _high - _low >= .055 ? _filtered : null;

  void _readPressure(PointerEvent e, double seconds) {
    if (e.kind != PointerDeviceKind.touch &&
        e.kind != PointerDeviceKind.stylus &&
        e.kind != PointerDeviceKind.invertedStylus) {
      return;
    }
    final range = e.pressureMax - e.pressureMin;
    if (!range.isFinite || range <= 0 || !e.pressure.isFinite) return;
    final p = ((e.pressure - e.pressureMin) / range).clamp(0.0, 1.0);
    _high = math.max(_high, p);
    _low = math.min(_low, p);
    _filtered = _samples++ == 0
        ? p
        : _filtered + (p - _filtered) * (1 - math.exp(-seconds / .028));
  }

  // The pressure contribution is gated per contact. A constant 1.0 from
  // an Android touchscreen is never interpreted as a forceful press.
  Matrix4 transform(TouchResponse response, double compression, double scale) {
    final dx = x.value.clamp(-1.25, 1.25);
    final dy = y.value.clamp(-1.25, 1.25);
    final base = 1 - (1 - scale + _load * response.squeeze) * compression;
    // Pressing inward from an edge shortens that axis. Pulling outward
    // lengthens it. Reverse smoothly through the middle of the touch.
    double axial(double d, double anchor) =>
        response.stretch *
        ((.96 - .41 * anchor.abs()) * d.abs() + .95 * d * anchor);
    final sx = axial(dx, _anchor.x), sy = axial(dy, _anchor.y);
    return Matrix4.identity()
      ..translateByDouble(response.travel * dx, response.travel * dy, 0, 1)
      ..scaleByDouble(base + sx - .30 * sy, base + sy - .30 * sx, 1, 1);
  }

  void sample(PointerEvent e, Size size) {
    if (e is PointerDownEvent) {
      _carry = strain;
      x.stop();
      y.stop();
      started = last = e.timeStamp;
      origin = position = e.position;
      velocity = instantaneous = releaseVelocity = Offset.zero;
      distance = 0;
      _samples = 0;
      _low = 1;
      _high = _load = 0;
    }
    elapsed = e.timeStamp - started;
    final seconds = (e.timeStamp - last).inMicroseconds / 1e6;
    final step = e.position - position;
    distance += step.distance;
    if (seconds > 0) {
      instantaneous = step / seconds;
      velocity = Offset.lerp(
        velocity,
        instantaneous,
        1 - math.exp(-seconds / .026),
      )!;
    }
    last = e.timeStamp;
    position = e.position;
    if (!size.isEmpty) {
      final p = e.localPosition;
      contact.value = Alignment(
        (2 * p.dx / size.width - 1).clamp(-1, 1),
        (2 * p.dy / size.height - 1).clamp(-1, 1),
      );
    }
    _readPressure(e, seconds);
    if (e is PointerDownEvent) {
      _anchor = contact.value;
      return;
    }
    // The travel is measured in logical pixels. Neither a constant pressure
    // reading nor a synthetic contact radius should change the spring.
    final reach = size.shortestSide.clamp(42, 90) * .88;
    final delta = position - origin;
    final movement = (delta.distance / reach).clamp(0.0, 1.0);
    final pace = (velocity.distance / BalnaduMotion.maxSpeed).clamp(0.0, 1.0);
    _load = (.52 * movement + .46 * pace + .7 * (measuredPressure ?? 0)).clamp(
      0.0,
      1.0,
    );
    final residual = _carry * math.exp(-distance / 12);
    double axis(double d, double v, double carry) {
      final tension = d / reach;
      // Keep a static pull under tension, but damp the speed term as
      // the gesture settles. A reversal never restarts a controller.
      final speed = (v / BalnaduMotion.maxSpeed).clamp(-1, 1);
      final pull = 1.35 * tension / (.85 + tension.abs());
      return (carry + pull + speed * .36).clamp(-1.32, 1.32);
    }

    x.value = axis(delta.dx, velocity.dx, residual.dx);
    y.value = axis(delta.dy, velocity.dy, residual.dy);
  }

  void release([PointerEvent? e]) {
    if (e != null) elapsed = e.timeStamp - started;
    final age = e == null
        ? 0
        : math.max(0, (e.timeStamp - last).inMicroseconds);
    releaseVelocity = e is PointerUpEvent
        ? velocity * math.exp(-age / 45000)
        : Offset.zero;
    final speed = (releaseVelocity.distance / BalnaduMotion.maxSpeed).clamp(
      0.0,
      1.0,
    );
    final spring = BalnaduMotion.strainSpring(speed);
    void relax(AnimationController a, double v) {
      if (a.value == 0 && v == 0) return;
      a.animateWith(
        SpringSimulation(
          spring,
          a.value,
          0,
          (v / 90).clamp(-BalnaduMotion.maxRelease, BalnaduMotion.maxRelease),
          tolerance: const Tolerance(distance: .001, velocity: .02),
          snapToEnd: true,
        ),
      );
    }

    relax(x, releaseVelocity.dx);
    relax(y, releaseVelocity.dy);
  }

  void reset() {
    _load = 0;
    x.value = 0;
    y.value = 0;
  }

  void dispose() {
    x.dispose();
    y.dispose();
    contact.dispose();
  }
}
