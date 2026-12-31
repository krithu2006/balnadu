import 'package:flutter_test/flutter_test.dart';
import 'package:jain_stories_app/features/jina_trails/characters/characters.dart';
import 'package:jain_stories_app/features/jina_trails/engine/actors.dart';
import 'package:jain_stories_app/features/jina_trails/engine/content.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late SceneSpec scene;
  late CharacterLibrary library;
  late TrailWalker player;
  setUpAll(() async {
    scene = (await TrailBook.load()).scene;
  });
  setUp(() async {
    library = CharacterLibrary();
    player = TrailWalker(
      await TrailCharacter.load(
        library,
        TrailAnimal.minku,
        referenceHeight: 112,
      ),
      scene.ground,
      scene.spawn,
    );
  });
  tearDown(() {
    player.actor.dispose();
    expect(library.residentCount, 0);
    library.close();
  });
  void run(TrailWalker w, int steps) {
    for (int i = 0; i < steps; i++) {
      w.step(1 / 60);
    }
  }

  test(
    'each planted interval pins the player, all intermediate points safe',
    () {
      int count = 0;
      final goal = scene.stops['grove']!;
      expect(player.walkTo(goal, arrived: () => count++), isTrue);
      int moving = 0;
      for (int i = 0; i < 550; i++) {
        final foot = player.foot;
        final contacts = player.actor.contactMask;
        player.step(1 / 60);
        expect(scene.ground.safe(player.foot), isTrue);
        if (contacts != 0 && player.actor.contactMask != 0) {
          expect((foot - player.foot).distance, lessThan(.02));
        }
        if (foot != player.foot) moving++;
      }
      expect(count, 1);
      expect(moving, greaterThan(45));
      expect(player.foot, goal);
    },
  );
  test('in-flight retarget, turn and stop complete only committed step', () {
    var stale = false;
    player.walkTo(const Offset(800, 674), arrived: () => stale = true);
    run(player, 12);
    final landing = player.landing!;
    player.walkTo(const Offset(232, 661));
    expect(player.landing, landing);
    run(player, 180);
    expect(stale, isFalse);
    expect(player.foot, const Offset(232, 661));
    expect(player.actor.facing, TrailFacing.left);
    player.walkTo(const Offset(1000, 624));
    run(player, 33);
    final next = player.landing!;
    player.cancel();
    run(player, 180);
    expect(player.foot, next);
    expect(player.moving, isFalse);
  });
  test('reduced motion switches only between grounded poses', () {
    player.actor.reducedMotion = true;
    const p = Offset(365, 662);
    player.walkTo(p);
    for (int i = 0; i < 70; i++) {
      player.step(1 / 60);
      expect([scene.spawn, p], contains(player.foot));
    }
    expect(player.foot, p);
  });
  test(
    'both transfers can be aligned at the exact socket and safe approach',
    () {
      for (final motion in [TrailMotion.collect, TrailMotion.place]) {
        final p = player.approach(
          scene.props['plum']!.at,
          motion,
          motion == TrailMotion.collect
              ? TrailSignal.grasp
              : TrailSignal.release,
        );
        expect(p.dx, greaterThan(605));
        expect(scene.ground.safe(p), isTrue);
        expect((scene.props['plum']!.at - p).distance, lessThan(120));
      }
    },
  );
  test(
    'all five cast members share an atlas lease per species and react',
    () async {
      for (final id in TrailAnimal.values) {
        final actor = await TrailCharacter.load(library, id);
        final npc = Companion(TrailWalker(actor, scene.ground, scene.spawn));
        npc.update(.016, const Offset(220, 660));
        expect(npc.close, isTrue);
        for (int i = 0; i < 180; i++) {
          npc.update(1 / 60, const Offset(220, 660));
        }
        expect(actor.facing, TrailFacing.left);
        if (id != TrailAnimal.mother) {
          var done = false;
          npc.guide(const Offset(401, 661), () => done = true);
          run(npc.walker, 450);
          expect(done, isTrue, reason: id.name);
        }
        actor.dispose();
      }
      expect(library.residentCount, 1);
    },
  );
}
