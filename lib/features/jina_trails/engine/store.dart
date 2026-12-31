import 'dart:convert';
import 'dart:math';

import 'package:sqflite/sqflite.dart';

import 'content.dart';
import 'rules.dart';

/// Created only by a trusted local host. No account lookup, external profile
/// selector, display name, credential, or shared preference is accepted here.
class TrailLease {
  TrailLease(this.space, this.child, {this.allowed}) {
    if (![space, child].every(RegExp(r'^[0-9a-f]{32}$').hasMatch)) {
      throw ArgumentError('Opaque identifiers required');
    }
  }
  final String space, child;
  final bool Function()? allowed;
  bool _live = true;
  bool get valid => _live && (allowed?.call() ?? true);
  void revoke() => _live = false;
  void check() {
    if (!valid) throw StateError('Inactive game session');
  }

  String get key => '$space/$child/jina';
}

class Progress {
  Progress(
    this.journey,
    this.completed,
    this.objectives, {
    this.departed = false,
  });
  final bool departed;
  final Journey journey;
  final Set<String> completed;
  final Set<String> objectives;
  Set<String> get unlocked => departed ? journey.unlocked(completed) : const {};
  Level? get next => departed ? journey.frontier(completed) : null;
  String get world => departed ? next?.world ?? 'future' : 'home';
  String get level => departed ? next?.id ?? 'future.edge' : 'home';
  int get points => journey.points(completed);
  bool replayable(String id) => completed.contains(id);
}

typedef Stored = ({
  Snapshot state,
  int revision,
  bool recovered,
  Progress progress,
});

abstract interface class TrailSave {
  TrailLease get lease;
  Future<Stored> read();
  Future<int> save(int expected, Snapshot state);
  Future<void> close();
}

class TrailStore implements TrailSave {
  TrailStore._(this._db, this.book, this.lease);
  final Database _db;
  final TrailBook book;
  @override
  final TrailLease lease;
  String get _id => lease.key;
  static const schema = 2;
  static String _uuid() {
    final rng = Random.secure();
    return List.generate(
      16,
      (_) => rng.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();
  }

  static Future<void> migrate(Database db, int old, int version) async {
    if (old < 1) {
      await db.execute(
        'CREATE TABLE local_entry (slot INTEGER PRIMARY KEY CHECK(slot=1), space TEXT NOT NULL, child TEXT NOT NULL)',
      );
      await db.execute(
        'CREATE TABLE saves (owner TEXT PRIMARY KEY, revision INTEGER NOT NULL, body TEXT NOT NULL)',
      );
      await db.execute(
        'CREATE TABLE receipts (owner TEXT REFERENCES saves(owner) ON DELETE CASCADE, kind TEXT NOT NULL, id TEXT NOT NULL, PRIMARY KEY(owner,kind,id))',
      );
    }
    if (old < 2 && version >= 2) {
      await db.execute('ALTER TABLE saves ADD COLUMN previous TEXT');
      await db.execute(
        'CREATE TABLE replay (owner TEXT REFERENCES saves(owner) ON DELETE CASCADE, level TEXT NOT NULL, node TEXT NOT NULL, PRIMARY KEY(owner,level))',
      );
    }
  }

  static Future<TrailStore> open(
    TrailBook book, {
    TrailLease? session,
    String? path,
  }) async {
    final db = await openDatabase(
      path ?? 'jina_trails.db',
      version: schema,
      singleInstance: false,
      onConfigure: (d) async {
        await d.execute('PRAGMA foreign_keys=ON');
        await d.execute('PRAGMA synchronous=FULL');
      },
      onCreate: (d, v) => migrate(d, 0, v),
      onUpgrade: migrate,
      onDowngrade: (d, old, v) async =>
          throw StateError('Newer save requires a newer application'),
    );
    try {
      final lease =
          session ??
          await db.transaction<TrailLease>((t) async {
            await t.insert('local_entry', {
              'slot': 1,
              'space': _uuid(),
              'child': _uuid(),
            }, conflictAlgorithm: ConflictAlgorithm.ignore);
            final entry = (await t.query('local_entry')).single;
            return TrailLease(
              entry['space'] as String,
              entry['child'] as String,
            );
          });
      lease.check();
      await db.insert('saves', {
        'owner': lease.key,
        'revision': 0,
        'body': jsonEncode(Snapshot.start(book.scene).encode()),
      }, conflictAlgorithm: ConflictAlgorithm.ignore);
      lease.check();
      return TrailStore._(db, book, lease);
    } catch (_) {
      await db.close();
      rethrow;
    }
  }

  Future<T> _write<T>(Future<T> Function(Transaction) run) async {
    lease.check();
    final value = await _db.transaction((t) async {
      lease.check();
      final result = await run(t);
      lease.check();
      return result;
    });
    lease.check();
    return value;
  }

  Future<Progress> _progress(Transaction t, {Snapshot? checkpoint}) async {
    final rows = await t.query('receipts', where: 'owner=?', whereArgs: [_id]);
    Set<String> earned(String kind) => {
      for (final row in rows)
        if (row['kind'] == kind) row['id'] as String,
    };
    final j = book.journey,
        levels = earned('level'),
        worlds = earned('world'),
        goals = earned('goal');
    final prefix = j.levels.take(levels.length);
    final complete = j.completeWorlds(levels);
    if (levels.length > j.levels.length ||
        prefix.any(
          (l) =>
              !levels.contains(l.id) ||
              l.goals.any((g) => !goals.contains('${l.id}/$g')),
        ) ||
        worlds.length != complete.length ||
        !complete.containsAll(worlds)) {
      throw const FormatException('Invalid completion chain');
    }
    final allowedGoals = <String>{
      for (final l in j.levels)
        if (levels.contains(l.id) || l == j.frontier(levels))
          for (final g in l.goals) '${l.id}/$g',
    };
    if (!allowedGoals.containsAll(goals) ||
        rows.length != levels.length + worlds.length + goals.length) {
      throw const FormatException('Unknown objective');
    }
    final state =
        checkpoint ??
        _decode(
          (await t.query(
            'saves',
            where: 'owner=?',
            whereArgs: [_id],
          )).single['body'],
        );
    return Progress(
      j,
      Set.unmodifiable(levels),
      Set.unmodifiable(goals),
      departed: state.facts.contains('home') || levels.isNotEmpty,
    );
  }

  Snapshot _decode(Object? raw) =>
      Snapshot.read(jsonDecode(raw as String), book.scene);
  @override
  Future<Stored> read() => _write((t) async {
    final row = (await t.query(
      'saves',
      where: 'owner=?',
      whereArgs: [_id],
    )).single;
    var recovered = false;
    late Snapshot s;
    try {
      s = _decode(row['body']);
    } catch (_) {
      // Never replace a future content edition or delete a damaged database.
      if (_futureEdition(row['body'])) rethrow;
      s = _decode(row['previous']);
      recovered = true;
    }
    return (
      state: s,
      revision: row['revision'] as int,
      recovered: recovered,
      progress: await _progress(t, checkpoint: s),
    );
  });

  bool _futureEdition(Object? body) {
    try {
      return (jsonDecode(body as String)['edition'] as int) > 1;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<int> save(int expected, Snapshot state) => _write((t) async {
    if (!HomeRules(book.scene).valid(state)) {
      throw const FormatException('Unsafe save');
    }
    final row = (await t.query(
      'saves',
      where: 'owner=? AND revision=?',
      whereArgs: [_id, expected],
    )).single;
    Object? previous = row['body'];
    try {
      _decode(previous);
    } catch (_) {
      if (_futureEdition(previous)) rethrow;
      previous = row['previous'];
      _decode(previous);
    }
    final n = await t.update(
      'saves',
      {
        'previous': previous,
        'body': jsonEncode(state.encode()),
        'revision': expected + 1,
      },
      where: 'owner=? AND revision=?',
      whereArgs: [_id, expected],
    );
    if (n != 1) throw StateError('Stale checkpoint');
    return expected + 1;
  });

  /// Called by a level reducer after a validated objective or safe exit.
  /// Award identities do not include locale, revision, run count or time.
  Future<Progress> achieve(
    String id, {
    Set<String> goals = const {},
    bool safeExit = false,
  }) => _write((t) async {
    final p = await _progress(t);
    if (p.replayable(id)) return p;
    final l = book.journey.level(id);
    if (!p.departed || p.next != l || !l.goals.containsAll(goals)) {
      throw StateError('Unavailable objective');
    }
    Future<int> earn(String kind, String key) => t.insert('receipts', {
      'owner': _id,
      'kind': kind,
      'id': key,
    }, conflictAlgorithm: ConflictAlgorithm.ignore);
    for (final g in goals) {
      await earn('goal', '$id/$g');
    }
    if (safeExit) {
      if (l.goals.any(
        (g) => !goals.contains(g) && !p.objectives.contains('$id/$g'),
      )) {
        throw StateError('Missing objective');
      }
      await earn('level', id);
      if (book.journey.completeWorlds({...p.completed, id}).contains(l.world)) {
        await earn('world', l.world);
      }
    }
    return _progress(t);
  });

  Future<void> replay(String level, String node) => _write((t) async {
    if (!(await _progress(t)).replayable(level)) {
      throw StateError('Locked level');
    }
    await t.insert('replay', {
      'owner': _id,
      'level': level,
      'node': node,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  });
  Future<String?> replayNode(String level) => _write(
    (t) async =>
        (await t.query(
              'replay',
              where: 'owner=? AND level=?',
              whereArgs: [_id, level],
            )).firstOrNull?['node']
            as String?,
  );

  @override
  Future<void> close() async {
    lease.revoke();
    await _db.close();
  }
}
