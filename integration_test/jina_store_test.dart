import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:jain_stories_app/features/jina_trails/engine/content.dart';
import 'package:jain_stories_app/features/jina_trails/engine/rules.dart';
import 'package:jain_stories_app/features/jina_trails/engine/store.dart';
import 'package:sqflite/sqflite.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  late TrailBook book;
  late String path;
  TrailLease profile([String child = 'a', String space = 'c']) =>
      TrailLease(space * 32, child * 32);
  Future<TrailStore> open([TrailLease? session]) =>
      TrailStore.open(book, session: session, path: path);
  setUpAll(() async {
    book = await TrailBook.load();
  });
  setUp(() {
    path = 'jina-test-${DateTime.now().microsecondsSinceEpoch}.db';
  });
  tearDown(() async {
    await deleteDatabase(path);
  });
  Snapshot home() => Snapshot.start(book.scene).change(
    node: 'grove.edge',
    foot: book.scene.stops['grove'],
    facts: {'talk', 'seen', 'passed', 'home'},
  );
  testWidgets(
    'guest survives close, offline reopen and CAS prevents stale writes',
    (tester) async {
      var db = await open();
      final key = db.lease.key;
      final row = await db.read();
      expect(row.progress.points, 0);
      expect(row.progress.world, 'home');
      expect(row.progress.unlocked, isEmpty);
      final edited = row.state.change(
        options: (
          language: Language.kn,
          sounds: false,
          music: true,
          reduced: true,
        ),
      );
      expect(await db.save(0, edited), 1);
      await expectLater(db.save(0, row.state), throwsStateError);
      await db.close();
      db = await open();
      expect(db.lease.key, key);
      expect((await db.read()).state.options, edited.options);
      await db.close();
    },
  );
  testWidgets(
    'spaces and child incarnations isolate checkpoints and receipts',
    (tester) async {
      final a = await open(profile());
      await a.save(0, home());
      await a.achieve(
        'B1',
        goals: book.journey.level('B1').goals,
        safeExit: true,
      );
      for (final other in [profile('b'), profile('a', 'd')]) {
        final db = await open(other);
        final row = await db.read();
        expect(row.state.node, 'doorstep');
        expect(row.progress.points, 0);
        expect(row.progress.world, 'home');
        expect(row.progress.unlocked, isEmpty);
        await db.close();
      }
      a.lease.revoke();
      await expectLater(a.save(1, home()), throwsStateError);
      await a.close();
      final again = await open(profile());
      expect((await again.read()).progress.points, 100);
      await again.close();
    },
  );
  testWidgets('duplicate completions, rollback, replay, 5+5+6 gates and cap', (
    tester,
  ) async {
    final db = await open();
    await expectLater(db.achieve('B1'), throwsStateError);
    await db.save(0, home());
    await expectLater(db.achieve('B2'), throwsStateError);
    await expectLater(
      db.achieve('B1', goals: {'leaveTwo'}, safeExit: true),
      throwsStateError,
    );
    expect((await db.read()).progress.objectives, isEmpty);
    var count = 0;
    for (final l in book.journey.levels) {
      final before = (await db.read()).progress;
      expect(before.next, l);
      expect(before.unlocked, contains(l.world));
      await db.achieve(l.id, goals: {l.goals.first});
      final results = await Future.wait(
        List.generate(
          3,
          (_) => db.achieve(l.id, goals: l.goals, safeExit: true),
        ),
      );
      count++;
      final expected =
          count * 100 + 200 * [5, 10, 16].where((n) => n <= count).length;
      expect(results.every((p) => p.points == expected), isTrue);
      await db.replay(l.id, 'entry');
      expect(await db.replayNode(l.id), 'entry');
      expect((await db.achieve(l.id, safeExit: true)).points, expected);
    }
    await db.close();
    final after = await open();
    final row = await after.read();
    expect(row.progress.points, 2200);
    expect(row.progress.level, 'future.edge');
    expect(row.progress.completed.length, 16);
    await after.close();
  });
  testWidgets(
    'migrate v1, restore valid same-owner predecessor, preserve future versions',
    (tester) async {
      final lease = profile();
      var raw = await openDatabase(
        path,
        version: 1,
        onCreate: (d, v) => TrailStore.migrate(d, 0, v),
      );
      await raw.insert('saves', {
        'owner': lease.key,
        'revision': 7,
        'body': jsonEncode(home().encode()),
      });
      await raw.close();
      final db = await open(lease);
      expect((await db.read()).revision, 7);
      await db.save(7, home());
      raw = await openDatabase(path, singleInstance: false);
      await raw.update('saves', {'body': 'broken'});
      expect((await db.read()).recovered, isTrue);
      expect((await db.read()).state.arrived, isTrue);
      await db.save(8, home());
      expect((await db.read()).recovered, isFalse);
      await raw.update('saves', {'body': '{"edition":55}'});
      await expectLater(db.read(), throwsFormatException);
      expect((await raw.query('saves')).single['body'], '{"edition":55}');
      await db.close();
      await raw.setVersion(99);
      await raw.close();
      await expectLater(open(profile()), throwsA(anything));
      raw = await openDatabase(path);
      expect(await raw.getVersion(), 99);
      await raw.close();
    },
  );
}
