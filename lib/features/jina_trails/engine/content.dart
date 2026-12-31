import 'dart:convert';

import 'package:flutter/services.dart';

import '../characters/characters.dart';
import 'terrain.dart';

const homeBank = 'assets/jina_trails/home/';
typedef Json = Map<String, dynamic>;
typedef Level = ({String world, String id, Set<String> goals});
typedef Line = ({TrailAnimal speaker, String text, TrailMotion expression});
typedef LayerSpec = ({
  String art,
  double x,
  double y,
  double width,
  double speed,
});
typedef Plant = ({
  String art,
  double x,
  double y,
  double width,
  double speed,
  double frequency,
  double angle,
});
typedef Zone = ({String id, double until});
typedef Resident = ({TrailAnimal animal, Offset foot, TrailFacing facing});

enum Verb {
  inspect,
  select,
  approach,
  collect,
  carry,
  place,
  returnItem,
  arrange,
  activate,
  observe,
}

enum Language { en, kn, hi }

class Journey {
  Journey(Json doc) {
    if (doc['version'] != 1) throw const FormatException('Unknown journey');
    for (final w in doc['worlds']) {
      if (!worlds.add(w['id'])) throw const FormatException('Duplicate world');
      final entries = w['levels'] as List;
      if (entries.isEmpty) throw const FormatException('Empty world');
      for (final l in entries) {
        final goals = Set<String>.unmodifiable(Set<String>.from(l['requires']));
        if (goals.isEmpty ||
            goals.any((g) => !RegExp(r'^[A-Za-z0-9_]+$').hasMatch(g)) ||
            levels.any((e) => e.id == l['id'])) {
          throw const FormatException('Invalid level');
        }
        levels.add((
          world: w['id'] as String,
          id: l['id'] as String,
          goals: goals,
        ));
      }
    }
    if (levels.isEmpty) throw const FormatException('No levels');
  }
  final levels = <Level>[];
  final worlds = <String>{};
  Level level(String id) => levels.firstWhere((l) => l.id == id);
  List<Level> inWorld(String id) => levels.where((l) => l.world == id).toList();
  Level? frontier(Set<String> finished) =>
      levels.where((l) => !finished.contains(l.id)).firstOrNull;
  Set<String> unlocked(Set<String> finished) => {
    for (final l in levels)
      if (finished.contains(l.id)) l.world,
    ?frontier(finished)?.world,
  };
  Set<String> completeWorlds(Set<String> finished) => {
    for (final w in worlds)
      if (inWorld(w).every((l) => finished.contains(l.id))) w,
  };
  int points(Set<String> finished) =>
      100 * levels.where((l) => finished.contains(l.id)).length +
      200 * completeWorlds(finished).length;
}

double _num(Object? v) => (v as num).toDouble();
Offset _point(List p) => Offset(_num(p[0]), _num(p[1]));
Rect _rect(List r) =>
    Rect.fromLTRB(_num(r[0]), _num(r[1]), _num(r[2]), _num(r[3]));
String _asset(String name) {
  if (!RegExp(r'^[a-z][a-z0-9_]*$').hasMatch(name)) {
    throw const FormatException('Invalid art key');
  }
  return name;
}

class Prop {
  Prop(this.id, this.at, this.verbs, this.art, {this.range = 120});
  final String id, art;
  final Offset at;
  final Set<Verb> verbs;
  final double range;
  bool allows(Verb verb, Offset foot) =>
      verbs.contains(verb) && (foot - at).distance <= range;
}

/// An allowlisted action, never executable content. A transfer is an atomic
/// change of location for an existing object, including reverse transfers.
class Interaction {
  Interaction(Json row)
    : target = _asset(row['target']),
      verb = Verb.values.byName(row['verb']),
      needs = Set<String>.from(row['requires'] ?? const []),
      grants = row['grants'],
      motion = TrailMotion.values.byName(row['motion']),
      response = _asset(row['response']),
      transfer = List<String>.from(row['transfer'] ?? const []),
      capacity = row['capacity'] ?? 1 {
    if (capacity < 1 ||
        capacity > 64 ||
        (transfer.isNotEmpty && transfer.length != 3)) {
      throw const FormatException('Invalid transfer');
    }
  }
  final String target, response;
  final String? grants;
  final Set<String> needs;
  final Verb verb;
  final List<String> transfer;
  final int capacity;
  final TrailMotion motion;
}

class SceneSpec {
  SceneSpec(Json doc)
    : id = _asset(doc['id']),
      foreground = [for (final id in doc['foreground']) _asset(id)],
      items = Map.unmodifiable(Map<String, String>.from(doc['items'])),
      actions = {
        for (final row in (doc['actions'] as Json).entries)
          row.key: Interaction(row.value),
      },
      zones = [
        for (final row in doc['zones'])
          (id: _asset(row['id']), until: _num(row['until'])),
      ],
      plants = [
        for (final p in doc['plants'])
          (
            art: _asset(p[0]),
            x: _num(p[1]),
            y: _num(p[2]),
            width: _num(p[3]),
            speed: _num(p[4]),
            frequency: _num(p[5]),
            angle: _num(p[6]),
          ),
      ],
      water = [for (final r in doc['water']) _rect(r)],
      extent = _num(doc['extent']),
      baseline = _num(doc['baseline']),
      spawn = _point(doc['spawn']),
      ground = TrailGround(_rect(doc['terrain']), [
        for (final b in doc['protected']) _rect(b),
      ]),
      stops = {
        for (final e in (doc['waypoints'] as Json).entries)
          e.key: _point(e.value),
      },
      residents = [
        for (final a in doc['actors'])
          (
            animal: TrailAnimal.values.byName(a['id']),
            foot: _point(a['foot']),
            facing: a['direction'] == 1 ? TrailFacing.right : TrailFacing.left,
          ),
      ],
      layers = [
        for (final l in doc['layers'])
          (
            art: _asset(l[0]),
            x: _num(l[1]),
            y: _num(l[2]),
            width: _num(l[3]),
            speed: _num(l[4]),
          ),
      ],
      lines = [
        for (final l in doc['dialogue'])
          (
            speaker: TrailAnimal.values.byName(l[0]),
            text: l[1] as String,
            expression: TrailMotion.values.byName(l[2]),
          ),
      ] {
    if (doc['version'] != 1 ||
        !ground.safe(spawn) ||
        stops.values.any((p) => ground.plan(spawn, p) == null) ||
        lines.isEmpty ||
        foreground.isEmpty ||
        layers.isEmpty) {
      throw const FormatException('Unreachable scene');
    }
    for (final entry
        in ((doc['voices'] ?? <String, dynamic>{}) as Json).entries) {
      voices[entry.key] = {
        for (final v in (entry.value as Json).entries)
          Language.values.byName(v.key): _asset(v.value),
      };
    }
    for (final p in doc['objects']) {
      final key = _asset(p['id']);
      if (props.containsKey(key)) throw const FormatException('Duplicate prop');
      props[key] = Prop(
        key,
        _point(p['at']),
        {for (final v in p['verbs']) Verb.values.byName(v)},
        _asset(p['art']),
        range: _num(p['range'] ?? 120),
      );
    }
    final speakers = {TrailAnimal.minku, ...residents.map((r) => r.animal)};
    if (speakers.length != residents.length + 1 ||
        lines.any((l) => !speakers.contains(l.speaker)) ||
        zones.isEmpty ||
        zones.last.until < ground.bounds.right ||
        layers.any((l) => l.width <= 0 || l.speed < 0 || l.speed > 2)) {
      throw const FormatException('Invalid stage');
    }
    var last = 0.0;
    for (final zone in zones) {
      if (zone.until <= last) throw const FormatException('Overlapping zones');
      last = zone.until;
    }
    for (final action in actions.values) {
      if (props[action.target]?.verbs.contains(action.verb) != true ||
          action.transfer.isNotEmpty &&
              !items.containsKey(action.transfer.first)) {
        throw const FormatException('Unbound interaction');
      }
    }
  }
  Zone zone(Offset foot) => zones.firstWhere((z) => foot.dx <= z.until);
  final Map<String, String> items;
  final Map<String, Interaction> actions;
  final List<Zone> zones;
  final List<Plant> plants;
  final List<Rect> water;
  final List<String> foreground;
  final voices = <String, Map<Language, String>>{};
  final String id;
  final double extent, baseline;
  final Offset spawn;
  final TrailGround ground;
  final Map<String, Offset> stops;
  final Map<String, Prop> props = {};
  final List<Resident> residents;
  final List<LayerSpec> layers;
  final List<Line> lines;
}

class TrailBook {
  TrailBook(this.journey, this.scene, this.copy) {
    for (final row in copy.values) {
      if (row is! List ||
          row.length != Language.values.length ||
          row.any((v) => v is! String || v.trim().isEmpty)) {
        throw const FormatException('Incomplete translations');
      }
    }
    if (scene.actions.values.any((a) => !copy.containsKey(a.response))) {
      throw const FormatException('Missing response');
    }
    for (final l in scene.lines) {
      if (!copy.containsKey(l.text) || !copy.containsKey(l.speaker.name)) {
        throw const FormatException('Missing line');
      }
    }
  }
  final Journey journey;
  final SceneSpec scene;
  final Json copy;
  String text(Language lang, String key) => copy[key][lang.index] as String;
  static Future<TrailBook> load({
    String scene = 'home',
    AssetBundle? bundle,
  }) async {
    Future<Json> read(String id) async =>
        jsonDecode(
              await (bundle ?? rootBundle).loadString(
                '$homeBank${_asset(id)}.json',
              ),
            )
            as Json;
    final data = await Future.wait([
      read('journey'),
      read(scene),
      read('words'),
    ]);
    return TrailBook(Journey(data[0]), SceneSpec(data[1]), data[2]);
  }
}
