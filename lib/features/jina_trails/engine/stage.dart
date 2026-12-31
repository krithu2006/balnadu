import 'dart:ui' show Image, Offset, instantiateImageCodec;

import 'package:flutter/services.dart';

import '../characters/characters.dart';
import 'actors.dart';
import 'content.dart';
import 'rules.dart';

typedef Meter = void Function(String, int);

/// A bank is shared for one continuous walk through connected zones. Load
/// textures at entry, never as a consequence of crossing a camera boundary.
class StageBank {
  StageBank._(this.scene, this.state, this.reduced, this.measure, this.library);
  final SceneSpec scene;
  final Snapshot state;
  final bool reduced;
  final Meter? measure;
  final CharacterLibrary library;
  final images = <String, Image>{};
  final actors = <TrailCharacter>[];
  final cast = <TrailAnimal, Companion>{};
  late final TrailWalker player;
  late final TrailItems items;
  bool _itemsLoaded = false;
  bool _released = false;
  int get rgbaBytes =>
      images.values.fold<int>(0, (s, i) => s + i.width * i.height * 4);

  Future<void> _load() async {
    await Future.wait([
      _loadCast(),
      for (final id in {
        for (final l in scene.layers) l.art,
        for (final p in scene.plants) p.art,
        for (final p in scene.props.values)
          if (!TrailItem.values.any((a) => a.name == p.art)) p.art,
        ...scene.foreground,
      })
        _loadImage(id),
    ]);
    measure?.call('sceneryRGBA', rgbaBytes);
  }

  Future<void> _loadImage(String id) async {
    final data = await rootBundle.load('$homeBank$id.webp');
    final codec = await instantiateImageCodec(Uint8List.sublistView(data));
    try {
      images[id] = (await codec.getNextFrame()).image;
    } finally {
      codec.dispose();
    }
  }

  Future<void> _loadCast() async {
    final watch = Stopwatch()..start();
    items = await TrailItems.load();
    _itemsLoaded = true;
    Future<TrailWalker> walker(
      TrailAnimal id,
      Offset p,
      TrailFacing f, {
      bool holding = false,
    }) async {
      final actor = await TrailCharacter.load(
        library,
        id,
        referenceHeight: 112,
        facing: f,
        reducedMotion: reduced,
        posture: holding ? TrailPosture.carrying : TrailPosture.normal,
      );
      actors.add(actor);
      if (holding) {
        actor.attachment = items.attach(
          TrailItem.values.byName(state.inventory.at("paw").single),
        );
      }
      return TrailWalker(actor, scene.ground, p);
    }

    await Future.wait([
      walker(
        TrailAnimal.minku,
        state.foot,
        state.left ? TrailFacing.left : TrailFacing.right,
        holding: state.carrying,
      ).then((w) {
        player = w;
      }),
      for (final r in scene.residents)
        walker(r.animal, r.foot, r.facing).then((w) {
          cast[r.animal] = Companion(w);
        }),
    ]);
    measure?.call('castLoadUs', watch.elapsedMicroseconds);
    measure?.call('castRGBA', library.decodedTextureBytes + 320 * 796 * 4);
    measure?.call('motions', library.motionBytes);
  }

  void _release() {
    if (_released) return;
    _released = true;
    for (final a in actors) {
      a.dispose();
    }
    if (_itemsLoaded) items.dispose();
    for (final image in images.values) {
      image.dispose();
    }
    images.clear();
  }
}

/// One session owns the cast library. Failed, superseded and revoked loads
/// never replace a live scene. Successful swaps retain common actor atlases.
class WorldLoader {
  final library = CharacterLibrary();
  StageBank? current;
  int _generation = 0;
  bool _closed = false;
  Future<StageBank> enter(
    SceneSpec scene,
    Snapshot state, {
    required bool Function() allowed,
    required bool reduced,
    Meter? measure,
  }) async {
    if (_closed || !allowed() || !scene.ground.safe(state.foot)) {
      throw StateError('World unavailable');
    }
    final generation = ++_generation;
    final next = StageBank._(scene, state, reduced, measure, library);
    try {
      await next._load();
      if (generation != _generation || !allowed()) {
        throw StateError('Obsolete world load');
      }
      final previous = current;
      current = next;
      previous?._release();
      return next;
    } catch (_) {
      next._release();
      rethrow;
    }
  }

  void close() {
    if (_closed) return;
    _closed = true;
    _generation++;
    current?._release();
    current = null;
    library.close();
  }
}
