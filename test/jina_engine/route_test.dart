import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jain_stories_app/features/jina_trails/engine/content.dart';
import 'package:jain_stories_app/features/jina_trails/engine/game.dart';
import 'package:jain_stories_app/features/jina_trails/engine/route.dart';
import 'package:jain_stories_app/features/jina_trails/engine/rules.dart';
import 'package:jain_stories_app/features/jina_trails/engine/sound.dart';
import 'package:jain_stories_app/features/jina_trails/engine/stage.dart';
import 'package:jain_stories_app/features/jina_trails/engine/store.dart';

class _Audio implements TrailSound {
  bool paused = true, closed = false;
  int opens = 0;
  final played = <Cue>[];
  @override
  Future<void> open() async {
    opens++;
  }

  @override
  void mix(Options options, {required bool paused}) {
    this.paused = paused;
  }

  @override
  void play(Cue cue) {
    if (!paused) played.add(cue);
  }

  @override
  void voice(String clip) {}
  @override
  Future<void> close() async {
    closed = true;
  }
}

class _Save implements TrailSave {
  _Save(this.book, this.last);
  final TrailBook book;
  @override
  final lease = TrailLease('a' * 32, 'b' * 32);
  Snapshot last;
  int revision = 0;
  bool full = false;
  @override
  Future<Stored> read() async => (
    state: last,
    revision: revision,
    recovered: false,
    progress: Progress(book.journey, {}, {}),
  );
  @override
  Future<int> save(int expected, Snapshot state) async {
    if (full) throw StateError('Storage full');
    lease.check();
    if (expected != revision) throw StateError('Stale revision');
    last = Snapshot.read(state.encode(), book.scene);
    return ++revision;
  }

  @override
  Future<void> close() async {
    lease.revoke();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late TrailBook book;
  late HomeGame game;
  late _Audio audio;
  late _Save save;
  setUpAll(() async {
    book = await TrailBook.load();
  });
  Future<void> step(WidgetTester t, [int count = 1]) async {
    for (int i = 0; i < count; i++) {
      await t.pump(const Duration(milliseconds: 50));
    }
  }

  Future<void> start(
    WidgetTester t, {
    Snapshot? checkpoint,
    double scale = 1,
  }) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(320, 568);
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    save = _Save(book, checkpoint ?? Snapshot.start(book.scene));
    audio = _Audio();
    game = HomeGame(book, save, audio);
    await t.runAsync(game.prepare);
    await t.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(scale)),
          child: TrailRoute(openGame: () async => game),
        ),
      ),
    );
    // Allow real codec-future callbacks to cross back into the widget clock.
    await step(t, 3);
    await t.runAsync(() => Future<void>.delayed(Duration.zero));
    await step(t, 4);
    expect(game.loadedScene, isTrue, reason: 'load failed = ${game.failed}');
    expect(audio.opens, 1);
  }

  testWidgets(
    'local entry, physical approach, interactive opening and reversible fruit journey',
    (t) async {
      await start(t);
      expect(find.text('Go to Mother'), findsOneWidget);
      await t.tap(find.text('Go to Mother'));
      await step(t, 25);
      expect(game.state.line, 0);
      for (int i = 0; i < 6; i++) {
        expect(game.state.line, i);
        game.request(HomeAction.next);
        game.request(HomeAction.next);
        await step(t, 10);
      }
      expect(game.state.facts, contains('talk'));
      game.request(HomeAction.visitor);
      await step(t, 110);
      expect(game.state.facts, contains('seen'));
      game.request(HomeAction.around);
      await step(t, 95);
      expect(game.primary, HomeAction.collect);
      for (final a in [
        HomeAction.collect,
        HomeAction.putBack,
        HomeAction.collect,
        HomeAction.share,
      ]) {
        game.request(a);
        game.request(a);
        await step(t, 100);
        expect(game.state.inventory.positions.length, 1);
        expect(game.state.carrying, a == HomeAction.collect);
        expect(game.shownFruit, game.fruit);
      }
      expect(game.fruit, 'basket');
      game.request(HomeAction.grove);
      await step(t, 120);
      expect(save.last.arrived, isTrue);
      expect(game.progress.points, 0);
      expect(audio.played, contains(Cue.step));
      game.request(HomeAction.home);
      await step(t, 240);
      expect(game.state.line, 0);
      await t.pumpWidget(const SizedBox());
      await t.pump();
      expect(game.library.residentCount, 0);
      expect(audio.closed, isTrue);
      expect(save.lease.valid, isFalse);
    },
  );

  testWidgets(
    'checkpoint resumes an interrupted crossing from the last safe landing',
    (t) async {
      final s = Snapshot.start(book.scene).change(
        node: 'crossing',
        facts: {'talk', 'hop', 'seen', 'passed'},
        foot: const Offset(828, 680),
      );
      await start(t, checkpoint: s);
      expect(game.player.moving, isTrue);
      await step(t, 105);
      expect(game.state.arrived, isTrue);
      expect(game.fruit, 'ground');
    },
  );

  testWidgets(
    'manual pause outlives background, options and text expansion in three scripts',
    (t) async {
      final s = Snapshot.start(
        book.scene,
      ).change(node: 'talk', foot: book.scene.stops['mother'], line: 4);
      await start(t, checkpoint: s, scale: 1.5);
      game.menu(true);
      await step(t);
      final clock = game.clock;
      game.lifecycleStateChange(AppLifecycleState.paused);
      game.lifecycleStateChange(AppLifecycleState.resumed);
      await step(t, 10);
      expect(game.clock, clock);
      expect(audio.paused, isTrue);
      for (final language in Language.values) {
        game.configure((
          language: language,
          music: false,
          sounds: false,
          reduced: true,
        ));
        game.menu(false);
        await step(t, 3);
        expect(find.text(book.text(language, 'enough')), findsOneWidget);
        expect(game.minku.reducedMotion, isTrue);
        expect(save.last.options.language, language);
        game.menu(true);
        await step(t);
      }
      game.menu(false);
      await step(t, 2);
      expect(audio.paused, isFalse);
      await t.pumpWidget(const SizedBox());
      await t.pump();
    },
  );

  testWidgets('failed save freezes play without publishing the next line', (
    t,
  ) async {
    final s = Snapshot.start(
      book.scene,
    ).change(node: 'talk', foot: book.scene.stops['mother'], line: 0);
    await start(t, checkpoint: s);
    save.full = true;
    game.request(HomeAction.next);
    await step(t, 3);
    expect(game.failed, isTrue);
    expect(game.state.line, 0);
    expect(audio.paused, isTrue);
    expect(find.text('Try again'), findsOneWidget);
  });
  testWidgets('revoked lease stops updates and rejects late work', (t) async {
    await start(t);
    save.lease.revoke();
    await step(t, 2);
    expect(game.failed, isTrue);
    game.request(HomeAction.mother);
    expect(game.player.moving, isFalse);
    expect(save.revision, 0);
  });
  test(
    'resource swap reuses resident cast, cancels stale loads and releases final leases',
    () async {
      final loader = WorldLoader();
      final first = await loader.enter(
        book.scene,
        Snapshot.start(book.scene),
        allowed: () => true,
        reduced: false,
      );
      final size = loader.library.decodedTextureBytes;
      expect(size, greaterThan(0));
      final second = await loader.enter(
        book.scene,
        Snapshot.start(book.scene),
        allowed: () => true,
        reduced: true,
      );
      expect(first.player.actor.isDisposed, isTrue);
      expect(second.player.actor.reducedMotion, isTrue);
      expect(loader.library.decodedTextureBytes, size);
      final stale = loader.enter(
        book.scene,
        Snapshot.start(book.scene),
        allowed: () => true,
        reduced: true,
      );
      loader.close();
      await expectLater(stale, throwsA(anything));
      expect(loader.library.residentCount, 0);
    },
  );
}
