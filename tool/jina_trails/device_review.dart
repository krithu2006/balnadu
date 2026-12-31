// Profile/debug target only. There is no import from the application shell.
import 'dart:convert';
import 'dart:ui' as ui;

import 'package:flame/components.dart' show PositionComponent, Vector2;
import 'package:flame/game.dart' show FlameGame, GameWidget;
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:jain_stories_app/features/jina_trails/characters/characters.dart';

import 'review_sequence.dart';

void main() {
  if (kReleaseMode || !const bool.fromEnvironment('JINA_REVIEW')) {
    throw UnsupportedError('Requires the explicit internal review target');
  }
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    Directionality(
      textDirection: TextDirection.ltr,
      child: GameWidget(game: _DeviceReview()),
    ),
  );
}

void _event(Map<String, Object> record) {
  debugPrintSynchronously('JINA_MEASURE ${jsonEncode(record)}');
}

class _DeviceReview extends FlameGame {
  final _library = CharacterLibrary();
  final _lanes = <_Lane>[];
  final _samples = <ui.FrameTiming>[];
  TrailItems? _items;
  int _round = 0;
  double _elapsed = 0;

  @override
  ui.Color backgroundColor() => const ui.Color(0xff163c39);

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    final watch = Stopwatch()..start();
    final items = _items = await TrailItems.load();
    for (final animal in TrailAnimal.values) {
      final actor = await TrailCharacter.load(
        _library,
        animal,
        referenceHeight: animal == TrailAnimal.gajju ? 59 : 92,
        reducedMotion: const bool.fromEnvironment('JINA_REDUCED'),
      );
      final sequence = ReviewSequence(actor, items);
      final lane = _Lane(sequence);
      _lanes.add(lane);
      await add(lane);
    }
    _layout(size);
    _event({
      'event': 'loaded',
      'actors': _library.residentCount,
      'ms': watch.elapsedMilliseconds,
      'rgbaBytes': _library.decodedTextureBytes,
      'sampleBytes': _library.motionBytes,
      'w': size.x,
      'h': size.y,
      'profile': kProfileMode,
      'reduced': const bool.fromEnvironment('JINA_REDUCED'),
    });
    WidgetsBinding.instance.addTimingsCallback(_timings);
  }

  void _layout(Vector2 viewport) {
    final height = (viewport.y - 54) / 5;
    for (final lane in _lanes) {
      lane.size = Vector2(viewport.x, height);
      lane.position = Vector2(
        0,
        27 + height * lane.sequence.actor.animal.index,
      );
    }
  }

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    _layout(size);
  }

  @override
  void update(double dt) {
    super.update(dt);
    _elapsed += dt;
  }

  void _timings(List<ui.FrameTiming> frames) {
    if (_elapsed < 3) return;
    _samples.addAll(frames);
    if (_samples.length < 240) return;
    final span =
        (_samples.last.timestampInMicroseconds(ui.FramePhase.vsyncStart) -
            _samples.first.timestampInMicroseconds(ui.FramePhase.vsyncStart)) /
        1e6;
    List<int> distribution(int Function(ui.FrameTiming frame) metric) {
      final data = _samples.map(metric).toList()..sort();
      return [
        for (final q in [0.5, 0.9, 0.95, 0.99, 1.0])
          data[((data.length - 1) * q).round()],
      ];
    }

    _event({
      'event': 'window',
      'window': ++_round,
      'frames': _samples.length,
      'fps': ((_samples.length - 1) / span * 100).round() / 100,
      'seconds': span,
      'buildUs': distribution((f) => f.buildDuration.inMicroseconds),
      'rasterUs': distribution((f) => f.rasterDuration.inMicroseconds),
      'totalUs': distribution((f) => f.totalSpan.inMicroseconds),
      'over16667': _samples
          .where(
            (f) =>
                f.rasterDuration.inMicroseconds > 16667 ||
                f.buildDuration.inMicroseconds > 16667,
          )
          .length,
      'repeats': [for (final l in _lanes) l.sequence.repeats],
      'signals': [for (final l in _lanes) l.sequence.signalCount],
    });
    _samples.clear();
  }

  @override
  void onRemove() {
    WidgetsBinding.instance.removeTimingsCallback(_timings);
    for (final lane in _lanes) {
      lane.sequence.dispose();
    }
    _items?.dispose();
    _library.close();
    super.onRemove();
  }
}

class _Lane extends PositionComponent {
  _Lane(this.sequence);
  final ReviewSequence sequence;
  final _labels = <(String, double, ui.Color), ui.Paragraph>{};
  double? _labelWidth;
  late final _background = ui.Paint()
    ..color = ui.Color(
      sequence.actor.animal.index.isEven ? 0xfff5ecd9 : 0xffe4eddf,
    );

  void _clearLabels() {
    for (final label in _labels.values) {
      label.dispose();
    }
    _labels.clear();
  }

  @override
  void onRemove() {
    _clearLabels();
    super.onRemove();
  }

  @override
  Future<void> onLoad() async {
    await add(sequence.actor);
    sequence.start(loop: true);
  }

  void _label(
    ui.Canvas canvas,
    String text,
    double x,
    double y,
    double fontSize,
    ui.Color color,
  ) {
    if (_labelWidth != width) {
      _clearLabels();
      _labelWidth = width;
    }
    // Avoid rebuilding paragraphs while measuring the actor loop.
    final p = _labels.putIfAbsent(
      (text, fontSize, color),
      () =>
          (ui.ParagraphBuilder(ui.ParagraphStyle(fontSize: fontSize))
                ..pushStyle(
                  ui.TextStyle(color: color, fontWeight: ui.FontWeight.w600),
                )
                ..addText(text))
              .build()
            ..layout(ui.ParagraphConstraints(width: width - x)),
    );
    canvas.drawParagraph(p, ui.Offset(x, y));
  }

  @override
  void renderTree(ui.Canvas canvas) {
    canvas.save();
    canvas.translate(x, y);
    final bounds = ui.Rect.fromLTWH(0, 0, width, height);
    canvas.clipRect(bounds);
    final actor = sequence.actor;
    final index = actor.animal.index;
    canvas.drawRect(bounds, _background);
    _label(
      canvas,
      reviewNames[index],
      16,
      height * 0.37,
      17,
      const ui.Color(0xff143c39),
    );
    _label(
      canvas,
      actor.motion.name,
      16,
      height * 0.37 + 23,
      13,
      const ui.Color(0xff6d4a24),
    );
    if (index == 0) {
      _label(
        canvas,
        'BALNADU   /   CONFIDENTIAL',
        16,
        9,
        10,
        const ui.Color(0xff536d65),
      );
    }
    final shift = (actor.x * 0.26).clamp(-40.0, 36.0);
    canvas.translate(width * 0.628 + shift, height * 0.865);
    final zoom = (height / 160).clamp(0.56, 1.3);
    canvas.scale(zoom);
    canvas.translate(-actor.x, -actor.y);
    sequence.backdrop(canvas);
    actor.renderTree(canvas);
    canvas.restore();
  }
}
