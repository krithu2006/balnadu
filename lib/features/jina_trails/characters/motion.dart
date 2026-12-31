part of 'characters.dart';

enum TrailAnimal { minku, mother, chintu, chikki, gajju }

enum TrailFacing {
  left(-1),
  right(1);

  const TrailFacing(this.sign);
  final int sign;
  TrailFacing get opposite => this == left ? right : left;
}

enum TrailMotion {
  idle,
  breathe,
  blink,
  listen,
  lookAhead,
  ears,
  turn,
  nod,
  settle,
  lookBack,
  sniff,
  start,
  slowHop,
  hop,
  quickHop,
  retreat,
  land,
  stop,
  sit,
  rest,
  think,
  curious,
  happy,
  surprise,
  concern,
  collect,
  carry,
  carryHop,
  carryTurn,
  sag,
  place,
  offer,
  inspect,
  interact,
  point,
  brace,
  celebrate,
  talk,
  reassure,
  farewell,
  lean,
  tail,
  scamper,
  share,
  pile,
  hover,
  wings,
  fly,
  ascend,
  descend,
  rise,
  guide,
  react,
  wait,
  depart,
  trunk,
  walk,
  invite;

  bool get turns => this == turn || this == carryTurn;
}

enum TrailPosture { normal, carrying, perched }

enum TrailSignal {
  ready,
  push,
  liftOff,
  touchDown,
  gather,
  face,
  grasp,
  release,
  inspect,
  touch,
  indicate,
  support,
  releaseSupport,
  footfall,
  guide,
}

/// Grip is Minku's muzzle or Chintu's paws. Tip is the nose, antenna or
/// end of the trunk. All sockets follow mirroring, articulation and scale.
enum TrailSocket { grip, eye, back, hind, fore, tip }

enum MotionResult {
  alreadyFacing,
  started,
  queued,
  replaced,
  unsupported,
  wrongPosture,
  busy,
  disposed,
}

typedef MotionMarker = ({TrailSignal signal, double fraction});

final class MotionDefinition {
  MotionDefinition._(this.motion, Map<String, dynamic> json)
    : _start = json['start'] as int,
      _steps = json['steps'] as int,
      seconds = (json['seconds'] as num).toDouble(),
      repeats = json['loop'] as bool,
      from = TrailPosture.values.byName(json['from']),
      to = TrailPosture.values.byName(json['to']),
      markers = List.unmodifiable(
        (json['cues'] as List).map(
          (cue) => (
            signal: TrailSignal.values.byName(cue['name']),
            fraction: (cue['at'] as num).toDouble(),
          ),
        ),
      ) {
    _checked(_start >= 0 && _steps > 0 && seconds.isFinite && seconds > 0);
    var last = 0.0;
    for (final m in markers) {
      _checked(m.fraction >= last && m.fraction > 0 && m.fraction <= 1);
      last = m.fraction;
    }
    _checked(!repeats || (from == to && markers.isEmpty));
  }

  final TrailMotion motion;
  final int _start, _steps;
  final double seconds;
  final bool repeats;
  final TrailPosture from, to;
  final List<MotionMarker> markers;
  int get sampleCount => _steps + 1;
}

/// The player processes markers in order, even across missed frames. A
/// queued request which is superseded receives cancel instead of complete.
final class MotionRequest {
  const MotionRequest(
    this.motion, {
    this.onSignal,
    this.onComplete,
    this.onCancel,
    this.holdSupport = false,
  });

  final TrailMotion motion;
  final void Function(TrailSignal signal)? onSignal;
  final void Function()? onComplete;
  final void Function()? onCancel;

  /// Freeze a brace at its support marker until releaseSupport is called.
  final bool holdSupport;
}
