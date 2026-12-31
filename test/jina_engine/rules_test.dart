import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jain_stories_app/features/jina_trails/engine/content.dart';
import 'package:jain_stories_app/features/jina_trails/engine/rules.dart';
import 'package:jain_stories_app/features/jina_trails/engine/store.dart';
import 'package:jain_stories_app/features/jina_trails/engine/terrain.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late TrailBook book;
  late SceneSpec scene;
  late HomeRules rules;
  late Snapshot first;
  setUpAll(() async {
    book = await TrailBook.load();
    scene = book.scene;
    rules = HomeRules(scene);
    first = Snapshot.start(scene);
  });
  Snapshot atMother() => rules.land(first, scene.stops['mother']!, true)!;
  Snapshot talk() {
    var s = rules.act(atMother(), HomeAction.mother)!;
    for (int i = 0; i < scene.lines.length; i++) {
      expect(s.line, i);
      expect(rules.valid(s), isTrue);
      expect(rules.land(s, first.foot, false), isNull);
      s = rules.act(s, HomeAction.next)!;
    }
    return s;
  }

  Snapshot observe() => rules.act(
    rules.land(talk(), scene.stops['visitor']!, false)!,
    HomeAction.visitor,
  )!;
  Snapshot walk(Snapshot s, Offset target) {
    for (final p in scene.ground.plan(s.foot, target)!) {
      s = rules.land(s, p, false)!;
    }
    return s;
  }

  test('authored entrances and series order, sequential gates and cap', () {
    final j = book.journey;
    expect(j.worlds.map((w) => j.inWorld(w).length), [5, 5, 6]);
    final done = <String>{};
    for (final l in j.levels) {
      expect(j.frontier(done), l);
      expect(j.unlocked(done), contains(l.world));
      done.add(l.id);
      done.add(l.id);
      expect(
        j.points(done),
        100 * done.length +
            200 * [5, 10, 16].where((n) => n <= done.length).length,
      );
    }
    expect(j.frontier(done), isNull);
    expect(j.points({...done, 'home', 'fake'}), 2200);
  });
  test('only local assets and complete translations', () async {
    final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
    expect(
      manifest.listAssets().where((p) => p.startsWith(homeBank)),
      unorderedEquals([
        for (final name in ['trail', 'door', 'gate', 'visitor', 'fern', 'gold'])
          '$homeBank$name.webp',
        for (final name in ['words', 'journey', 'home']) '$homeBank$name.json',
        for (final name in ['air', 'music']) '$homeBank$name.ogg',
        for (final name in ['tap', 'notice', 'step', 'land'])
          '$homeBank$name.wav',
      ]),
    );
    for (final id in [
      ...scene.layers.map((l) => l.art),
      'visitor',
      'fern',
      'gold',
    ]) {
      expect(
        (await rootBundle.load('$homeBank$id.webp')).lengthInBytes,
        greaterThan(1000),
      );
    }
    for (final row in book.copy.keys) {
      for (final l in Language.values) {
        expect(book.text(l, row).trim(), isNotEmpty);
      }
    }
    final doc = jsonDecode(await rootBundle.loadString('${homeBank}home.json'));
    doc['layers'][0][0] = '../private';
    expect(() => SceneSpec(doc), throwsFormatException);
  });
  test('protects mother and visitor including a swept long hop', () {
    final g = scene.ground;
    expect(g.safe(scene.residents.first.foot), isFalse);
    expect(g.plan(first.foot, scene.props['visitor']!.at), isNull);
    const a = Offset(440, 655), b = Offset(675, 655);
    expect(g.clear(a, b), isFalse);
    var p = a;
    final route = g.plan(a, b)!;
    expect(route.length, greaterThan(1));
    for (final q in route) {
      expect(g.clear(p, q), isTrue);
      p = q;
    }
    expect(p, b);
    expect(g.safe(const Offset(-1, 0)), isFalse);
    expect(g.safe(const Offset(double.nan, 645)), isFalse);
  });
  test('sealed passages and inaccessible destination rejected', () {
    final g = TrailGround(const Rect.fromLTWH(0, 0, 100, 100), [
      const Rect.fromLTWH(46, 0, 6, 100),
    ]);
    expect(g.plan(const Offset(1, 10), const Offset(99, 10)), isNull);
  });
  test(
    'camera inverse, dead zone, smoothing, boundaries and reduced framing',
    () {
      final lens = TrailLens(1400, 650, 200);
      for (final v in [
        const Size(320, 568),
        const Size(430, 955),
        const Size(768, 1024),
      ]) {
        lens.resize(v);
        final before = lens.centre;
        lens.follow(1 / 60, 1000, lead: 40);
        expect(lens.centre - before, lessThan(2));
        for (int i = 0; i < 250; i++) {
          lens.follow(1 / 60, 1500, focus: 1400);
        }
        expect(lens.centre, lessThanOrEqualTo(1400 - lens.width / 2 + .001));
        final p = lens.world(lens.screen(first.foot));
        expect((p - first.foot).distance, lessThan(.001));
        for (int i = 0; i < 250; i++) {
          lens.follow(1 / 60, 30, reduced: true);
        }
        expect(lens.centre, greaterThanOrEqualTo(lens.width / 2 - .01));
        expect(lens.zoom, closeTo(1, .001));
      }
    },
  );
  test('proximity, conversation, checkpoints and natural consequences', () {
    expect(rules.act(first, HomeAction.mother), isNull);
    expect(rules.act(first, HomeAction.grove), isNull);
    expect(rules.land(first, scene.stops['visitor']!, false), isNull);
    expect(atMother().node, 'hop');
    expect(talk().facts, containsAll(['hop', 'talk']));
    final seen = observe();
    expect(seen.facts, contains('seen'));
    expect(rules.act(seen, HomeAction.collect), isNull);
    final edge = rules.act(
      walk(seen, scene.stops['grove']!),
      HomeAction.grove,
    )!;
    expect(edge.arrived, isTrue);
    expect(edge.inventory.at('ground'), {'plum'});
    expect(book.journey.points({}), 0);
    expect(rules.act(edge, HomeAction.home)!.facts, contains('home'));
  });
  test(
    'pickup, save, restore, undo, retry and placement conserve inventory',
    () {
      final s = walk(observe(), const Offset(690, 660));
      Snapshot restore(Snapshot s) =>
          Snapshot.read(jsonDecode(jsonEncode(s.encode())), scene);
      final held = restore(rules.act(s, HomeAction.collect)!);
      expect(held.carrying, isTrue);
      expect(rules.act(held, HomeAction.collect), isNull);
      expect(
        rules.act(walk(held, scene.stops['grove']!), HomeAction.grove),
        isNull,
      );
      final undo = restore(rules.act(held, HomeAction.putBack)!);
      expect(undo.inventory.at('ground'), {'plum'});
      final placed = restore(
        rules.act(walk(held, const Offset(900, 659)), HomeAction.share)!,
      );
      expect(placed.inventory.at('basket'), {'plum'});
      expect(rules.act(placed, HomeAction.share), isNull);
    },
  );
  test('capacity, selecting, arranging, activation and prerequisites', () {
    var s = first.change(
      foot: const Offset(900, 659),
      inventory: Inventory({'nut': 'bag', 'seed': 'basket'}),
    );
    const arrange = ActionRule(
      'share',
      Verb.arrange,
      item: 'nut',
      source: 'bag',
      destination: 'basket',
      capacity: 2,
      completes: 'done',
    );
    expect(s.inventory.move(id: 'nut', from: 'bag', to: 'basket'), isNull);
    s = arrange.apply(scene, s)!;
    expect(s.facts, contains('done'));
    expect(arrange.apply(scene, s), isNull);
    expect(const ActionRule('plum', Verb.select).apply(scene, s), isNull);
    expect(ActionRule.from(scene.actions['grove']!).apply(scene, s), isNull);
    expect(
      scene.props['visitor']!.allows(Verb.inspect, scene.stops['visitor']!),
      isTrue,
    );
  });
  test('invalid checkpoints fail closed', () {
    for (final input in [
      {'line': 77},
      {'edition': 9},
      {
        'foot': [550, 650],
      },
      {
        'items': {'x': 'paw'},
      },
      {'node': 'grove.edge'},
    ]) {
      expect(
        () => Snapshot.read({...first.encode(), ...input}, scene),
        throwsFormatException,
      );
    }
  });
  test('stable scoped keys, policy revocation and bad ids', () {
    var allowed = true;
    final a = TrailLease('a' * 32, 'b' * 32, allowed: () => allowed);
    expect(a.key, isNot(TrailLease('c' * 32, 'b' * 32).key));
    allowed = false;
    expect(a.check, throwsStateError);
    expect(() => TrailLease('name', '1'), throwsArgumentError);
  });
}
