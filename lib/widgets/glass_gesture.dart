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

  void sample(PointerEvent e, Size size) {
    if (e is PointerDownEvent) {
      _carry = strain;
      x.stop();
      y.stop();
      started = last = e.timeStamp;
      origin = position = e.position;
      velocity = instantaneous = releaseVelocity = Offset.zero;
      distance = 0;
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
    if (e is PointerDownEvent) return;
    // Android commonly reports constant pressure of 1. Ignore that signal.
    final range = e.pressureMax - e.pressureMin;
    final force =
        range > 0 && e.pressure > e.pressureMin && e.pressure < e.pressureMax
        ? (e.pressure - e.pressureMin) / range
        : .5;
    final radius = e.radiusMajor > 0 ? e.radiusMajor.clamp(1, 24) : 10.0;
    final reach =
        size.shortestSide.clamp(42, 90) *
        (.88 - .1 * (force - .5) + .005 * (radius - 10));
    final delta = position - origin;
    final residual = _carry * math.exp(-distance / 12);
    double axis(double d, double v, double carry) {
      final tension = d / reach;
      final speed = (v / 1300).clamp(-1, 1);
      return (carry + tension.clamp(-1, 1) + speed * .33).clamp(-1.32, 1.32);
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
    final speed = (releaseVelocity.distance / 1300).clamp(0, 1);
    final spring = SpringDescription.withDampingRatio(
      mass: 1,
      stiffness: 420.0 + 260 * speed,
      ratio: .68 - .20 * speed,
    );
    void relax(AnimationController a, double v) {
      if (a.value == 0 && v == 0) return;
      a.animateWith(
        SpringSimulation(
          spring,
          a.value,
          0,
          (v / 110).clamp(-11, 11),
          snapToEnd: true,
        ),
      );
    }

    relax(x, releaseVelocity.dx);
    relax(y, releaseVelocity.dy);
  }

  void reset() {
    x.value = 0;
    y.value = 0;
  }

  void dispose() {
    x.dispose();
    y.dispose();
    contact.dispose();
  }
}
