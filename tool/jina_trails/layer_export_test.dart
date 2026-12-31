// Editable layer passes use the production mesh and draw order. Only an
// in-memory copy of the neutral key is masked. The bundle stays intact.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jain_stories_app/features/jina_trails/characters/characters.dart';

const _side = 2048;

class _LayerBundle extends CachingAssetBundle {
  _LayerBundle(this.key, this.data);
  final String key;
  final ByteData data;

  @override
  Future<ByteData> load(String key) async {
    if (key == this.key) return data;
    return rootBundle.load(key);
  }
}

Future<void> _png(String file, ui.Image image) async {
  final data = (await image.toByteData(format: ui.ImageByteFormat.png))!;
  await File(file).writeAsBytes(Uint8List.sublistView(data));
}

Future<ui.Image> _pass(
  TrailAnimal animal,
  double height,
  AssetBundle bundle,
) async {
  final library = CharacterLibrary(bundle: bundle);
  try {
    final actor = await TrailCharacter.load(
      library,
      animal,
      referenceHeight: height,
    );
    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder)..translate(_side * 0.5, _side * 0.88);
    actor.showShadow = false;
    actor.renderTree(canvas);
    final picture = recorder.endRecording();
    try {
      return await picture.toImage(_side, _side);
    } finally {
      picture.dispose();
      actor.dispose();
    }
  } finally {
    library.close();
  }
}

Future<void> _export(TrailAnimal animal, String folder) async {
  final id = animal.name;
  final key = 'assets/jina_trails/characters/$id.jta';
  final src = await rootBundle.load(key);
  final end = 4 + src.getUint32(0, Endian.little);
  final header = jsonDecode(utf8.decode(Uint8List.sublistView(src, 4, end)));
  expect(header['format'], 'JTA1');
  final slots = header['slots'] as List;
  final row =
      (header['clips']['idle']['start'] as int) * (header['stride'] as int);
  final offset = row + 6 + 2 * TrailSocket.values.length;
  final height =
      (animal == TrailAnimal.gajju ? 1180.0 : 1480.0) /
      (header['scale'] as num);
  final full = await _pass(animal, height, rootBundle);
  final order = <String>[];
  final layers = <ui.Image>[];
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder);
  try {
    for (var i = 0; i < slots.length; ++i) {
      if (src.getInt16(end + (offset + i) * 2, Endian.little) == 0) continue;
      final copy = Uint8List.fromList(Uint8List.sublistView(src));
      final data = Int16List.sublistView(copy, end);
      var vertex = offset + slots.length;
      for (var j = 0; j < slots.length; ++j) {
        final count =
            2 * ((slots[j][1] as int) + 1) * ((slots[j][2] as int) + 1);
        if (j != i) {
          data[offset + j] = 0;
          data.fillRange(vertex, vertex + count, 0);
        }
        vertex += count;
      }
      expect(vertex, row + (header['stride'] as int));
      final name = slots[i][0] as String;
      final image = await _pass(
        animal,
        height,
        _LayerBundle(key, ByteData.sublistView(copy)),
      );
      layers.add(image);
      order.add(name);
      canvas.drawImage(image, ui.Offset.zero, ui.Paint());
      await _png('$folder/$name.png', image);
    }
    final picture = recorder.endRecording();
    final merged = await picture.toImage(_side, _side);
    picture.dispose();
    try {
      final a = Uint8List.sublistView((await full.toByteData())!);
      final b = Uint8List.sublistView((await merged.toByteData())!);
      var sum = 0, painted = 0;
      for (var i = 0; i < a.length; i += 4) {
        if (a[i + 3] == 0 && b[i + 3] == 0) continue;
        painted++;
        for (var k = i; k < i + 4; ++k) {
          sum += (a[k] - b[k]).abs();
        }
      }
      // Resampling and source-over rounding can change colour values slightly.
      expect(painted, greaterThan(10000));
      final error = sum / (4 * painted);
      expect(error, lessThan(1.0), reason: id);
      await _png('$folder/mergedimage.png', merged);
      final thumb = ui.PictureRecorder();
      ui.Canvas(thumb).drawImageRect(
        merged,
        const ui.Rect.fromLTWH(0, 0, _side * 1.0, _side * 1.0),
        const ui.Rect.fromLTWH(0, 0, 256, 256),
        ui.Paint()..filterQuality = ui.FilterQuality.medium,
      );
      final preview = thumb.endRecording();
      final small = await preview.toImage(256, 256);
      await _png('$folder/thumbnail.png', small);
      small.dispose();
      preview.dispose();
      await File('$folder/layers.json').writeAsString(
        jsonEncode({
          'actor': id,
          'side': _side,
          'backToFront': order,
          'meanAbsoluteDifference': error,
          'paintedPixels': painted,
        }),
      );
    } finally {
      merged.dispose();
    }
  } finally {
    for (final layer in layers) {
      layer.dispose();
    }
    full.dispose();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const folder = String.fromEnvironment('JINA_LAYERS');
  test(
    'Layer passes reconstruct the neutral production pose',
    () async {
      for (final animal in TrailAnimal.values) {
        final id = animal.name;
        final out = await Directory('$folder/$id').create(recursive: true);
        await _export(animal, out.path);
      }
    },
    skip: folder.isEmpty,
    timeout: const Timeout(Duration(minutes: 5)),
  );
}
