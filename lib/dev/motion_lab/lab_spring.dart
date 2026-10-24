import 'package:flutter/animation.dart';
import 'package:flutter/physics.dart';

/// Local, velocity-preserving springs. Values are unitless (segments or 0..1).
/// No fixed duration: settling follows the simulation's tolerance.
class LabSpring extends AnimationController {
  LabSpring({required super.vsync, super.value = 0}) : super.unbounded();
  double target = 0;
  void retarget(
    double destination, {
    required SpringDescription spring,
    bool reduced = false,
    double? releaseVelocity,
  }) {
    target = destination;
    if (reduced) {
      value = destination;
      return;
    }
    final speed = releaseVelocity ?? velocity;
    animateWith(
      SpringSimulation(
        spring,
        value,
        destination,
        speed,
        tolerance: const Tolerance(distance: .001, velocity: .001),
      ),
    );
  }

  void finish() => value = target;
  static final press = SpringDescription.withDampingRatio(
    mass: 1,
    stiffness: 900,
    ratio: 1,
  );
  static final release = SpringDescription.withDampingRatio(
    mass: 1,
    stiffness: 500,
    ratio: .78,
  );
  static final expansion = SpringDescription.withDampingRatio(
    mass: 1,
    stiffness: 320,
    ratio: .9,
  );
  static final selection = SpringDescription.withDampingRatio(
    mass: 1,
    stiffness: 500,
    ratio: 1,
  );
}
