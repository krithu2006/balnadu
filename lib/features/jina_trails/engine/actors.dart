import 'dart:math' as math;
import 'dart:ui';

import '../characters/characters.dart';
import 'terrain.dart';

/// Ground is independent of visual elevation. The baked root advances only
/// while unsupported. A new destination changes the next landing, never the
/// stride already in progress.
class TrailWalker {
  TrailWalker(this.actor, this.ground, this.foot);
  final TrailCharacter actor;
  final TrailGround ground;
  Offset foot;
  Offset? _landing;
  Offset? get landing => _landing;
  bool get striding => _landing != null;
  bool get moving => striding || _route.isNotEmpty;
  List<Offset> _route = [];
  Offset? get target => _route.lastOrNull ?? _landing;
  void Function(Offset)? onLand;
  void Function()? onTouch;
  void Function()? _arrive;
  TrailFacing? _look;
  late Offset _start;
  double _nominal = 1, _tempo = 1;
  int _run = 0;
  bool _done = false;

  bool walkTo(Offset at, {TrailFacing? face, void Function()? arrived}) {
    final plan = ground.plan(_landing ?? foot, at);
    if (plan == null) return false;
    // Do not let a queued listening gesture delay a new destination.
    if (!striding && !actor.motion.turns) actor.cancelPending();
    _route = plan;
    _arrive = arrived;
    _look = face;
    return true;
  }

  void cancel() {
    _route.clear();
    _look = null;
    _arrive = null;
    _run = 0;
  }

  bool get resting => actor.motions[actor.motion]!.repeats;

  void _next() {
    while (_route.isNotEmpty && (_route.first - foot).distance < .01) {
      _route.removeAt(0);
    }
    final dx = _route.isEmpty ? 0.0 : _route.first.dx - foot.dx;
    final dir = dx.abs() < 2
        ? (_route.isEmpty ? _look : null)
        : dx > 0
        ? TrailFacing.right
        : TrailFacing.left;
    if (dir != null && actor.facing != dir) {
      actor.face(dir);
      _run = 0;
      return;
    }
    if (_route.isEmpty) {
      final finish = _arrive;
      cancel();
      finish?.call();
      return;
    }
    final delta = _route.first - foot;
    final length = delta.distance;
    final carrying = actor.posture == TrailPosture.carrying;
    final motion = switch (actor.animal) {
      TrailAnimal.minku =>
        carrying
            ? TrailMotion.carryHop
            : length < 62
            ? TrailMotion.slowHop
            : _run > 0 && length > 133
            ? TrailMotion.quickHop
            : TrailMotion.hop,
      TrailAnimal.chintu =>
        carrying ? TrailMotion.carryHop : TrailMotion.scamper,
      TrailAnimal.chikki => TrailMotion.fly,
      TrailAnimal.gajju => TrailMotion.walk,
      TrailAnimal.mother => TrailMotion.idle,
    };
    final stride = actor.displacement(motion).dx;
    if (stride.abs() < .01) {
      cancel();
      return;
    }
    final count = math.max(1, (length / stride.abs()).round());
    final next = count == 1 ? _route.first : foot + delta / count.toDouble();
    if (!ground.clear(foot, next)) {
      cancel();
      return;
    }
    _nominal = stride;
    _start = foot;
    actor.position.setZero();
    _tempo = length < 62
        ? 1.5
        : _run == 0
        ? 1.12
        : count == 1
        ? 1.05
        : 1.22;
    _done = false;
    final result = actor.play(
      motion,
      onSignal: (s) {
        if (s == TrailSignal.touchDown || s == TrailSignal.footfall) {
          onTouch?.call();
        }
      },
      onComplete: () => _done = true,
    );
    if (result != MotionResult.started) {
      cancel();
      return;
    }
    _landing = next;
    _run++;
  }

  void step(double dt) {
    if (!striding && resting && (_route.isNotEmpty || _arrive != null)) _next();
    actor.update(
      dt *
          (striding
              ? _tempo
              : actor.motion.turns
              ? 1.65
              : 1),
    );
    if (!striding) return;
    final t = (actor.x / _nominal).clamp(0.0, 1.0);
    foot = _done ? _landing! : Offset.lerp(_start, _landing, t)!;
    if (_done) {
      _landing = null;
      actor.position.setZero();
      onLand?.call(foot);
    }
  }

  void paint(Canvas canvas) {
    canvas.save();
    canvas.translate(foot.dx - actor.x, foot.dy - actor.y);
    actor.renderTree(canvas);
    canvas.restore();
  }

  Offset approach(Offset item, TrailMotion motion, TrailSignal cue) {
    final p = actor.markerSocket(motion, cue, facing: TrailFacing.right);
    return item - Offset(p.x - actor.x, p.y - actor.y);
  }
}

class Companion {
  Companion(this.walker, {this.radius = 240});
  final TrailWalker walker;
  final double radius;
  bool close = false;
  double _rest = 0;
  TrailCharacter get actor => walker.actor;

  bool guide(Offset point, void Function() arrived) {
    if (actor.animal == TrailAnimal.mother) return false;
    return walker.walkTo(point, arrived: arrived);
  }

  void react(TrailMotion action) {
    if (!walker.moving && actor.motions.containsKey(action)) actor.play(action);
  }

  void update(double dt, Offset player, {bool conversation = false}) {
    final d = player - walker.foot;
    final within = d.distance < radius;
    if (!walker.moving && walker.resting) {
      if (within && d.dx.abs() > 12) {
        actor.face(d.dx > 0 ? TrailFacing.right : TrailFacing.left);
      }
      if (within && !close && !conversation) react(TrailMotion.listen);
      _rest += dt;
      if (_rest > 4 && !conversation) {
        _rest = 0;
        react(within ? TrailMotion.ears : TrailMotion.blink);
      }
    }
    close = within;
    walker.step(dt);
  }
}
