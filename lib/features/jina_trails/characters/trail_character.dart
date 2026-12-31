part of 'characters.dart';

/// A mounted actor owns one atlas lease. Load before adding it to a Flame
/// parent. Removal is terminal. Dispose manually if mounting was cancelled.
/// Position is always the centre of the support plane, in parent coordinates.
final class TrailCharacter extends PositionComponent {
  TrailCharacter._(
    this.animal,
    this._library,
    _Art art,
    Vector2? at,
    double referenceHeight,
    this._facing,
    this._posture,
    this._reduced,
  ) : _render = _Renderer(art),
      _unit = referenceHeight * art.model.scale / art.model.height,
      super(
        position: at,
        anchor: Anchor.bottomCenter,
        size: Vector2(
          referenceHeight *
              art.model.scale *
              art.model.width /
              art.model.height,
          referenceHeight * art.model.scale,
        ),
      ) {
    _begin(null, blend: false);
  }

  static Future<TrailCharacter> load(
    CharacterLibrary library,
    TrailAnimal animal, {
    Vector2? position,
    double referenceHeight = 96,
    TrailFacing facing = TrailFacing.right,
    TrailPosture posture = TrailPosture.normal,
    bool reducedMotion = false,
  }) async {
    if (!referenceHeight.isFinite || referenceHeight <= 0) {
      throw ArgumentError.value(referenceHeight, 'referenceHeight');
    }
    final art = await library._acquire(animal);
    try {
      if (!art.model.motions.values.any(
        (m) => m.repeats && m.from == posture,
      )) {
        throw ArgumentError.value(
          posture,
          'posture',
          'No resting pose for this animal',
        );
      }
      return TrailCharacter._(
        animal,
        library,
        art,
        position,
        referenceHeight,
        facing,
        posture,
        reducedMotion,
      );
    } catch (_) {
      library._release(animal);
      rethrow;
    }
  }

  final TrailAnimal animal;
  final CharacterLibrary _library;
  final _Renderer _render;
  final double _unit;
  TrailFacing _facing;
  TrailPosture _posture;
  late TrailPosture _destination;
  bool _reduced;
  bool _paused = false, _disposed = false, _holding = false, _updating = false;
  bool _reducedTake = false;
  bool _skipSupport = false;
  double _progress = 0, _blendSpan = 0;
  int _marker = 0;
  late MotionDefinition _clip;
  MotionRequest? _request, _queued;

  /// Optional attached artwork. The level retains ownership of the item
  /// and can transfer it at exactly the grasp and release signals.
  TrailAttachment? attachment;
  bool showShadow = true;
  TrailFacing get facing => _facing;
  TrailPosture get posture => _posture;
  bool get paused => _paused;
  bool get isDisposed => _disposed;
  bool get holdingSupport => _holding;
  bool get reducedMotion => _reduced;
  double get progress => _progress;
  int get contactMask => _render.contacts;
  Map<TrailMotion, MotionDefinition> get motions => _render.model.motions;
  TrailMotion get motion => _clip.motion;
  TrailMotion? get pending => _queued?.motion;
  double get duration => _reducedTake && !_clip.repeats
      ? math.min(0.3, _clip.seconds)
      : _clip.seconds;

  /// Settings changes apply at a contact boundary for the active action.
  set reducedMotion(bool value) {
    _reduced = value;
    if (!_disposed && _clip.repeats) {
      _reducedTake = value;
      _sample(_progress);
    }
  }

  void pause() {
    _paused = true;
  }

  void resume() {
    _paused = false;
  }

  void releaseSupport() {
    _holding = false;
  }

  /// Local position in component coordinates. Apply the component transform
  /// to obtain a parent-space point (including camera-independent root motion).
  ui.Offset localSocket(TrailSocket joint) {
    final p = _render.socket(joint);
    return ui.Offset(
      width / 2 + p.dx * _unit * _facing.sign,
      height + p.dy * _unit,
    );
  }

  Vector2 parentSocket(TrailSocket joint) {
    final p = localSocket(joint);
    return positionOf(Vector2(p.dx, p.dy));
  }

  /// Plan an exchange before requesting the motion. This predicts the parent
  /// coordinate of a socket at a cue, starting at the current ground point.
  /// It neither allocates another texture nor advances playback.
  Vector2 markerSocket(
    TrailMotion action,
    TrailSignal signal, {
    TrailSocket joint = TrailSocket.grip,
    TrailFacing? facing,
  }) {
    final def = motions[action];
    final mark = def?.markers.where((v) => v.signal == signal).firstOrNull;
    if (def == null || mark == null) {
      throw ArgumentError('Motion does not have that signal');
    }
    final model = _render.model;
    final at = mark.fraction * def._steps;
    final a = (def._start + at.floor()) * model.stride;
    final b = (def._start + at.ceil()) * model.stride;
    double value(int i) =>
        (model.data[a + i] +
            (model.data[b + i] - model.data[a + i]) * (at - at.floor())) *
        _unit /
        16;
    final start = (facing ?? _facing).sign;
    final side =
        def.markers.any(
          (m) => m.signal == TrailSignal.face && m.fraction <= mark.fraction,
        )
        ? -start
        : start;
    final j = _prefix + joint.index * 2;
    final socket = positionOf(
      Vector2(width / 2 + side * value(j), height + value(j + 1)),
    );
    return socket..add(Vector2(start * value(0), value(1)));
  }

  /// Reverse at the next supported boundary. Multiple taps toward the
  /// same destination do not enqueue multiple turns.
  MotionResult face(TrailFacing target) {
    if (_disposed) return MotionResult.disposed;
    final inTurn = motion.turns && _marker == 0;
    final after = inTurn ? _facing.opposite : _facing;
    if (target == after) {
      if (pending?.turns ?? false) cancelPending();
      return MotionResult.alreadyFacing;
    }
    if (pending?.turns ?? false) return MotionResult.queued;
    return play(_turnFor(_destination));
  }

  TrailMotion _turnFor(TrailPosture p) =>
      p == TrailPosture.carrying ? TrailMotion.carryTurn : TrailMotion.turn;

  /// Nominal delta, including model and drawing scale. Use this before
  /// accepting a route segment. The component applies the movement itself.
  ui.Offset displacement(TrailMotion action, {TrailFacing? facing}) {
    final def = motions[action];
    if (def == null) throw ArgumentError.value(action, 'action');
    final m = _render.model;
    final i = (def._start + def._steps) * m.stride;
    return ui.Offset(
      m.data[i] * _unit * (facing ?? _facing).sign / 16,
      m.data[i + 1] * _unit / 16,
    );
  }

  MotionResult play(
    TrailMotion action, {
    void Function(TrailSignal)? onSignal,
    void Function()? onComplete,
    void Function()? onCancel,
    bool holdSupport = false,
  }) => request(
    MotionRequest(
      action,
      onSignal: onSignal,
      onComplete: onComplete,
      onCancel: onCancel,
      holdSupport: holdSupport,
    ),
  );

  MotionResult request(MotionRequest next) {
    if (_disposed) return MotionResult.disposed;
    final key = next.motion == TrailMotion.turn
        ? _turnFor(_destination)
        : next.motion;
    final def = motions[key];
    if (def == null) return MotionResult.unsupported;
    if (def.from != _destination) {
      return MotionResult.wrongPosture;
    }
    if (_clip.repeats) {
      final old = _request;
      _begin(next, blend: true);
      old?.onCancel?.call();
      return MotionResult.started;
    }
    final old = _queued;
    if (old != null && _priority(next.motion) < _priority(old.motion)) {
      return MotionResult.busy;
    }
    _queued = next;
    old?.onCancel?.call();
    return old == null ? MotionResult.queued : MotionResult.replaced;
  }

  int _priority(TrailMotion action) => switch (action) {
    TrailMotion.stop || TrailMotion.settle => 3,
    TrailMotion.collect ||
    TrailMotion.place ||
    TrailMotion.share ||
    TrailMotion.offer ||
    TrailMotion.brace ||
    TrailMotion.interact ||
    TrailMotion.pile => 2,
    TrailMotion.idle || TrailMotion.breathe || TrailMotion.blink => 0,
    _ => 1,
  };

  void cancelPending() {
    final old = _queued;
    _queued = null;
    old?.onCancel?.call();
  }

  /// Finish the committed step or transfer, and cancel future travel.
  /// A support hold is released. Pause remains an independent owner decision.
  void stopSafely() {
    _holding = false;
    _skipSupport = true;
    cancelPending();
    if (_disposed || _destination != TrailPosture.normal) return;
    final stop = motions.containsKey(TrailMotion.stop)
        ? TrailMotion.stop
        : TrailMotion.settle;
    if (motions.containsKey(stop) && motion != stop) play(stop);
  }

  void _begin(MotionRequest? request, {required bool blend}) {
    _skipSupport = false;
    final idle = switch (_posture) {
      TrailPosture.normal => TrailMotion.idle,
      TrailPosture.carrying => TrailMotion.carry,
      TrailPosture.perched => TrailMotion.rest,
    };
    _request = request;
    final key = request?.motion ?? idle;
    _clip = motions[key == TrailMotion.turn ? _turnFor(_posture) : key]!;
    _destination = _clip.to;
    _reducedTake = _reduced;
    _blendSpan = blend && !_reduced ? math.min(0.17, 0.085 / duration) : 0;
    if (_blendSpan > 0) _render.beginBlend();
    _marker = 0;
    _holding = false;
    _progress = 0;
    _sample(0);
  }

  void _sample(double at) {
    var visible = at;
    if (_reducedTake) {
      if (_clip.repeats) {
        visible = 0;
      } else if (_clip.markers.any((m) => m.signal == TrailSignal.liftOff) ||
          displacement(motion) != ui.Offset.zero ||
          motion.turns) {
        final boundary = _clip.markers
            .where((m) => m.signal == TrailSignal.touchDown)
            .firstOrNull;
        visible = at >= (boundary?.fraction ?? 0.5) ? 1 : 0;
      } else {
        final key = _clip.markers.firstOrNull?.fraction ?? 0.5;
        visible = at < 0.22
            ? 0
            : at > 0.80
            ? 1
            : key;
      }
    }
    final mix = _blendSpan > 0 ? (at / _blendSpan).clamp(0.0, 1.0) : 1.0;
    _render.sample(_clip, visible, blend: mix * mix * (3 - 2 * mix));
  }

  void _move(double next) {
    final previous = _render.travel;
    _progress = next;
    _sample(next);
    final delta = _render.travel - previous;
    position.x += delta.dx * _unit * _facing.sign;
    position.y += delta.dy * _unit;
  }

  void _signal(TrailSignal signal) {
    if (signal == TrailSignal.face) _facing = _facing.opposite;
    if (signal == TrailSignal.grasp) _posture = TrailPosture.carrying;
    if (signal == TrailSignal.release) _posture = TrailPosture.normal;
    if (signal == TrailSignal.support &&
        !_skipSupport &&
        (_request?.holdSupport ?? false)) {
      _holding = true;
    }
    _request?.onSignal?.call(signal);
  }

  void _finish() {
    final old = _request;
    final next = _queued;
    _queued = null;
    _posture = _destination;
    if (_clip.repeats && next == null) {
      _request = null;
      _blendSpan = 0;
      _progress = 0;
      _sample(0);
    } else {
      _begin(next, blend: false);
    }
    old?.onComplete?.call();
  }

  @override
  void update(double dt) {
    if (!dt.isFinite || dt < 0) throw ArgumentError.value(dt, 'dt');
    if (_updating) throw StateError('Do not advance playback recursively');
    if (_disposed || _paused || _holding || dt == 0) return;
    super.update(dt);
    _updating = true;
    try {
      var remaining = dt;
      while (remaining > 0 && !_paused && !_disposed && !_holding) {
        if (_clip.repeats && _request == null && remaining >= duration) {
          remaining %= duration;
        }
        final marker = _marker < _clip.markers.length
            ? _clip.markers[_marker]
            : null;
        final end = marker?.fraction ?? 1.0;
        final wait = (end - _progress) * duration;
        if (remaining + 1e-10 < wait) {
          _move(_progress + remaining / duration);
          break;
        }
        remaining = math.max(0.0, remaining - wait);
        _move(end);
        if (marker != null) {
          _marker++;
          _signal(marker.signal);
        }
        if (end == 1 &&
            !_disposed &&
            !_holding &&
            _marker == _clip.markers.length) {
          _finish();
        }
      }
    } finally {
      _updating = false;
    }
  }

  @override
  void render(ui.Canvas canvas) {
    if (_disposed) return;
    canvas.save();
    canvas.translate(width / 2, height);
    canvas.scale(_unit * _facing.sign, _unit);
    final prop = attachment;
    void drawItem() {
      final point = _render.socket(prop!.socket);
      // The registered front view stays on screen across the face signal.
      // Keep an asymmetric item aligned to that drawing until the next cel.
      final hold = motion.turns && _marker > 0 && _render.showingFront;
      if (hold) {
        canvas.save();
        canvas.translate(2 * point.dx, 0);
        canvas.scale(-1, 1);
      }
      prop.draw(canvas, point, _render.model.height, animal);
      if (hold) canvas.restore();
    }

    final inPaws =
        prop != null &&
        animal == TrailAnimal.chintu &&
        _render.hasForegroundPaw &&
        prop.socket == TrailSocket.grip;
    _render.paint(
      canvas,
      shadow: showShadow,
      betweenPaws: inPaws ? drawItem : null,
    );
    if (prop != null && !inPaws) drawItem();
    canvas.restore();
  }

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _render.dispose();
    _library._release(animal);
    attachment = null;
    final active = _request, later = _queued;
    _queued = _request = null;
    active?.onCancel?.call();
    later?.onCancel?.call();
  }

  @override
  void onRemove() {
    dispose();
    super.onRemove();
  }
}
