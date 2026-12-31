import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flame/game.dart' show FlameGame, GameWidget;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jain_stories_app/features/jina_trails/characters/characters.dart';

final class _LocalOnly extends CachingAssetBundle {
  final requests = <String>[];
  String? missing;
  String? corrupt;
  Completer<void>? gate;
  @override
  Future<ByteData> load(String key) async {
    requests.add(key);
    if (!key.startsWith('assets/jina_trails/characters/')) {
      throw StateError('External request');
    }
    if (gate != null) await gate!.future;
    if (missing != null && key.endsWith(missing!)) {
      throw StateError('Not in bundle');
    }
    if (corrupt != null && key.endsWith(corrupt!)) return ByteData(10);
    return rootBundle.load(key);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'concurrent loads share one texture, release in either order, reload lazily',
    () async {
      final bundle = _LocalOnly(), library = CharacterLibrary(bundle: bundle);
      expect(bundle.requests, isEmpty);
      final actors = await Future.wait(
        List.generate(
          4,
          (_) => TrailCharacter.load(library, TrailAnimal.mother),
        ),
      );
      expect(bundle.requests.length, 2);
      expect(library.residentCount, 1);
      final bytes = await rootBundle.load(
        'assets/jina_trails/characters/mother.jta',
      );
      final info = jsonDecode(
        utf8.decode(
          Uint8List.sublistView(
            bytes,
            4,
            4 + bytes.getUint32(0, Endian.little),
          ),
        ),
      )['sheet'];
      expect(library.decodedTextureBytes, info['width'] * info['height'] * 4);
      expect(library.motionBytes, greaterThan(0));
      actors[2].dispose();
      expect(library.residentCount, 1);
      for (final actor in actors) {
        actor.dispose();
      }
      expect(library.decodedTextureBytes, 0);
      expect(library.motionBytes, 0);
      final again = await TrailCharacter.load(library, TrailAnimal.mother);
      expect(bundle.requests.length, 4);
      library.close();
      expect(library.residentCount, 1);
      again.dispose();
      await expectLater(
        TrailCharacter.load(library, TrailAnimal.minku),
        throwsStateError,
      );
    },
  );

  test(
    'missing and damaged motion or image assets fail safely and permit retry',
    () async {
      final bundle = _LocalOnly(), library = CharacterLibrary(bundle: bundle);
      for (final ext in ['.jta', '.webp']) {
        for (final badBytes in [true, false]) {
          bundle.missing = badBytes ? null : ext;
          bundle.corrupt = badBytes ? ext : null;
          await expectLater(
            TrailCharacter.load(library, TrailAnimal.minku),
            throwsA(isA<CharacterAssetException>()),
          );
          expect(library.residentCount, 0);
        }
      }
      bundle.missing = bundle.corrupt = null;
      final good = await TrailCharacter.load(library, TrailAnimal.minku);
      expect(good.motion, TrailMotion.idle);
      good.dispose();
      library.close();
    },
  );

  test(
    'library closure during a shared load frees every outstanding lease',
    () async {
      final bundle = _LocalOnly()..gate = Completer<void>();
      final library = CharacterLibrary(bundle: bundle);
      final pending = [
        for (var i = 0; i < 3; i++)
          expectLater(
            TrailCharacter.load(library, TrailAnimal.chikki),
            throwsStateError,
          ),
      ];
      library.close();
      bundle.gate!.complete();
      await Future.wait(pending);
      expect(library.residentCount, 0);
    },
  );

  test('an invalid height or posture cannot retain an atlas', () async {
    final library = CharacterLibrary();
    await expectLater(
      TrailCharacter.load(library, TrailAnimal.gajju, referenceHeight: 0),
      throwsArgumentError,
    );
    await expectLater(
      TrailCharacter.load(
        library,
        TrailAnimal.gajju,
        posture: TrailPosture.perched,
      ),
      throwsArgumentError,
    );
    expect(library.residentCount, 0);
    library.close();
  });

  test(
    'offline item atlas is separate from the actors and checks its lifetime',
    () async {
      final bundle = _LocalOnly()..missing = 'forage.webp';
      await expectLater(
        TrailItems.load(bundle: bundle),
        throwsA(isA<CharacterAssetException>()),
      );
      bundle.missing = null;
      final items = await TrailItems.load(bundle: bundle);
      final recorder = ui.PictureRecorder();
      final canvas = ui.Canvas(recorder);
      for (final key in TrailItem.values) {
        items
            .attach(key)
            .draw(canvas, const ui.Offset(80, 80), 110, TrailAnimal.minku);
      }
      items.dispose();
      items.dispose();
      expect(
        () => items.draw(
          canvas,
          TrailItem.plum,
          ui.Offset.zero,
          96,
          TrailAnimal.minku,
        ),
        throwsStateError,
      );
      recorder.endRecording().dispose();
    },
  );

  test(
    'every exported action completes with identical markers under variable dt and reduced motion',
    () async {
      final bundle = _LocalOnly(), library = CharacterLibrary(bundle: bundle);
      var count = 0;
      for (final id in TrailAnimal.values) {
        final base = await TrailCharacter.load(library, id);
        for (final def in base.motions.values) {
          count++;
          for (final reduced in [false, true]) {
            final actor = await TrailCharacter.load(
              library,
              id,
              posture: def.from,
              reducedMotion: reduced,
            );
            final marks = <TrailSignal>[];
            var done = 0;
            final delta = actor.displacement(def.motion);
            expect(
              actor.play(
                def.motion,
                onSignal: marks.add,
                onComplete: () => done++,
              ),
              MotionResult.started,
            );
            final total = actor.duration;
            for (final fraction in [0.11, 0.02, 0.37, 0.09, 0.41]) {
              actor.update(total * fraction);
            }
            final why = '${id.name} ${def.motion.name} reduced=$reduced';
            expect(done, 1, reason: why);
            expect(marks, def.markers.map((m) => m.signal), reason: why);
            expect(actor.posture, def.to, reason: why);
            expect(actor.x, closeTo(delta.dx, 0.002), reason: why);
            expect(actor.y, closeTo(delta.dy, 0.002), reason: why);
            if (def.motion.turns) {
              expect(actor.facing, TrailFacing.left);
            }
            actor.dispose();
          }
        }
        base.dispose();
      }
      expect(count, 109);
      expect(bundle.requests.length, 10);
      expect(library.residentCount, 0);
      library.close();
    },
  );

  test(
    'renderer emits transparent margins, visible paint and stable model scale at 64, 96, 144',
    () async {
      final library = CharacterLibrary();
      for (final animal in TrailAnimal.values) {
        for (final side in [64.0, 96.0, 144.0]) {
          final actor = await TrailCharacter.load(
            library,
            animal,
            referenceHeight: side,
          );
          expect(
            actor.height,
            closeTo(side * [1, 1.24, 0.76, 0.56, 1.94][animal.index], 0.001),
          );
          actor.showShadow = false;
          final recorder = ui.PictureRecorder();
          final canvas = ui.Canvas(recorder)..translate(256, 400);
          actor.renderTree(canvas);
          final picture = recorder.endRecording();
          final image = await picture.toImage(512, 512);
          final data = (await image.toByteData())!;
          var painted = 0;
          for (int i = 3; i < data.lengthInBytes; i += 4) {
            if (data.getUint8(i) > 96) {
              painted++;
              final pixel = i ~/ 4;
              if (pixel % 512 == 0 ||
                  pixel % 512 == 511 ||
                  pixel < 512 ||
                  pixel >= 511 * 512) {
                fail('Clipped ${animal.name}');
              }
            }
          }
          expect(painted, greaterThan(90), reason: animal.name);
          image.dispose();
          picture.dispose();
          actor.dispose();
        }
      }
      library.close();
    },
  );

  test(
    'all local motion files name the intended animal and use independent original atlases',
    () async {
      final paths = await AssetManifest.loadFromAssetBundle(rootBundle);
      final names = paths
          .listAssets()
          .where((p) => p.startsWith('assets/jina_trails/'))
          .toList();
      expect(
        names.where((p) => p.startsWith('assets/jina_trails/characters/')),
        hasLength(12),
      );
      expect(names.where((p) => p.endsWith('.png')), isEmpty);
      for (final id in TrailAnimal.values) {
        final file = await rootBundle.load(
          'assets/jina_trails/characters/${id.name}.jta',
        );
        final n = file.getUint32(0, Endian.little);
        final meta = jsonDecode(
          utf8.decode(Uint8List.sublistView(file, 4, n + 4)),
        );
        expect(meta['format'], 'JTA1');
        expect(meta['id'], id.name);
      }
    },
  );

  testWidgets(
    'a real Flame mount renders, updates and releases through removal',
    (tester) async {
      final library = CharacterLibrary();
      final actor = (await tester.runAsync(
        () => TrailCharacter.load(library, TrailAnimal.minku),
      ))!;
      final game = FlameGame();
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: GameWidget(game: game),
        ),
      );
      await tester.pump();
      game.add(actor);
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(actor.isMounted, isTrue);
      actor.play(TrailMotion.hop);
      await tester.pump(const Duration(milliseconds: 300));
      expect(actor.x, greaterThan(0));
      actor.removeFromParent();
      await tester.pump(const Duration(milliseconds: 20));
      expect(actor.isDisposed, isTrue);
      expect(library.residentCount, 0);
      await tester.pumpWidget(const SizedBox.shrink());
      library.close();
    },
  );
}
