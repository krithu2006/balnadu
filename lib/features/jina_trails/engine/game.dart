import 'dart:async';
import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/components.dart' hide Snapshot;
import 'package:flame/game.dart';
import 'package:flutter/foundation.dart';

import '../characters/characters.dart';
import 'actors.dart';
import 'content.dart';
import 'rules.dart';
import 'sound.dart';
import 'stage.dart';
import 'store.dart';
import 'terrain.dart';

export 'stage.dart' show Meter;

part 'scenery.dart';

class HomeGame extends FlameGame {
  HomeGame(
    this.book,
    this.save,
    this.sound, {
    this.measure,
    this.systemReduced = false,
  }) {
    pauseWhenBackgrounded = false;
  }
  final TrailBook book;
  final TrailSave save;
  final TrailSound sound;
  final Meter? measure;
  final loader = WorldLoader();
  late final StageBank bank;
  CharacterLibrary get library => loader.library;
  late final rules = HomeRules(book.scene);
  late final TrailLens lens;
  TrailWalker get player => bank.player;
  Map<TrailAnimal, Companion> get cast => bank.cast;
  final ui = ValueNotifier(0);
  late Snapshot state;
  late Progress progress;
  TrailItems get items => bank.items;

  int _revision = 0;
  bool loadedScene = false, failed = false, recovered = false, systemReduced;
  bool _dead = false, _busy = false, _manual = false, _hidden = false;
  bool _dropTime = true;
  String? message;
  double _acc = 0, clock = 0, _debounce = 0;
  SceneSpec get scene => book.scene;
  bool get stopped => _manual || _hidden || failed;
  bool get reduced => systemReduced || state.options.reduced;
  bool get locked => _busy || !loadedScene || stopped || _dead;
  String text(String id) => book.text(state.options.language, id);
  TrailCharacter get minku => player.actor;
  Companion get mother => cast[TrailAnimal.mother]!;
  String get fruit => state.inventory.positions['plum']!;
  String shownFruit = 'ground';
  Future<void> _tail = Future.value();

  final _timer = Stopwatch();
  Offset? marker;
  Snapshot? _committing;
  int _stride = 0;
  void invalidate() {
    if (!_dead) ui.value++;
  }

  @override
  Color backgroundColor() => const Color(0xff123e34);

  final _boot = Stopwatch();
  Future<void>? _preparation;

  /// Can be started by the host during a route transition. Flame reuses the
  /// same future, including an outstanding database or atlas read.
  Future<void> prepare() => _preparation ??= _prepare();
  Future<void> _prepare() async {
    _boot.start();
    final row = await save.read();
    state = row.state;
    _revision = row.revision;
    progress = row.progress;
    recovered = row.recovered;
    shownFruit = fruit;
    if (_dead) return;
    unawaited(sound.open());
    bank = await loader.enter(
      scene,
      state,
      allowed: () => !_dead && save.lease.valid,
      reduced: reduced,
      measure: measure,
    );
    if (_dead) return;
    save.lease.check();
  }

  @override
  Future<void> onLoad() async {
    try {
      await super.onLoad();
      await prepare();
      if (_dead) return;
      save.lease.check();
      lens = TrailLens(
        scene.extent,
        scene.baseline,
        state.node == 'doorstep'
            ? 223
            : state.talking
            ? 190
            : state.foot.dx,
      );
      camera.viewfinder.anchor = const Anchor(.5, .655);
      _layout();
      player.onLand = _land;
      player.onTouch = () {
        sound.play(_stride++ % 2 == 0 ? Cue.step : Cue.land);
      };
      final scenery = _Scenery(this);
      await world.add(scenery);
      if (_dead) return;
      loadedScene = true;
      if (state.talking) _speak();
      if (state.node == 'crossing' && !stopped) request(HomeAction.grove);
      if (recovered) message = 'restored';
      if (state.carrying) message = 'one';
      sound.mix(state.options, paused: stopped);
      measure?.call('sceneLoadUs', _boot.elapsedMicroseconds);
      invalidate();
    } catch (_) {
      _failure();
    } finally {
      if (_dead) loader.close();
    }
  }

  void _layout() {
    lens.resize(Size(canvasSize.x, canvasSize.y));
    _camera();
  }

  double _lastX = -1;
  void _camera() {
    if ((_lastX - lens.centre).abs() > .0001) {
      camera.viewfinder.position = Vector2(lens.centre, scene.baseline);
      _lastX = lens.centre;
    }
    if ((camera.viewfinder.zoom - lens.scale).abs() > .000001) {
      camera.viewfinder.zoom = lens.scale;
    }
  }

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    if (loadedScene) _layout();
  }

  void _failure() {
    if (_dead) return;
    failed = true;
    pauseEngine();
    sound.mix(defaults, paused: true);
    invalidate();
  }

  void _focus() {
    if (_dead) return;
    if (!save.lease.valid) {
      _failure();
      return;
    }
    _dropTime = true;
    _acc = 0;
    if (stopped) {
      pauseEngine();
    } else {
      resumeEngine();
    }
    if (loadedScene &&
        !stopped &&
        state.node == 'crossing' &&
        !player.moving &&
        !_busy) {
      request(HomeAction.grove);
    }
    if (loadedScene) sound.mix(state.options, paused: stopped);
    if (loadedScene) invalidate();
  }

  void menu(bool open) {
    _manual = open;
    _focus();
  }

  @override
  void lifecycleStateChange(AppLifecycleState state) {
    super.lifecycleStateChange(state);
    _hidden = state != AppLifecycleState.resumed;
    _focus();
  }

  void motionPreference(bool value) {
    systemReduced = value;
    if (loadedScene) {
      for (final a in bank.actors) {
        a.reducedMotion = reduced;
      }
    }
  }

  void configure(Options next) {
    if (!loadedScene || failed || _dead || !save.lease.valid) return;
    state = state.change(options: next);
    motionPreference(systemReduced);
    sound.mix(next, paused: stopped);
    _persist((_committing ?? state).change(options: next));
    invalidate();
  }

  Future<void> _persist(Snapshot value) {
    return _tail = _tail
        .then((_) async {
          if (failed) return;
          _revision = await save.save(_revision, value);
        })
        .catchError((Object _) {
          _failure();
        });
  }

  void _land(Offset foot) {
    final next = rules.land(state, foot, minku.facing == TrailFacing.left);
    if (next == null) {
      _failure();
      return;
    }
    state = next;
    _persist(next);
    if (marker == null) invalidate();
  }

  void repeat() {
    if (locked || !state.talking) return;
    _speak();
    sound.play(Cue.tap);
  }

  void _speak() {
    final l = scene.lines[state.line];
    final clip = scene.voices[l.text]?[state.options.language];
    if (clip != null) sound.voice(clip);
    mother.react(
      l.speaker == TrailAnimal.mother ? l.expression : TrailMotion.listen,
    );
    minku.play(
      l.speaker == TrailAnimal.minku ? l.expression : TrailMotion.listen,
    );
  }

  HomeAction get primary {
    if (state.arrived) return HomeAction.home;
    if (state.talking) return HomeAction.next;
    if (!state.facts.contains('talk') || state.node == 'return') {
      return HomeAction.mother;
    }
    if (!state.facts.contains('seen')) return HomeAction.visitor;
    if (!state.facts.contains('passed')) return HomeAction.around;
    if (state.carrying) return HomeAction.share;
    if (state.node == 'crossing') return HomeAction.grove;
    if (fruit == 'ground' && state.foot.dx < 828) return HomeAction.collect;
    return HomeAction.grove;
  }

  HomeAction? get secondary => state.talking || state.arrived
      ? null
      : state.carrying
      ? HomeAction.putBack
      : primary == HomeAction.collect
      ? HomeAction.grove
      : null;

  Offset _destination(HomeAction action) {
    final fruit = scene.props['plum']!.at;
    return switch (action) {
      HomeAction.mother || HomeAction.home => scene.stops['mother']!,
      HomeAction.visitor => scene.stops['visitor']!,
      HomeAction.around => scene.stops['around']!,
      HomeAction.collect => player.approach(
        fruit,
        TrailMotion.collect,
        TrailSignal.grasp,
      ),
      HomeAction.putBack => player.approach(
        fruit,
        TrailMotion.place,
        TrailSignal.release,
      ),
      HomeAction.share => player.approach(
        scene.props['share']!.at,
        TrailMotion.place,
        TrailSignal.release,
      ),
      HomeAction.grove => scene.stops['grove']!,
      HomeAction.next => state.foot,
    };
  }

  void _hint(String key) {
    message = key;
    invalidate();
  }

  void _withdraw() {
    if (state.node != 'crossing') return;
    state = state.change(node: 'fruit');
    _persist(state);
  }

  void cancel() {
    if (locked) return;
    player.cancel();
    _withdraw();
    marker = null;
    message = null;
    invalidate();
  }

  void _walk(Offset dest, {TrailFacing? face, HomeAction? action}) {
    if (dest.dx > rules.limit(state) + .01 ||
        !player.walkTo(
          dest,
          face: face,
          arrived: () {
            marker = null;
            if (action != null) {
              _perform(action);
            } else {
              invalidate();
            }
          },
        )) {
      _hint('space');
      return;
    }
    if (action != HomeAction.grove) _withdraw();
    marker = dest;
    invalidate();
  }

  void tap(Offset screen) {
    if (locked || state.talking || state.arrived || !save.lease.valid) return;
    final p = lens.world(screen);
    if ((p - (mother.walker.foot - const Offset(0, 66))).distance < 84) {
      request(HomeAction.mother);
      return;
    }
    bool hit(String id, double r) => (p - scene.props[id]!.at).distance < r;
    if (hit('visitor', 57)) {
      request(HomeAction.visitor);
      return;
    }
    if (fruit == 'ground' && hit('plum', 48)) {
      request(HomeAction.collect);
      return;
    }
    if (hit('share', 51)) {
      if (state.carrying) {
        request(HomeAction.share);
      } else {
        _hint(fruit == 'basket' ? 'shared' : 'basket');
      }
      return;
    }
    if (p.dx > scene.stops['grove']!.dx - 102 && p.dy > 339) {
      request(HomeAction.grove);
      return;
    }
    if ((p - (player.foot - const Offset(0, 60))).distance < 38) {
      cancel();
      return;
    }
    if (p.dy < 440) return;
    message = null;
    final ground = scene.ground.clamp(p);
    if (ground.dx > scene.stops['visitor']!.dx - 5 &&
        !state.facts.contains('seen') &&
        state.facts.contains('talk')) {
      request(HomeAction.visitor);
      return;
    }
    if (ground.dx > rules.limit(state)) {
      request(
        state.facts.contains('talk') ? HomeAction.visitor : HomeAction.mother,
      );
      return;
    }
    _walk(ground);
  }

  void request(HomeAction action) {
    if (locked || _debounce > 0 || !save.lease.valid) return;
    if (state.talking && action != HomeAction.next ||
        state.arrived && action != HomeAction.home) {
      return;
    }
    message = null;
    if (action == HomeAction.next || action == HomeAction.home) {
      _perform(action);
      return;
    }
    if (state.carrying &&
        action != HomeAction.putBack &&
        action != HomeAction.share) {
      _hint('one');
      return;
    }
    if (action != HomeAction.mother && !state.facts.contains('talk')) {
      _hint('talkFirst');
      return;
    }
    if (action != HomeAction.mother &&
        action != HomeAction.visitor &&
        !state.facts.contains('seen')) {
      _hint('space');
      return;
    }
    if (action == HomeAction.collect && fruit != 'ground') {
      _hint('shared');
      return;
    }
    final destination = _destination(action);
    if (marker == destination) return;
    if (action == HomeAction.grove) {
      final edge = rules.crossing(state);
      if (edge == null) {
        _hint('space');
        return;
      }
      state = edge;
      _persist(edge);
    }
    sound.play(Cue.tap);
    _walk(
      destination,
      face: action == HomeAction.mother ? TrailFacing.left : TrailFacing.right,
      action: action,
    );
  }

  Future<void> _perform(HomeAction action) async {
    if (locked || !save.lease.valid) return;
    final next = rules.act(
      state.change(left: minku.facing == TrailFacing.left),
      action,
    );
    if (next == null) {
      _hint('space');
      return;
    }
    _busy = true;
    // Commit before showing a transfer. The animation only controls its paint.
    _committing = next;
    await _persist(next);
    _committing = null;
    if (failed || _dead || !save.lease.valid) return;
    state = next.change(options: state.options);
    final event = scene.actions[action.name];
    _busy = false;
    if (state.talking) {
      _debounce = .28;
      _speak();
      sound.play(Cue.tap);
    } else if (action == HomeAction.next) {
      message = 'trail';
      mother.react(TrailMotion.farewell);
      sound.play(Cue.notice);
    } else if (action == HomeAction.visitor) {
      minku.play(event!.motion);
      message = event.response;
      sound.play(Cue.notice);
    } else if (action == HomeAction.collect ||
        action == HomeAction.putBack ||
        action == HomeAction.share) {
      _busy = true;
      minku.play(
        event!.motion,
        onSignal: (signal) {
          if (signal == TrailSignal.grasp || signal == TrailSignal.release) {
            shownFruit = fruit;
            minku.attachment = state.carrying
                ? items.attach(TrailItem.plum)
                : null;
            sound.play(Cue.notice);
          }
        },
        onComplete: () {
          _busy = false;
          _hint(event.response);
        },
      );
    } else if (action == HomeAction.home) {
      request(HomeAction.mother);
    } else if (action == HomeAction.grove) {
      progress = Progress(
        progress.journey,
        progress.completed,
        progress.objectives,
        departed: true,
      );
      minku.play(event!.motion);
      sound.play(Cue.notice);
    }
    invalidate();
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (!loadedScene || _dead || stopped) return;
    if (!save.lease.valid) {
      _failure();
      return;
    }
    if (_dropTime) {
      _dropTime = false;
      return;
    }
    _acc = math.min(_acc + dt, 4 / 60);
    while (_acc >= 1 / 60) {
      _acc -= 1 / 60;
      clock += 1 / 60;
      _debounce -= 1 / 60;
      player.step(1 / 60);
      for (final other in cast.values) {
        if (!other.walker.moving &&
            (other.walker.foot.dx - lens.centre).abs() >
                lens.width * .5 + 220) {
          continue;
        }
        other.update(1 / 60, player.foot, conversation: state.talking);
      }
    }
    if (measure != null) {
      _timer
        ..reset()
        ..start();
    }
    final goal = player.target;
    final focus = !state.facts.contains('talk') || state.talking
        ? (mother.walker.foot.dx + player.foot.dx) / 2
        : state.arrived
        ? scene.stops['grove']!.dx
        : !player.moving &&
              state.node == 'visitor' &&
              rules.near(state, 'visitor')
        ? (player.foot.dx + scene.props['visitor']!.at.dx) / 2
        : null;
    lens.follow(
      dt.clamp(0, 1 / 30),
      player.foot.dx,
      focus: focus,
      lead: goal == null ? 0 : goal.dx - player.foot.dx,
      reduced: reduced,
      subjectHeight: state.talking ? mother.actor.height : minku.height,
    );
    _camera();
    measure?.call('cameraUs', _timer.elapsedMicroseconds);
  }

  Future<void> shutdown() async {
    if (_dead) return;
    _dead = true;
    pauseEngine();
    ui.dispose();
    loader.close();
    await Future.wait([sound.close(), _tail.whenComplete(save.close)]);
  }
}
