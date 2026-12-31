import 'dart:ui' as ui;

import 'package:flame/components.dart' show Vector2;
import 'package:flutter_test/flutter_test.dart';
import 'package:jain_stories_app/features/jina_trails/characters/characters.dart';

class _GripProbe implements TrailAttachment {
  @override
  TrailSocket get socket => TrailSocket.grip;
  double direction = 0;

  @override
  void draw(ui.Canvas canvas, ui.Offset at, double height, TrailAnimal animal) {
    direction = canvas.getTransform().first.sign;
  }

  double sample(TrailCharacter actor) {
    final recorder = ui.PictureRecorder();
    actor.renderTree(ui.Canvas(recorder));
    recorder.endRecording().dispose();
    return direction;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late CharacterLibrary library;
  late TrailCharacter rabbit;
  setUp(() async {
    library = CharacterLibrary();
    rabbit = await TrailCharacter.load(library, TrailAnimal.minku);
  });

  tearDown(() {
    rabbit.dispose();
    expect(library.residentCount, 0);
    library.close();
  });

  test('an unsupported role or transfer does not mutate playback', () {
    expect(rabbit.play(TrailMotion.fly), MotionResult.unsupported);
    expect(rabbit.play(TrailMotion.place), MotionResult.wrongPosture);
    expect(rabbit.motion, TrailMotion.idle);
    expect(rabbit.pending, isNull);
    expect(() => rabbit.update(-1), throwsArgumentError);
    expect(() => rabbit.update(double.nan), throwsArgumentError);
    expect(() => rabbit.update(double.infinity), throwsArgumentError);
    expect(
      () => rabbit.markerSocket(TrailMotion.idle, TrailSignal.grasp),
      throwsArgumentError,
    );
  });

  test(
    'a dropped frame crosses every marker, completes once and drains a single queue',
    () {
      final marks = <TrailSignal>[];
      var completions = 0, cancels = 0;
      expect(
        rabbit.play(
          TrailMotion.hop,
          onSignal: marks.add,
          onComplete: () => completions++,
        ),
        MotionResult.started,
      );
      expect(
        rabbit.play(TrailMotion.hop, onCancel: () => cancels++),
        MotionResult.queued,
      );
      expect(
        rabbit.play(
          TrailMotion.collect,
          onSignal: marks.add,
          onComplete: () => completions++,
        ),
        MotionResult.replaced,
      );
      expect(rabbit.play(TrailMotion.blink), MotionResult.busy);
      expect(cancels, 1);
      rabbit.update(53);
      expect(completions, 2);
      expect(marks, [
        TrailSignal.push,
        TrailSignal.liftOff,
        TrailSignal.touchDown,
        TrailSignal.gather,
        TrailSignal.grasp,
      ]);
      expect(rabbit.x, closeTo(rabbit.displacement(TrailMotion.hop).dx, 0.001));
      expect(rabbit.motion, TrailMotion.carry);
      expect(rabbit.posture, TrailPosture.carrying);
      expect(rabbit.pending, isNull);
    },
  );

  test(
    'the two loaded carriers keep their separation through forty hops',
    () async {
      final chintu = await TrailCharacter.load(
        library,
        TrailAnimal.chintu,
        posture: TrailPosture.carrying,
      );
      try {
        rabbit.play(TrailMotion.collect);
        rabbit.update(rabbit.duration);
        chintu.x = 155;
        const step = TrailMotion.carryHop;
        expect(rabbit.displacement(step).dx, closeTo(54.72, 0.0001));
        expect(chintu.displacement(step).dx, closeTo(54.72, 0.0001));
        for (var hop = 0; hop < 40; hop++) {
          expect(rabbit.play(step), MotionResult.started);
          expect(chintu.play(step), MotionResult.started);
          expect(rabbit.duration, chintu.duration);
          final dt = rabbit.duration / 60;
          for (var frame = 0; frame < 60; frame++) {
            rabbit.update(dt);
            chintu.update(dt);
            expect(chintu.x - rabbit.x, closeTo(155, 0.025));
            expect(chintu.contactMask == 0, rabbit.contactMask == 0);
          }
        }
      } finally {
        chintu.dispose();
      }
    },
  );

  test(
    'Chintu rolls around a stationary toe before takeoff and after landing',
    () async {
      for (final action in [
        TrailMotion.hop,
        TrailMotion.scamper,
        TrailMotion.carryHop,
      ]) {
        final actor = await TrailCharacter.load(
          library,
          TrailAnimal.chintu,
          posture: action == TrailMotion.carryHop
              ? TrailPosture.carrying
              : TrailPosture.normal,
        );
        try {
          final start = actor.parentSocket(TrailSocket.hind);
          final delta = actor.displacement(action).dx;
          actor.play(action);
          final dt = actor.duration / 240;
          for (var i = 0; i < 240; i++) {
            actor.update(dt);
            if (actor.contactMask == 0) continue;
            final toe = actor.parentSocket(TrailSocket.hind);
            expect(toe.x, closeTo(start.x + (i >= 120 ? delta : 0), 0.02));
            expect(toe.y, closeTo(start.y, 0.02));
          }
        } finally {
          actor.dispose();
        }
      }
    },
  );

  test('a queued reversal keeps a grasp and rejoins the loaded pose', () async {
    for (final animal in [TrailAnimal.minku, TrailAnimal.chintu]) {
      final actor = await TrailCharacter.load(library, animal);
      try {
        actor.play(TrailMotion.collect);
        expect(actor.face(TrailFacing.left), MotionResult.queued);
        expect(actor.pending, TrailMotion.carryTurn);
        actor.update(actor.duration);
        expect(actor.motion, TrailMotion.carryTurn);
        final probe = _GripProbe();
        actor.attachment = probe;
        final start = actor.parentSocket(TrailSocket.grip);
        actor.update(actor.duration * 0.49999);
        final before = actor.parentSocket(TrailSocket.grip);
        expect(probe.sample(actor), 1);
        actor.update(actor.duration * 0.00002);
        expect(actor.facing, TrailFacing.left);
        expect(probe.sample(actor), 1);
        expect(
          actor.parentSocket(TrailSocket.grip).distanceTo(before),
          lessThan(0.03),
        );
        actor.update(actor.duration * 0.49999);
        final end = actor.parentSocket(TrailSocket.grip);
        expect(probe.sample(actor), -1);
        expect(end.x, closeTo(-start.x, 0.01));
        expect(end.y, closeTo(start.y, 0.01));
        expect(actor.motion, TrailMotion.carry);
        expect(actor.play(TrailMotion.turn), MotionResult.started);
        expect(actor.motion, TrailMotion.carryTurn);
        actor.update(actor.duration);
        expect(actor.posture, TrailPosture.carrying);
      } finally {
        actor.dispose();
      }
    }
  });

  test('pause in flight freezes pose, movement and callbacks until resume', () {
    var calls = 0;
    rabbit.play(TrailMotion.quickHop, onComplete: () => calls++);
    rabbit.update(rabbit.duration * 0.51);
    final before = rabbit.position.clone(),
        eye = rabbit.parentSocket(TrailSocket.eye);
    expect(rabbit.contactMask, 0);
    rabbit.pause();
    rabbit.update(20);
    expect(rabbit.position, before);
    expect(rabbit.parentSocket(TrailSocket.eye), eye);
    expect(calls, 0);
    rabbit.resume();
    rabbit.update(1);
    expect(rabbit.contactMask, 3);
    expect(calls, 1);
  });

  test('pause and disposal are safe inside a marker callback', () {
    var signals = 0, cancelled = 0, completions = 0;
    rabbit.play(
      TrailMotion.hop,
      onSignal: (s) {
        signals++;
        if (s == TrailSignal.push) rabbit.pause();
        if (s == TrailSignal.liftOff) rabbit.dispose();
      },
      onCancel: () => cancelled++,
      onComplete: () => completions++,
    );
    rabbit.play(TrailMotion.listen, onCancel: () => cancelled++);
    rabbit.update(1);
    expect(signals, 1);
    expect(rabbit.paused, isTrue);
    rabbit.resume();
    rabbit.update(1);
    rabbit.dispose();
    expect(signals, 2);
    expect(cancelled, 2);
    expect(completions, 0);
    expect(rabbit.play(TrailMotion.hop), MotionResult.disposed);
  });

  test(
    'reversal waits for support, coalesces taps and mirrors the next step',
    () {
      final delta = rabbit.displacement(TrailMotion.hop).dx;
      rabbit.play(TrailMotion.hop);
      rabbit.update(0.26);
      expect(rabbit.face(TrailFacing.left), MotionResult.queued);
      expect(rabbit.face(TrailFacing.left), MotionResult.queued);
      expect(rabbit.facing, TrailFacing.right);
      rabbit.update(0.3);
      expect(rabbit.motion, TrailMotion.turn);
      expect(rabbit.face(TrailFacing.left), MotionResult.alreadyFacing);
      expect(rabbit.x, closeTo(delta, 1e-4));
      rabbit.update(0.4);
      expect(rabbit.facing, TrailFacing.left);
      expect(rabbit.parentSocket(TrailSocket.eye).x, lessThan(rabbit.x));
      rabbit.play(TrailMotion.hop);
      rabbit.update(1);
      expect(rabbit.x, closeTo(0, 0.001));
      expect(rabbit.facing, TrailFacing.left);
    },
  );

  test(
    'stop drops the next destination without teleporting or losing the carried item',
    () {
      rabbit.play(TrailMotion.collect);
      rabbit.play(TrailMotion.carryHop);
      rabbit.update(1.35);
      rabbit.play(TrailMotion.place);
      rabbit.stopSafely();
      rabbit.update(1);
      expect(rabbit.motion, TrailMotion.carry);
      expect(
        rabbit.x,
        closeTo(rabbit.displacement(TrailMotion.carryHop).dx, 1e-4),
      );
      rabbit.face(TrailFacing.left);
      rabbit.play(TrailMotion.place);
      rabbit.update(2.2);
      expect(rabbit.posture, TrailPosture.normal);
    },
  );

  test(
    'brace waits for an explicit release and honours an early safe stop',
    () {
      final events = <TrailSignal>[];
      rabbit.play(TrailMotion.brace, onSignal: events.add, holdSupport: true);
      rabbit.update(10);
      expect(events, [TrailSignal.support]);
      expect(rabbit.holdingSupport, isTrue);
      rabbit.releaseSupport();
      rabbit.update(3);
      expect(events.last, TrailSignal.releaseSupport);
      rabbit.play(TrailMotion.brace, holdSupport: true);
      rabbit.stopSafely();
      rabbit.update(4);
      expect(rabbit.motion, TrailMotion.idle);
    },
  );

  test(
    'an attachment can be targeted exactly before a mirrored handoff',
    () async {
      final items = await TrailItems.load();
      addTearDown(items.dispose);
      for (final id in [TrailAnimal.minku, TrailAnimal.chintu]) {
        final actor = await TrailCharacter.load(
          library,
          id,
          position: Vector2(240, 173),
          facing: TrailFacing.left,
        );
        final grip = actor.markerSocket(TrailMotion.collect, TrailSignal.grasp);
        final bounds = items.bounds(
          TrailItem.plum,
          ui.Offset(grip.x, grip.y),
          actor.height,
          id,
        );
        expect(bounds.bottom, closeTo(actor.y, 0.15));
        actor.play(
          TrailMotion.collect,
          onSignal: (s) {
            if (s == TrailSignal.grasp) {
              expect(
                actor.parentSocket(TrailSocket.grip).distanceTo(grip),
                lessThan(0.001),
              );
              actor.attachment = items.attach(TrailItem.plum);
            }
          },
        );
        actor.update(1.3);
        expect(actor.attachment, isNotNull);
        expect(
          actor
              .markerSocket(TrailMotion.place, TrailSignal.release)
              .distanceTo(grip),
          lessThan(0.08),
        );
        actor.dispose();
      }
    },
  );

  test(
    'all hop speeds pin contact, launch, land and restore the same scale',
    () {
      for (final move in [
        TrailMotion.slowHop,
        TrailMotion.hop,
        TrailMotion.quickHop,
        TrailMotion.retreat,
      ]) {
        final x0 = rabbit.x, height = rabbit.height;
        final dx = rabbit.displacement(move).dx;
        rabbit.play(move);
        final dt = rabbit.duration / 100;
        final planted = rabbit.parentSocket(TrailSocket.hind).x;
        for (int i = 1; i <= 100; i++) {
          rabbit.update(dt);
          if (i <= 34) {
            expect(rabbit.x, closeTo(x0, 0.001));
            expect(
              rabbit.parentSocket(TrailSocket.hind).x,
              closeTo(planted, 0.001),
            );
          }
          if (i == 51) expect(rabbit.contactMask, 0);
          if (i >= 68) expect(rabbit.x, closeTo(x0 + dx, 0.001));
          expect(rabbit.height, height);
        }
        expect(rabbit.motion, TrailMotion.idle);
        expect(rabbit.contactMask, 3);
      }
    },
  );

  test('reduced motion uses stationary endpoints and preserves transfers', () {
    rabbit.reducedMotion = true;
    final eye = rabbit.parentSocket(TrailSocket.eye);
    rabbit.update(2);
    expect(rabbit.parentSocket(TrailSocket.eye), eye);
    rabbit.play(TrailMotion.hop);
    expect(rabbit.duration, lessThan(0.55));
    final dt = rabbit.duration / 100;
    for (var n = 0; n < 100; n++) {
      rabbit.update(dt);
      expect(rabbit.contactMask, 3);
    }
    expect(rabbit.x, closeTo(rabbit.displacement(TrailMotion.hop).dx, 0.001));
    rabbit.play(TrailMotion.collect);
    rabbit.play(TrailMotion.place);
    rabbit.update(2);
    expect(rabbit.posture, TrailPosture.normal);
  });

  test('completion may request another action using remaining frame time', () {
    rabbit.play(
      TrailMotion.hop,
      onComplete: () => rabbit.play(TrailMotion.listen),
    );
    rabbit.update(0.66);
    expect(rabbit.motion, TrailMotion.listen);
    expect(rabbit.progress, closeTo(0.11 / rabbit.duration, 1e-6));
  });

  test('front registration stays fixed across the facing marker', () async {
    for (final id in [
      TrailAnimal.minku,
      TrailAnimal.mother,
      TrailAnimal.chintu,
      TrailAnimal.gajju,
    ]) {
      final actor = await TrailCharacter.load(library, id);
      actor.play(TrailMotion.turn);
      actor.update(actor.duration * 0.49999);
      final before = actor.parentSocket(TrailSocket.eye);
      expect(actor.facing, TrailFacing.right);
      actor.update(actor.duration * 0.00002);
      expect(actor.facing, TrailFacing.left);
      expect(
        actor.parentSocket(TrailSocket.eye).distanceTo(before),
        lessThan(1.5),
        reason: id.name,
      );
      actor.dispose();
    }
  });

  test('contacted feet in a four-beat walk stay at a world pin', () async {
    final actor = await TrailCharacter.load(library, TrailAnimal.gajju);
    final stride = actor.displacement(TrailMotion.walk).dx;
    final start = [
      for (final foot in [TrailSocket.hind, TrailSocket.fore])
        actor.parentSocket(foot).x,
    ];
    var beats = 0, done = 0;
    actor.play(
      TrailMotion.walk,
      onSignal: (s) {
        if (s == TrailSignal.footfall) beats++;
      },
      onComplete: () => done++,
    );
    final step = actor.duration / 240;
    for (int i = 0; i < 240; i++) {
      actor.update(step);
      expect(actor.contactMask, isNot(0));
      for (int bit = 0; bit < 2; bit++) {
        if (actor.contactMask & (1 << bit) == 0) continue;
        final dx =
            actor
                .parentSocket(bit == 0 ? TrailSocket.hind : TrailSocket.fore)
                .x -
            start[bit];
        expect(dx, anyOf(closeTo(0, 0.02), closeTo(stride, 0.02)));
      }
    }
    expect(beats, 4);
    expect(done, 1);
    actor.dispose();
  });

  test('perching has a stable foot plane until actual departure', () async {
    final actor = await TrailCharacter.load(library, TrailAnimal.chikki);
    expect(actor.contactMask, 0);
    actor.play(TrailMotion.land);
    actor.update(actor.duration);
    expect(actor.motion, TrailMotion.rest);
    final foot = actor.parentSocket(TrailSocket.fore);
    actor.update(0.89);
    expect(
      actor.parentSocket(TrailSocket.fore).distanceTo(foot),
      lessThan(0.08),
    );
    expect(actor.play(TrailMotion.fly), MotionResult.wrongPosture);
    actor.play(TrailMotion.rise);
    actor.play(TrailMotion.fly);
    actor.update(3);
    expect(actor.contactMask, 0);
    expect(actor.motion, TrailMotion.idle);
    actor.dispose();
  });

  test(
    'changing motion preference mid-hop preserves the committed landing',
    () {
      rabbit.play(TrailMotion.hop);
      final expected = rabbit.displacement(TrailMotion.hop);
      rabbit.update(0.24);
      final mid = rabbit.x;
      rabbit.reducedMotion = true;
      expect(rabbit.x, mid);
      rabbit.update(0.5);
      expect(rabbit.x, closeTo(expected.dx, 0.001));
      final eye = rabbit.parentSocket(TrailSocket.eye);
      rabbit.update(1.25);
      expect(rabbit.parentSocket(TrailSocket.eye), eye);
    },
  );
}
