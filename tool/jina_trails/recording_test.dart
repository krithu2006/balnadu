// Renders actual Flame scene graphs at a fixed capture clock. The device
// review target separately measures live presentation and raster timings.
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/services.dart' show FontLoader, rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:jain_stories_app/features/jina_trails/characters/characters.dart';

import 'review_sequence.dart';

const _width = 1920, _height = 1080, _hz = 60;
const _ink = ui.Color(0xff143d36),
    _paper = ui.Color(0xfffbf5e5),
    _honey = ui.Color(0xfff8ca71);
const _muted = ui.Color(0xff53746b);
const _actions = {
  'idle': 'At ease',
  'breathe': 'Breathing',
  'blink': 'Blink',
  'lookAhead': 'Look ahead',
  'lookBack': 'Look back',
  'ears': 'Ears in motion',
  'sniff': 'Catch a scent',
  'start': 'Gather for a hop',
  'slowHop': 'Short hop',
  'quickHop': 'Quick hop',
  'carryHop': 'Hop with fruit',
  'sag': 'Feel the weight',
  'brace': 'Steady the twig',
  'land': 'Landing',
  'offer': 'Offer the fruit',
  'think': 'A moment to think',
  'collect': 'Pick up the plum',
  'place': 'Set the plum down',
  'celebrate': 'Quiet celebration',
  'talk': 'Gentle conversation',
  'tail': 'Tail sweep',
  'share': 'Share the fruit',
  'rise': 'Lift off',
  'wings': 'Wing movement',
  'react': 'Gentle response',
  'turn': 'Turn around',
  'trunk': 'Trunk sweep',
  'carryTurn': 'Turn with fruit',
  'interact': 'Reach out',
};

String _label(String id) =>
    _actions[id] ?? (id[0].toUpperCase() + id.substring(1));

void _text(
  ui.Canvas canvas,
  String text,
  double x,
  double y,
  double size,
  ui.Color color, {
  bool serif = false,
  double tracking = 0,
  double width = 970,
}) {
  final para =
      (ui.ParagraphBuilder(
              ui.ParagraphStyle(
                fontFamily: serif ? 'JinaSerif' : 'JinaSans',
                fontSize: size,
                maxLines: 1,
              ),
            )
            ..pushStyle(ui.TextStyle(color: color, letterSpacing: tracking))
            ..addText(text))
          .build()
        ..layout(ui.ParagraphConstraints(width: width));
  if (para.didExceedMaxLines) throw StateError('Overflow in caption $text');
  canvas.drawParagraph(para, ui.Offset(x, y));
  para.dispose();
}

ui.Picture _plate(ReviewSequence take, ui.Image wood) {
  final actor = take.actor;
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder);
  canvas.drawColor(_paper, ui.BlendMode.src);
  final tint = ui.Gradient.radial(const ui.Offset(516, 412), 719, const [
    ui.Color(0xfffffcf3),
    ui.Color(0xffeee6d3),
  ]);
  canvas.drawRect(
    const ui.Rect.fromLTWH(0, 0, 1080, 1080),
    ui.Paint()..shader = tint,
  );
  tint.dispose();
  canvas.drawRect(
    const ui.Rect.fromLTWH(1080, 0, 840, 1080),
    ui.Paint()..color = _ink,
  );
  _text(canvas, 'JINA TRAILS', 66, 49, 24, _muted, tracking: 3.8);
  _text(canvas, reviewNames[actor.animal.index], 60, 89, 67, _ink, serif: true);
  _text(canvas, 'CLOSE-UP', 845, 58, 20, _muted, tracking: 3.0);
  canvas.drawRect(
    const ui.Rect.fromLTWH(66, 932, 948, 2),
    ui.Paint()..color = const ui.Color(0x36143d36),
  );
  _text(canvas, 'ON THE TRAIL', 1124, 66, 24, _honey, tracking: 3.6);
  _text(canvas, 'Gameplay scale', 1122, 107, 38, _paper, serif: true);
  canvas.drawImageRect(
    wood,
    ui.Rect.fromLTWH(0, 0, wood.width.toDouble(), wood.height.toDouble()),
    const ui.Rect.fromLTWH(1124, 189, 752, 423),
    ui.Paint()..filterQuality = ui.FilterQuality.medium,
  );
  _text(
    canvas,
    'Minku at 96 dp   /   relative character scale',
    1124,
    635,
    24,
    const ui.Color(0xffc1d3c5),
  );
  _text(canvas, 'DIRECTION', 1124, 754, 18, _honey, tracking: 2.8);
  _text(canvas, 'POSTURE', 1365, 754, 18, _honey, tracking: 2.8);
  _text(canvas, 'DURATION', 1669, 754, 18, _honey, tracking: 2.8);
  canvas.drawRect(
    const ui.Rect.fromLTWH(1124, 932, 752, 2),
    ui.Paint()..color = const ui.Color(0x4dcedbd5),
  );
  _text(
    canvas,
    'BALNADU   /   CONFIDENTIAL',
    1124,
    978,
    22,
    _paper,
    tracking: 2.5,
  );
  _text(canvas, '60 fps', 1787, 978, 22, _honey);
  return recorder.endRecording();
}

ui.Picture _frame(ReviewSequence take, ui.Picture plate) {
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder);
  final actor = take.actor;
  final id = actor.animal;
  final closeHeight = [556.0, 573.0, 530.0, 487.0, 471.0][id.index];
  canvas.drawPicture(plate);
  canvas.save();
  canvas.clipRect(const ui.Rect.fromLTWH(0, 0, 1080, 932));
  canvas.translate(id == TrailAnimal.gajju ? 525 : 532, 854);
  canvas.scale(closeHeight / actor.height);
  canvas.translate(-actor.x, -actor.y);
  take.backdrop(canvas);
  actor.renderTree(canvas);
  canvas.restore();

  canvas.save();
  canvas.clipRect(const ui.Rect.fromLTWH(1124, 189, 752, 423));
  final left = [-114.0, 0.0, -38.0, 0.0, -24.0][id.index];
  canvas.translate(1500 + left, 525);
  take.backdrop(canvas);
  actor.renderTree(canvas);
  canvas.restore();

  final key = actor.motion.name;
  final step = (take.index + 1).toString().padLeft(2, '0');
  _text(canvas, '$step   /   ${take.shots.length}', 68, 977, 25, _muted);
  _text(canvas, _label(key), 248, 962, 43, _ink, serif: true, width: 756);
  final state = actor.posture == TrailPosture.carrying
      ? 'Carrying'
      : actor.posture == TrailPosture.perched
      ? 'Perched'
      : actor.holdingSupport
      ? 'Braced'
      : actor.contactMask == 0
      ? 'Airborne'
      : 'Grounded';
  _text(
    canvas,
    actor.facing == TrailFacing.right ? 'Right' : 'Left',
    1124,
    791,
    30,
    _paper,
  );
  _text(canvas, state, 1365, 791, 30, _paper);
  _text(
    canvas,
    '${actor.duration.toStringAsFixed(2)} s',
    1669,
    791,
    30,
    _paper,
  );
  canvas.drawRect(
    const ui.Rect.fromLTWH(1124, 878, 752, 5),
    ui.Paint()..color = const ui.Color(0xff356259),
  );
  canvas.drawRect(
    ui.Rect.fromLTWH(1124, 878, 752 * actor.progress, 5),
    ui.Paint()..color = _honey,
  );
  return recorder.endRecording();
}

Future<void> _record(
  ReviewSequence take,
  ui.Image wood,
  String dir,
  String encoder,
  int preview,
) async {
  final actor = take.actor;
  final base = '$dir/${actor.animal.name}';
  final frames = preview == 0
      ? take.frameCount(_hz)
      : math.min(preview * _hz, take.frameCount(_hz));
  final ffmpeg = await Process.start(encoder, [
    '-hide_banner',
    '-loglevel',
    'error',
    '-y',
    '-f',
    'rawvideo',
    '-pixel_format',
    'rgba',
    '-video_size',
    '${_width}x$_height',
    '-framerate',
    '$_hz',
    '-i',
    'pipe:0',
    '-an',
    '-c:v',
    'libx264',
    '-threads',
    '4',
    '-crf',
    '16',
    '-preset',
    'veryfast',
    '-pix_fmt',
    'yuv420p',
    '-movflags',
    '+faststart',
    '-metadata',
    'title=Jina Trails / BALNADU CONFIDENTIAL',
    '$base.mp4',
  ]);
  final errors = ffmpeg.stderr.transform(utf8.decoder).join();
  final stdout = ffmpeg.stdout.drain<void>();
  final plate = _plate(take, wood);
  take.start();
  final log = <Object>[];
  var lastIndex = -1;
  try {
    for (var i = 0; i < frames; i++) {
      if (take.index != lastIndex) {
        lastIndex = take.index;
        log.add({
          'frame': i,
          't': i / _hz,
          'action': actor.motion.name,
          'label': _label(actor.motion.name),
          'seconds': actor.duration,
          'x': actor.x,
          'y': actor.y,
          'facing': actor.facing.name,
        });
      }
      final picture = _frame(take, plate);
      final image = await picture.toImage(_width, _height);
      picture.dispose();
      final raw = (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!;
      image.dispose();
      ffmpeg.stdin.add(Uint8List.sublistView(raw));
      await ffmpeg.stdin.flush();
      actor.update(1 / _hz);
    }
  } finally {
    plate.dispose();
    await ffmpeg.stdin.close();
    await stdout;
    expect(await ffmpeg.exitCode, 0, reason: await errors);
  }
  if (preview == 0) {
    expect(take.finished, isTrue);
    expect(log.length, take.shots.length);
  }
  await File('$base.json').writeAsString(
    jsonEncode({
      'actor': actor.animal.name,
      'fps': _hz,
      'frames': frames,
      'seconds': frames / _hz,
      'shots': log,
      'signals': take.signals,
    }),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const output = String.fromEnvironment('JINA_MOVIES');
  const encoder = String.fromEnvironment('JINA_FFMPEG');
  const background = String.fromEnvironment('JINA_BACKGROUND');
  const ids = String.fromEnvironment('JINA_ACTORS');
  const preview = int.fromEnvironment('JINA_PREVIEW');
  test(
    'Record each motion at two camera scales with the same playback cursor',
    () async {
      await Directory(output).create(recursive: true);
      for (final (face, asset) in [
        ('JinaSerif', 'Lora-SemiBold'),
        ('JinaSans', 'AtkinsonHyperlegible-Bold'),
      ]) {
        final family = FontLoader(face)
          ..addFont(rootBundle.load('assets/fonts/$asset.ttf'));
        await family.load();
      }
      final codec = await ui.instantiateImageCodec(
        await File(background).readAsBytes(),
      );
      final wood = (await codec.getNextFrame()).image;
      codec.dispose();
      addTearDown(wood.dispose);
      final library = CharacterLibrary();
      addTearDown(library.close);
      final items = await TrailItems.load();
      addTearDown(items.dispose);
      for (final id in TrailAnimal.values) {
        if (ids.isNotEmpty && !ids.split(',').contains(id.name)) continue;
        final actor = await TrailCharacter.load(library, id);
        final take = ReviewSequence(actor, items);
        try {
          await _record(take, wood, output, encoder, preview);
        } finally {
          take.dispose();
        }
        expect(library.residentCount, 0);
      }
    },
    skip: output.isEmpty,
    timeout: const Timeout(Duration(hours: 2)),
  );
}
