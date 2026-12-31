import 'dart:ui';

import 'content.dart';

/// Stable locations represent both the scene and inventory. There is exactly
/// one owner per object, including during animations, undo and cold start.
class Inventory {
  Inventory(Map<String, String> positions)
    : positions = Map.unmodifiable(positions);
  final Map<String, String> positions;
  Set<String> at(String slot) =>
      positions.keys.where((id) => positions[id] == slot).toSet();
  Inventory? move({
    required String id,
    required String from,
    required String to,
    int capacity = 1,
  }) {
    if (positions[id] != from || from == to || at(to).length >= capacity) {
      return null;
    }
    return Inventory({...positions, id: to});
  }
}

class ActionRule {
  const ActionRule(
    this.target,
    this.verb, {
    this.item,
    this.source,
    this.destination,
    this.capacity = 1,
    this.needs = const {},
    this.completes,
  });
  factory ActionRule.from(Interaction action) {
    final transfer = action.transfer;
    return ActionRule(
      action.target,
      action.verb,
      needs: action.needs,
      completes: action.grants,
      capacity: action.capacity,
      item: transfer.firstOrNull,
      source: transfer.isEmpty ? null : transfer[1],
      destination: transfer.isEmpty ? null : transfer[2],
    );
  }
  final String target;
  final Verb verb;
  final String? item, source, destination, completes;
  final int capacity;
  final Set<String> needs;

  Snapshot? apply(SceneSpec scene, Snapshot s) {
    final prop = scene.props[target];
    if (prop == null ||
        !prop.allows(verb, s.foot) ||
        !s.facts.containsAll(needs)) {
      return null;
    }
    final moved = item == null
        ? s.inventory
        : s.inventory.move(
            id: item!,
            from: source!,
            to: destination!,
            capacity: capacity,
          );
    if (moved == null) return null;
    return s.change(inventory: moved, facts: {...s.facts, ?completes});
  }
}

typedef Options = ({Language language, bool music, bool sounds, bool reduced});
const defaults = (
  language: Language.en,
  music: true,
  sounds: true,
  reduced: false,
);

class Snapshot {
  Snapshot(
    this.foot, {
    required this.inventory,
    this.facts = const {},
    this.options = defaults,
    this.line = -1,
    this.node = 'doorstep',
    this.left = true,
  });
  factory Snapshot.start(SceneSpec scene) =>
      Snapshot(scene.spawn, inventory: Inventory(scene.items));
  final Offset foot;
  final Inventory inventory;
  final Set<String> facts;
  final int line;
  final String node;
  final Options options;
  final bool left;
  bool get talking => line >= 0;
  bool get carrying => inventory.at('paw').isNotEmpty;
  bool get arrived => node == 'grove.edge';
  Snapshot change({
    Offset? foot,
    Inventory? inventory,
    Set<String>? facts,
    Options? options,
    int? line,
    String? node,
    bool? left,
  }) => Snapshot(
    foot ?? this.foot,
    inventory: inventory ?? this.inventory,
    facts: Set.unmodifiable(facts ?? this.facts),
    options: options ?? this.options,
    line: line ?? this.line,
    node: node ?? this.node,
    left: left ?? this.left,
  );
  Json encode() => {
    'edition': 1,
    'foot': [foot.dx, foot.dy],
    'items': inventory.positions,
    'facts': facts.toList(),
    'node': node,
    'line': line,
    'left': left,
    'settings': [
      options.language.name,
      options.music,
      options.sounds,
      options.reduced,
    ],
  };
  factory Snapshot.read(Json data, SceneSpec scene) {
    if (data['edition'] != 1) {
      throw const FormatException('Unknown content version');
    }
    final p = data['foot'], o = data['settings'];
    final s = Snapshot(
      Offset((p[0] as num).toDouble(), (p[1] as num).toDouble()),
      inventory: Inventory(Map<String, String>.from(data['items'])),
      facts: Set.unmodifiable(Set<String>.from(data['facts'])),
      node: data['node'],
      line: data['line'],
      left: data['left'],
      options: (
        language: Language.values.byName(o[0]),
        music: o[1] as bool,
        sounds: o[2] as bool,
        reduced: o[3] as bool,
      ),
    );
    if (!HomeRules(scene).valid(s)) {
      throw const FormatException('Inconsistent checkpoint');
    }
    return s;
  }
}

enum HomeAction {
  mother,
  next,
  visitor,
  around,
  collect,
  putBack,
  share,
  grove,
  home,
}

class HomeRules {
  const HomeRules(this.scene);
  final SceneSpec scene;
  Snapshot? _apply(Snapshot s, HomeAction action) =>
      ActionRule.from(scene.actions[action.name]!).apply(scene, s);
  static const nodes = {
    'doorstep',
    'hop',
    'talk',
    'trail',
    'visitor',
    'fruit',
    'crossing',
    'grove.edge',
    'return',
  };

  double limit(Snapshot s) => s.facts.contains('seen')
      ? scene.ground.bounds.right - .01
      : s.facts.contains('talk')
      ? scene.stops['visitor']!.dx
      : scene.spawn.dx + 46;
  bool near(Snapshot s, String stop) =>
      (s.foot - scene.stops[stop]!).distance < 2;
  bool valid(Snapshot s) {
    final f = s.facts;
    return scene.ground.safe(s.foot) &&
        s.foot.dx <= limit(s) + .01 &&
        nodes.contains(s.node) &&
        s.inventory.positions.length == scene.items.length &&
        scene.items.keys.every(s.inventory.positions.containsKey) &&
        const {
          'talk',
          'hop',
          'passed',
          'shared',
          'seen',
          'home',
        }.containsAll(f) &&
        (s.node == 'talk') == s.talking &&
        (s.node != 'crossing' || f.contains('passed') && !s.carrying) &&
        (s.node != 'return' || f.contains('home')) &&
        {'ground', 'paw', 'basket'}.contains(s.inventory.positions['plum']) &&
        s.line >= -1 &&
        s.line < scene.lines.length &&
        (!s.talking || near(s, 'mother') && !s.carrying) &&
        (!f.contains('seen') || f.contains('talk')) &&
        (!f.contains('passed') || f.contains('seen')) &&
        (s.inventory.positions['plum'] == 'ground' || f.contains('passed')) &&
        (f.contains('shared') == (s.inventory.positions['plum'] == 'basket')) &&
        (!s.arrived ||
            (near(s, 'grove') && f.contains('home') && !s.carrying)) &&
        (!f.contains('home') || f.contains('passed'));
  }

  Snapshot? land(Snapshot s, Offset foot, bool left) {
    if (s.talking ||
        s.arrived ||
        foot.dx > limit(s) + .01 ||
        !scene.ground.clear(s.foot, foot)) {
      return null;
    }
    final passed =
        {'fruit', 'grove'}.contains(scene.zone(foot).id) &&
        s.facts.contains('seen');
    return s.change(
      foot: foot,
      left: left,
      node: s.node == 'doorstep' ? 'hop' : s.node,
      facts: {...s.facts, 'hop', if (passed) 'passed'},
    );
  }

  Snapshot? crossing(Snapshot s) {
    if (s.talking || s.carrying || s.arrived || !s.facts.contains('passed')) {
      return null;
    }
    return s.change(node: 'crossing');
  }

  /// Always revalidate the grounded state at the end of an approach.
  Snapshot? act(Snapshot s, HomeAction action) {
    if (s.arrived && action != HomeAction.home ||
        s.talking && action != HomeAction.next) {
      return null;
    }
    switch (action) {
      case HomeAction.mother:
        if (!near(s, 'mother') || s.carrying) return null;
        return s.change(line: 0, node: 'talk', left: true);
      case HomeAction.next:
        if (!s.talking) return null;
        if (s.line + 1 < scene.lines.length) return s.change(line: s.line + 1);
        return s.change(line: -1, node: 'trail', facts: {...s.facts, 'talk'});
      case HomeAction.visitor:
        if (!near(s, 'visitor')) return null;
        return _apply(s, action)?.change(node: 'visitor');
      case HomeAction.around:
        return s.facts.contains('passed') ? s.change(node: 'fruit') : null;
      case HomeAction.collect:
        if (!s.facts.contains('passed')) return null;
        return _apply(s, action)?.change(node: 'fruit');
      case HomeAction.putBack:
        return _apply(s, action)?.change(node: 'fruit');
      case HomeAction.share:
        return _apply(s, action)?.change(node: 'fruit');
      case HomeAction.grove:
        if (!near(s, 'grove') || s.carrying) return null;
        return _apply(s, action)?.change(node: 'grove.edge');
      case HomeAction.home:
        return s.arrived ? s.change(node: 'return') : null;
    }
  }
}
