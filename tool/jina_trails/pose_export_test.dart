// Production renderer contact and model check. No app route is installed.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:jain_stories_app/features/jina_trails/characters/characters.dart';

Future<void> _writeImage(
  Directory folder,
  String name,
  ui.Picture picture,
  int size,
) async {
  final image = await picture.toImage(size, size);
  picture.dispose();
  final bytes = (await image.toByteData(format: ui.ImageByteFormat.png))!;
  image.dispose();
  await File(
    '${folder.path}/$name.png',
  ).writeAsBytes(Uint8List.sublistView(bytes));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const output = String.fromEnvironment('JINA_OUTPUT');
  const ids = String.fromEnvironment('JINA_ACTORS');
  const only = String.fromEnvironment('JINA_ACTIONS');
  const side = int.fromEnvironment('JINA_SIDE', defaultValue: 768);
  const steps = int.fromEnvironment('JINA_STEPS', defaultValue: 10);
  const shadow = bool.fromEnvironment('JINA_SHADOW', defaultValue: true);
  test(
    'Export poses with the production Flame component',
    () async {
      final library = CharacterLibrary();
      final items = await TrailItems.load();
      addTearDown(items.dispose);
      addTearDown(library.close);
      for (final animal in TrailAnimal.values) {
        if (ids.isNotEmpty && !ids.split(',').contains(animal.name)) continue;
        final folder = await Directory(
          '$output/${animal.name}',
        ).create(recursive: true);
        final sample = await TrailCharacter.load(library, animal);
        final motions = <String, dynamic>{};
        final normal = sample.height / 96;
        final framing = switch (animal) {
          TrailAnimal.chikki => 0.46,
          TrailAnimal.gajju => 0.485,
          TrailAnimal.chintu => 0.654,
          _ => 0.705,
        };
        for (final def in sample.motions.values) {
          final key = def.motion.name;
          final info = <String, dynamic>{
            'seconds': def.seconds,
            'samples': def.sampleCount,
            'loop': def.repeats,
            'from': def.from.name,
            'to': def.to.name,
            'markers': [
              for (final m in def.markers) [m.signal.name, m.fraction],
            ],
            'travelAt96': [
              sample.displacement(def.motion).dx,
              sample.displacement(def.motion).dy,
            ],
          };
          motions[key] = info;
          if (only.isNotEmpty && !only.split(',').contains(key)) continue;
          final actor = await TrailCharacter.load(
            library,
            animal,
            posture: def.from,
            referenceHeight: side * framing / normal,
          );
          actor.showShadow = shadow;
          final prop = items.attach(TrailItem.plum);
          if (def.from == TrailPosture.carrying) actor.attachment = prop;
          final result = actor.play(
            def.motion,
            onSignal: (s) {
              if (s == TrailSignal.grasp) actor.attachment = prop;
              if (s == TrailSignal.release) actor.attachment = null;
            },
          );
          expect(result, MotionResult.started, reason: key);
          final snapshots = <Object>[];
          for (var i = 0; i < steps; i++) {
            if (i != 0) actor.update(def.seconds / steps);
            final recorder = ui.PictureRecorder();
            final canvas = ui.Canvas(recorder);
            final floor = (animal == TrailAnimal.chikki ? 0.85 : 0.872) * side;
            canvas.translate(side / 2 - actor.x, floor - actor.y);
            actor.renderTree(canvas);
            await _writeImage(folder, '$key-$i', recorder.endRecording(), side);
            if (animal == TrailAnimal.minku && key == 'idle' && i == 0) {
              final alternate = ui.PictureRecorder();
              final guide = ui.Canvas(alternate)..translate(side / 2, floor);
              actor.attachment = items.attach(TrailItem.pouch);
              actor.renderTree(guide);
              actor.attachment = null;
              await _writeImage(
                folder,
                'pouch-fit',
                alternate.endRecording(),
                side,
              );
            }
            snapshots.add({
              'frame': i,
              'footMask': actor.contactMask,
              'root': [actor.x, actor.y],
              for (final socket in TrailSocket.values)
                socket.name: [
                  actor.parentSocket(socket).x - actor.x + side / 2,
                  actor.parentSocket(socket).y - actor.y + floor,
                ],
            });
          }
          info['frames'] = snapshots;
          actor.dispose();
        }
        await File('${folder.path}/inventory.json').writeAsString(
          jsonEncode({
            'animal': animal.name,
            'relativeHeight': normal,
            'framing': framing,
            'side': side,
            'actions': motions,
          }),
        );
        sample.dispose();
        expect(library.residentCount, 0);
      }
    },
    skip: output.isEmpty,
    timeout: const Timeout(Duration(minutes: 15)),
  );
}
