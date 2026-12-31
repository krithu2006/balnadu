// One deterministic shot list for on-device verification and offline capture.
// All motion, attachments, direction changes and timing use the shipping API.
import 'dart:ui' as ui;

import 'package:flame/components.dart' show Vector2;
import 'package:jain_stories_app/features/jina_trails/characters/characters.dart';

const reviewNames = ['Minku', 'Mother', 'Chintu', 'Chikki', 'Gajju'];
const reviewScripts = <TrailAnimal, String>{
  TrailAnimal.minku:
      'idle breathe blink ears lookAhead lookBack sniff listen start slowHop hop quickHop '
      'land stop turn retreat sit rest think curious happy surprise concern inspect '
      'collect carry sag carryHop carryTurn place interact point brace nod collect offer celebrate settle',
  TrailAnimal.mother:
      'idle breathe blink ears lookAhead lean listen talk nod concern reassure happy turn farewell settle turn',
  TrailAnimal.chintu:
      'idle blink tail sit hop scamper stop turn inspect collect carry carryHop carryTurn place '
      'think listen concern collect pile collect share happy brace point farewell settle',
  TrailAnimal.chikki:
      'idle wings hover fly turn ascend descend land rest rise wait react guide turn farewell depart',
  TrailAnimal.gajju:
      'idle breathe blink ears trunk lookAhead listen think walk stop turn walk concern '
      'interact invite happy celebrate farewell settle turn',
};

final class ReviewSequence {
  ReviewSequence(this.actor, this.items)
    : shots = reviewScripts[actor.animal]!
          .split(' ')
          .map(TrailMotion.values.byName)
          .toList() {
    final missing = actor.motions.keys.toSet().difference(shots.toSet());
    if (missing.isNotEmpty) throw StateError('Unrecorded motions $missing');
  }
  final TrailCharacter actor;
  final TrailItems items;
  final List<TrailMotion> shots;
  final List<String> signals = [];
  int signalCount = 0;
  Vector2? _object;
  Vector2? _support;
  bool _releasing = false, _basket = false;
  bool _loop = false, _closed = false;
  int index = 0, repeats = 0;
  bool finished = false;

  int frameCount(int rate) {
    // Sum integer ticks before rounding up once. A binary floating-point sum
    // such as 34.400000000000006 must not invent a final idle chapter.
    const ticks = Duration.microsecondsPerSecond;
    final total = shots.fold<int>(
      0,
      (n, key) => n + (actor.motions[key]!.seconds * ticks).round(),
    );
    return (total * rate + ticks - 1) ~/ ticks;
  }

  void start({bool loop = false}) {
    _loop = loop;
    _begin();
  }

  void _begin() {
    if (_closed) return;
    if (index == shots.length) {
      repeats++;
      if (!_loop) {
        finished = true;
        return;
      }
      index = 0;
      actor.position = Vector2.zero();
    }
    final key = shots[index];
    _support = null;
    _object = null;
    _releasing = false;
    _basket =
        key == TrailMotion.offer ||
        key == TrailMotion.share ||
        key == TrailMotion.pile;
    if (key == TrailMotion.collect) {
      _object = actor.markerSocket(key, TrailSignal.grasp);
    }
    if (key == TrailMotion.brace) {
      _support = actor.markerSocket(
        key,
        TrailSignal.support,
        joint: TrailSocket.fore,
      );
    }
    if (_basket) _support = actor.markerSocket(key, TrailSignal.release);
    final result = actor.play(
      key,
      onSignal: (signal) {
        signalCount++;
        if (!_loop) signals.add('${key.name}/${signal.name}');
        if (signal == TrailSignal.grasp) {
          _object = null;
          actor.attachment = items.attach(TrailItem.plum);
        }
        if (signal == TrailSignal.release) {
          _object = actor.parentSocket(TrailSocket.grip);
          _releasing = true;
          actor.attachment = null;
        }
      },
      onComplete: () {
        index++;
        _begin();
      },
    );
    if (result != MotionResult.started) {
      throw StateError('Unexpected $key $result');
    }
  }

  void backdrop(ui.Canvas canvas) {
    final point = _object, support = _support;
    if (point == null && support == null) return;
    canvas.save();
    final opacity =
        (_releasing || support != null
            ? ((1 - actor.progress) * 6).clamp(0.0, 1.0)
            : 1.0) *
        (actor.progress * 8).clamp(0.0, 1.0);
    if (opacity < 1) {
      canvas.saveLayer(
        null,
        ui.Paint()
          ..color = ui.Color.fromARGB((opacity * 255).round(), 255, 255, 255),
      );
    }
    if (_basket && support != null) {
      // The release marker transfers the plum to the review scene. Keep
      // its initial position, let it drop, then occlude it behind the rim.
      canvas.save();
      canvas.translate(support.x, support.y);
      canvas.scale(actor.facing.sign.toDouble(), 1);
      final clearance = actor.y - support.y;
      final h = clearance * 0.74;
      final width = h * 257 / 220;
      final base = ui.Offset(width * 0.065, clearance - 0.951 * h);
      void bowl() => items.draw(
        canvas,
        TrailItem.basket,
        base,
        width / 0.224,
        actor.animal,
      );
      bowl();
      if (_releasing && point != null) {
        final at = actor.motions[actor.motion]!.markers.first.fraction;
        final fall = ((actor.progress - at) * actor.duration / 0.24).clamp(
          0.0,
          1.0,
        );
        final dy =
            clearance -
            0.43 * h -
            actor.height * (actor.animal == TrailAnimal.minku ? 0.084 : 0.005);
        items.draw(
          canvas,
          TrailItem.plum,
          ui.Offset(base.dx * fall, dy * fall * fall),
          actor.height,
          actor.animal,
        );
        canvas.clipRect(
          ui.Rect.fromLTWH(-width, clearance - h * 0.365, width * 2, h * 0.38),
        );
        bowl();
      }
      canvas.restore();
    } else if (support != null) {
      canvas.save();
      canvas.translate(support.x, support.y);
      canvas.scale(actor.facing.sign.toDouble(), 1);
      // The heavier, unbranched end rests on the support plane.
      final span = (actor.y - support.y) * 1.32;
      canvas.scale(-1, 1);
      canvas.rotate(-1.14);
      items.draw(
        canvas,
        TrailItem.twig,
        ui.Offset(-0.34 * span, -0.02 * span),
        span / 0.38,
        actor.animal,
      );
      canvas.restore();
    }
    if (point != null && !_basket) {
      canvas.save();
      canvas.translate(point.x, point.y);
      canvas.scale(actor.facing.sign.toDouble(), 1);
      items.draw(
        canvas,
        TrailItem.plum,
        ui.Offset.zero,
        actor.height,
        actor.animal,
      );
      canvas.restore();
    }
    if (opacity < 1) canvas.restore();
    canvas.restore();
  }

  void dispose() {
    _closed = true;
    actor.dispose();
  }
}
