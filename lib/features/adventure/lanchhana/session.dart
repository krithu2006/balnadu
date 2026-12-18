import 'dart:math';

import 'catalog.dart';

enum ForestActivity { hunt, pairs, trail, album }

enum ForestDifficulty {
  beginner(4),
  explorer(5),
  advanced(6);

  const ForestDifficulty(this.count);
  final int count;
}

class ForestRound {
  ForestRound._(
    this.activity,
    this.difficulty,
    this.seed,
    this.records,
    this.symbols,
    this.order,
  );

  factory ForestRound.start(
    ForestActivity activity,
    ForestDifficulty difficulty,
    int seed,
  ) {
    final random = Random(seed);
    final count = difficulty.count;
    final poolSize = switch (difficulty) {
      ForestDifficulty.beginner => 8,
      ForestDifficulty.explorer => 16,
      ForestDifficulty.advanced => forestCatalog.length,
    };
    final pool = forestCatalog.take(poolSize);
    final records = activity == ForestActivity.trail
        ? forestCatalog
              .skip(random.nextInt(poolSize - count + 1))
              .take(count)
              .toList()
        : (pool.toList()..shuffle(random)).take(count).toList();
    List<Lanchhana> permutation() {
      final shuffled = records.toList()..shuffle(random);
      if (shuffled.indexed.every((item) => item.$2 == records[item.$1])) {
        shuffled.add(shuffled.removeAt(0));
      }
      return shuffled;
    }

    return ForestRound._(
      activity,
      difficulty,
      seed,
      records,
      permutation(),
      permutation(),
    );
  }

  final ForestActivity activity;
  final ForestDifficulty difficulty;
  final int seed;
  final List<Lanchhana> records;
  final List<Lanchhana> symbols;
  final List<Lanchhana> order;
  final Set<String> matched = {};
  int cursor = 0;
  String? answer;
  String? selected;
  bool checked = false;
  bool hint = false;

  Lanchhana get target => records[cursor.clamp(0, records.length - 1)];
  bool get complete => switch (activity) {
    ForestActivity.hunt => cursor >= records.length,
    ForestActivity.pairs => matched.length == records.length,
    ForestActivity.trail => checked && correctOrder,
    ForestActivity.album => false,
  };

  List<Lanchhana> get choices =>
      symbols.toList()..shuffle(Random(seed ^ ((cursor + 1) * 100003)));

  void reveal(String id) {
    if (answer == null && choices.any((item) => item.id == id)) answer = id;
  }

  void nextDiscovery() {
    if (answer == null || complete) return;
    cursor++;
    answer = null;
    hint = false;
  }

  void selectName(String id) {
    if (matched.contains(id) || !records.any((item) => item.id == id)) return;
    selected = id;
    answer = null;
    hint = false;
  }

  bool match(String id) {
    final name = selected;
    if (name == null ||
        matched.contains(name) ||
        matched.contains(id) ||
        !symbols.any((item) => item.id == id)) {
      return false;
    }
    answer = id;
    return name == id && matched.add(id);
  }

  bool get correctOrder =>
      order.indexed.every((item) => item.$2 == records[item.$1]);

  void move(int from, int to) {
    if (from < 0 || to < 0 || from >= order.length || to >= order.length) {
      return;
    }
    order.insert(to, order.removeAt(from));
    checked = false;
  }

  Map<String, Object?> toJson() => {
    'activity': activity.name,
    'difficulty': difficulty.name,
    'seed': seed,
    'records': records.map((r) => r.id).toList(),
    'symbols': symbols.map((r) => r.id).toList(),
    'order': order.map((r) => r.id).toList(),
    'matched': matched.toList(),
    'cursor': cursor,
    'answer': answer,
    'selected': selected,
    'checked': checked,
    'hint': hint,
  };

  static ForestRound? restore(Object? saved) {
    if (saved is! Map) return null;
    try {
      final activity = ForestActivity.values.byName(
        saved['activity'] as String,
      );
      if (activity == ForestActivity.album) return null;
      final difficulty = ForestDifficulty.values.byName(
        saved['difficulty'] as String,
      );
      final catalog = {for (final item in forestCatalog) item.id: item};
      List<Lanchhana> decode(String key) {
        final ids = (saved[key] as List).cast<String>();
        if (ids.length != difficulty.count ||
            ids.toSet().length != ids.length ||
            !ids.every(catalog.containsKey)) {
          throw const FormatException('Invalid round');
        }
        return ids.map((id) => catalog[id]!).toList();
      }

      final pool = decode('records');
      final symbols = decode('symbols');
      final order = decode('order');
      if (!symbols.every(pool.contains) ||
          !order.every(pool.contains) ||
          (activity == ForestActivity.trail &&
              pool.indexed.any(
                (item) => item.$2.order != pool.first.order + item.$1,
              ))) {
        return null;
      }
      final records = {for (final item in pool) item.id: item};
      final round = ForestRound._(
        activity,
        difficulty,
        saved['seed'] as int,
        pool,
        symbols,
        order,
      );
      round.matched.addAll(
        (saved['matched'] as List).whereType<String>().where(
          records.containsKey,
        ),
      );
      round.cursor = (saved['cursor'] as int).clamp(0, records.length);
      round.answer = records.containsKey(saved['answer'])
          ? saved['answer'] as String
          : null;
      round.selected = records.containsKey(saved['selected'])
          ? saved['selected'] as String
          : null;
      round.checked = saved['checked'] == true;
      round.hint = saved['hint'] == true;
      return round;
    } on FormatException {
      return null;
    } on ArgumentError {
      return null;
    } on TypeError {
      return null;
    }
  }
}
