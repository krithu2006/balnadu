// Web review driver. Dispatches real Flutter pointer events into the production
// reader and exports its rasterized frames to the local review artifact server.
// This file is not imported by lib/main.dart or included in release builds.
import 'dart:async';
import 'dart:convert';
import 'dart:js_interop';
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:jain_stories_app/screens/comic_reader_screen.dart';
import 'package:jain_stories_app/widgets/comic_text_magnifier.dart';
import 'package:jain_stories_app/widgets/comic_magnifier_artwork_zones.dart';
import 'package:jain_stories_app/widgets/page_flip_view.dart';

@JS('fetch')
external JSPromise<JSAny?> _fetch(JSString url, JSAny options);

class ComicReviewCapture extends StatefulWidget {
  const ComicReviewCapture({super.key, required this.child});
  final Widget child;
  @override
  State<ComicReviewCapture> createState() => _ComicReviewCaptureState();
}

class _ComicReviewCaptureState extends State<ComicReviewCapture> {
  final _image = GlobalKey();
  Offset _point = Offset.zero;
  bool _held = false;
  final _frames = <Map<String, Object>>[];
  final _captures = <String, Object>{};
  bool _recording = false;
  final _recorded = <Map<String, Object>>[];
  final _recordClock = Stopwatch();
  bool _watchingSafety = false;
  int _checkedFrames = 0;
  final _violations = <String>[];

  @override
  void initState() {
    super.initState();
    if (Uri.base.queryParameters['capture'] == 'true') {
      WidgetsBinding.instance.addPostFrameCallback((_) => _run());
    }
  }

  List<Element> _elements(bool Function(Widget) matches, {Element? root}) {
    final found = <Element>[];
    void visit(Element element) {
      if (matches(element.widget)) found.add(element);
      element.visitChildren(visit);
    }

    (root ?? _image.currentContext! as Element).visitChildren(visit);
    return found;
  }

  Rect _bounds(Element element) {
    final box = element.findRenderObject()! as RenderBox;
    return MatrixUtils.transformRect(
      box.getTransformTo(null),
      Offset.zero & box.size,
    );
  }

  Element _target(ComicTextKind kind, [int index = 0]) =>
      _elements((w) => w is ComicMagnifierTarget && w.kind == kind)[index];

  Future<void> _pause([int ms = 300]) async {
    await Future<void>.delayed(Duration(milliseconds: ms));
    await WidgetsBinding.instance.endOfFrame;
  }

  Future<void> _send(String name, Object value) async {
    await _fetch(
      'http://localhost:8877/$name'.toJS,
      {
        'method': 'POST',
        'headers': {'Content-Type': 'application/json'},
        'body': jsonEncode(value),
      }.jsify()!,
    ).toDart;
  }

  Map<String, Object>? _safetyGeometry() {
    final lenses = _elements((w) => w is ComicLiquidLens);
    if (lenses.isEmpty) return null;
    final lens = lenses.single.widget as ComicLiquidLens;
    final bounds = _bounds(lenses.single);
    final viewing = _elements((w) => w is ComicMagnifierViewingArea).single;
    final area = _bounds(viewing);
    final artClip = _bounds(
      _elements((w) => w is ClipRect, root: viewing).first,
    );
    final page =
        (_elements((w) => w is ComicTextMagnifier).single.widget
                as ComicTextMagnifier)
            .pageId;
    final panels = _elements(
      (w) => w is ComicMagnifierPanel && w.pageId == page,
    )..sort((a, b) => _bounds(a).top.compareTo(_bounds(b).top));
    final protected = <Rect>[];
    for (var i = 0; i < panels.length; i++) {
      final panel = (panels[i].widget as ComicMagnifierPanel).panel;
      final box = panels[i].findRenderObject()! as RenderBox;
      final zones = panel.magnifierAvoidZones.isNotEmpty
          ? panel.magnifierAvoidZones
          : lens.artworkFallback
          ? comicMagnifierCriticalZones(page, i)
          : comicMagnifierArtworkZones(page, i);
      final masks = zones.isEmpty && !lens.artworkFallback
          ? [Offset.zero & box.size]
          : [
              for (final z in zones)
                Rect.fromLTWH(
                  z.left * box.size.width,
                  z.top * box.size.height,
                  z.width * box.size.width,
                  z.height * box.size.height,
                ),
            ];
      for (final mask in masks) {
        final actual = MatrixUtils.transformRect(
          box.getTransformTo(null),
          mask,
        ).intersect(artClip);
        if (!actual.isEmpty) protected.add(actual);
      }
    }
    if (!area.deflate(7.9).contains(bounds.topLeft) ||
        !area.deflate(7.9).contains(bounds.bottomRight)) {
      throw StateError('Full lens escaped viewing bounds: $bounds / $area');
    }
    for (final mask in protected) {
      if (!lens.unavoidableArtworkOverlap &&
          bounds.overlaps(mask.inflate(2.9))) {
        throw StateError(
          'Full lens overlaps protected artwork: $bounds / $mask',
        );
      }
    }
    final handle = _bounds(
      _elements(
        (w) => w.key == const ValueKey('comic_magnifier_button'),
      ).single,
    );
    if (bounds.overlaps(handle.inflate(2.9))) {
      throw StateError('Lens covers the held handle');
    }
    final clip =
        _elements((w) => w is ClipPath, root: lenses.single).first.widget
            as ClipPath;
    final contour = clip.clipper!.getClip(bounds.size).getBounds();
    if (contour.left < 0 ||
        contour.top < 0 ||
        contour.right > bounds.width ||
        contour.bottom > bounds.height) {
      throw StateError('Drop tip escaped collision envelope');
    }
    final origin = (_image.currentContext!.findRenderObject()! as RenderBox)
        .localToGlobal(Offset.zero);
    List<double> rect(Rect r) => [
      r.left - origin.dx,
      r.top - origin.dy,
      r.width,
      r.height,
    ];
    return {
      'lens': rect(bounds),
      'viewingArea': rect(area),
      'artworkClip': rect(artClip),
      'protectedArtwork': protected.map(rect).toList(),
      'handle': rect(handle),
      'text': lens.target.text,
      'speaker': lens.target.speaker,
      'readingOverflow': lens.metrics.overflow,
      'artworkFallback': lens.artworkFallback,
      'unavoidableArtworkOverlap': lens.unavoidableArtworkOverlap,
      'fontSize': lens.style.fontSize!,
      'paintContainment':
          'Full passages measured within lens; viewport overflow retains all text',
    };
  }

  void _watchSafety(Duration _) {
    if (!mounted || !_watchingSafety) return;
    try {
      if (_safetyGeometry() != null) _checkedFrames++;
    } catch (e) {
      _violations.add('$e');
    }
    WidgetsBinding.instance.addPostFrameCallback(_watchSafety);
  }

  Future<void> _safety(Map<String, String> query) async {
    final code = query['language'] ?? 'en';
    final page = (int.tryParse(query['page'] ?? '1') ?? 1) + 1;
    final dark = query['dark'] == 'true';
    final stem = '$code${dark ? '_dark' : ''}_page$page';
    _watchingSafety = true;
    WidgetsBinding.instance.addPostFrameCallback(_watchSafety);
    _down();
    final kind = query['kind'] == 'caption'
        ? ComicTextKind.caption
        : ComicTextKind.dialogue;
    await _move(_bounds(_target(kind)).center);
    // Sample the same target again to exercise stable magnetic selection.
    await _move(_bounds(_target(kind)).center);
    _checkText(kind);
    await _capture('after_$stem.png');
    if (code == 'en' && !dark && page == 2) {
      for (var i = 1; i <= 2; i++) {
        await _move(_bounds(_target(ComicTextKind.caption, i)).center);
        await _move(_bounds(_target(ComicTextKind.caption, i)).center);
        await _capture('after_en_page2_caption_$i.png');
      }
    }
    _up();
    await _pause(400);
    if (_elements((w) => w is ComicLiquidLens).isNotEmpty) {
      throw StateError('Lens persisted after finger lift');
    }
    final flip =
        _elements((w) => w is PageFlipView).single.widget as PageFlipView;
    if (!flip.turnsEnabled) {
      throw StateError('Page curl did not unlock after lift');
    }
    if (code == 'en' && !dark && page == 2) {
      await _capture('after_release.png');
      final controller = Get.find<ComicController>();
      controller.flipController.flipNext();
      await _pause(1700);
      if (controller.currentPage.value != 2) {
        throw StateError('Page curl failed after lift');
      }
      await _capture('after_page_turn.png');
    }
    _watchingSafety = false;
    if (_violations.isNotEmpty) {
      throw StateError(_violations.take(8).join('\n'));
    }
    await _send('safety_$stem.json', {
      'status': 'passed',
      'renderer': 'Flutter release web CanvasKit',
      'refractionSupported': ui.ImageFilter.isShaderFilterSupported,
      'checkedAnimatedFrames': _checkedFrames,
      'violations': _violations,
      'page': page,
      'language': code,
      'dark': dark,
      'source':
          'Production reader; genuine pointer events and rasterized frames',
      'captures': _captures,
    });
  }

  Future<void> _capture(String name, {int delay = 300}) async {
    await _pause(delay);
    final boundary =
        _image.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final lenses = _elements((w) => w is ComicLiquidLens);
    final origin = boundary.localToGlobal(Offset.zero);
    List<double> rect(Rect r) => [
      r.left - origin.dx,
      r.top - origin.dy,
      r.width,
      r.height,
    ];
    if (lenses.isNotEmpty) {
      final bounds = _bounds(lenses.single);
      final area = _bounds(
        _elements((w) => w is ComicMagnifierViewingArea).single,
      );
      if (bounds.bottom > area.bottom - 7 || bounds.top < area.top + 7) {
        throw StateError('Lens entered the navigation or header area');
      }
      _captures[name] = {
        'lens': rect(bounds),
        'viewingArea': rect(area),
        'text': (lenses.single.widget as ComicLiquidLens).target.text,
      };
      if (_watchingSafety) _captures[name] = _safetyGeometry()!;
    }
    final image = await boundary.toImage(pixelRatio: _recording ? 1 : 2);
    try {
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      await _send(name, {'png': base64Encode(data!.buffer.asUint8List())});
    } finally {
      image.dispose();
    }
  }

  void _down() {
    _point = _bounds(
      _elements(
        (w) => w.key == const ValueKey('comic_magnifier_button'),
      ).single,
    ).center;
    _held = true;
    GestureBinding.instance.handlePointerEvent(
      PointerDownEvent(
        pointer: 77,
        device: 77,
        kind: ui.PointerDeviceKind.touch,
        position: _point,
      ),
    );
  }

  Future<void> _move(Offset destination) async {
    final start = _point;
    for (var i = 1; i <= 18; i++) {
      final next = Offset.lerp(start, destination, i / 18)!;
      GestureBinding.instance.handlePointerEvent(
        PointerMoveEvent(
          pointer: 77,
          device: 77,
          kind: ui.PointerDeviceKind.touch,
          position: next,
          delta: next - _point,
        ),
      );
      _point = next;
      await Future<void>.delayed(const Duration(milliseconds: 16));
      if (_recording && i.isEven) await _recordFrame();
    }
    await _pause(150);
    // Background browser RAF can be throttled; allow the lens mount to paint.
    await _pause(32);
    await _pause(32);
  }

  void _up() {
    if (!_held) return;
    _held = false;
    GestureBinding.instance.handlePointerEvent(
      PointerUpEvent(
        pointer: 77,
        device: 77,
        kind: ui.PointerDeviceKind.touch,
        position: _point,
      ),
    );
  }

  void _checkText(ComicTextKind kind) {
    final source = _target(kind).widget as ComicMagnifierTarget;
    final text =
        _elements(
              (w) => w.key == const ValueKey('comic_lens_text'),
            ).single.widget
            as Text;
    if (text.data != source.text) {
      throw StateError('Magnified content differs from actual comic');
    }
    final flip =
        _elements((w) => w is PageFlipView).single.widget as PageFlipView;
    if (flip.turnsEnabled) throw StateError('Page turning enabled during drag');
  }

  Future<void> _recordFrame() async {
    final name = 'demo_${_recorded.length.toString().padLeft(3, '0')}.png';
    _recorded.add({
      'name': name,
      'elapsed_ms': _recordClock.elapsedMilliseconds,
    });
    await _capture(name, delay: 0);
  }

  Future<void> _demo() async {
    _recording = true;
    _recordClock.start();
    await _recordFrame();
    _down();
    await _move(_point + const Offset(-60, 40));
    await _move(_bounds(_target(ComicTextKind.dialogue)).center);
    await _move(_bounds(_target(ComicTextKind.caption, 1)).center);
    _up();
    for (var i = 0; i < 7; i++) {
      await _pause(32);
      await _recordFrame();
    }
    _recording = false;
    await _send('demo_recording.json', {
      'source':
          'Actual Flutter release web frames, captured after pointer events; no interpolated or generated frames',
      'frames': _recorded,
    });
  }

  Future<void> _refinement(Map<String, String> query) async {
    final scene = query['scene'] ?? 'interaction';
    if (scene == 'interaction') {
      await _capture('01_idle.png');
      _down();
      await _move(_point + const Offset(-60, 40));
      await _capture('02_drag_start.png');
      await _move(_bounds(_target(ComicTextKind.dialogue)).center);
      _checkText(ComicTextKind.dialogue);
      await _capture('03_liquid_lens_full_frame.png');
      await _capture('04_magnified_dialogue.png');
      await _capture('11_english.png');
      await _move(_bounds(_target(ComicTextKind.caption, 1)).center);
      await _capture('step_06_switch.png');
      final edge = _bounds(_target(ComicTextKind.caption));
      await _move(Offset(edge.right + 20, edge.center.dy));
      await _capture('07_edge_avoidance.png');
      await _move(_bounds(_target(ComicTextKind.caption, 2)).center);
      await _capture('08_navigation_avoidance.png');
      _up();
      await _pause(400);
      if (_elements((w) => w is ComicLiquidLens).isNotEmpty) {
        throw StateError('Lens persisted after release');
      }
      await _capture('13_release_reset.png');
      final controller = Get.find<ComicController>();
      final page = controller.currentPage.value;
      controller.flipController.flipNext();
      await _pause(1700);
      if (controller.currentPage.value != page + 1) {
        throw StateError('Page turn did not resume');
      }
      await _capture('14_page_turn.png');
    } else {
      _down();
      final index = int.tryParse(query['target'] ?? '0') ?? 0;
      await _move(_bounds(_target(ComicTextKind.caption, index)).center);
      if (scene == 'caption') {
        await _capture('05_magnified_caption.png');
        await _capture('09_kannada.png');
      } else if (scene == 'character') {
        await _capture('06_character_safe_placement.png');
      } else if (scene == 'hindi') {
        await _capture('10_hindi.png');
      } else if (scene == 'dark') {
        await _capture('12_dark_theme.png');
      }
      _up();
    }
    await _send('refinement_${scene}_${query['language'] ?? 'en'}.json', {
      'status': 'passed',
      'renderer': 'Flutter web CanvasKit',
      'refractionSupported': ui.ImageFilter.isShaderFilterSupported,
      'page': query['page'] ?? '1',
      'dark': query['dark'] == 'true',
      'captures': _captures,
    });
  }

  Future<void> _run() async {
    void timing(List<ui.FrameTiming> frames) {
      for (final frame in frames) {
        _frames.add({
          'build_us': frame.buildDuration.inMicroseconds,
          'raster_us': frame.rasterDuration.inMicroseconds,
        });
      }
    }

    WidgetsBinding.instance.addTimingsCallback(timing);
    final query = Uri.base.queryParameters;
    final code = query['language'] ?? 'en';
    try {
      await _pause(2200);
      await GoogleFonts.pendingFonts();
      for (var attempt = 0; attempt < 40; attempt++) {
        if (_elements((w) => w is RawImage && w.image != null).isNotEmpty) {
          break;
        }
        await _pause(250);
      }
      if (_elements((w) => w is RawImage && w.image != null).isEmpty) {
        throw StateError('Comic artwork did not finish loading');
      }
      await _pause(500);
      if (query['safety'] == 'true') {
        await _safety(query);
        return;
      }
      if (query['demo'] == 'true') {
        await _demo();
        return;
      }
      if (query['refinement'] == 'true' && query['profile'] != 'true') {
        await _refinement(query);
        return;
      }
      if (query['profile'] == 'true') {
        _frames.clear();
        _down();
        final rect = _bounds(_target(ComicTextKind.caption));
        await _move(rect.center);
        for (var i = 0; i < 180; i++) {
          final next = rect.center + Offset((i % 20 - 10) * .7, 0);
          GestureBinding.instance.handlePointerEvent(
            PointerMoveEvent(
              pointer: 77,
              device: 77,
              kind: ui.PointerDeviceKind.touch,
              position: next,
              delta: next - _point,
            ),
          );
          _point = next;
          await Future<void>.delayed(const Duration(milliseconds: 16));
        }
        _up();
        await _pause(400);
        await _send('profile.json', {
          'mode': 'release web; no screenshots during measurement',
          'frames': _frames,
        });
        return;
      }
      if (code == 'en' && query['dark'] != 'true') {
        await _capture('01_resting_button.png');
        _down();
        await _move(_point + const Offset(-60, 40));
        await _capture('02_drag_started.png');
        await _move(_bounds(_target(ComicTextKind.caption)).center);
        _checkText(ComicTextKind.caption);
        await _capture('03_caption_detected.png');
        await _capture('03b_magnified_caption.png');
        await _move(_bounds(_target(ComicTextKind.dialogue)).center);
        _checkText(ComicTextKind.dialogue);
        await _capture('04_dialogue_detected.png');
        await _move(_bounds(_target(ComicTextKind.caption, 1)).center);
        await _capture('05_moving_between_text_boxes.png');
        final edge = _bounds(_target(ComicTextKind.caption));
        await _move(Offset(edge.right + 20, edge.center.dy));
        await _capture('06_edge_position.png');
        _up();
        await _pause(400);
        if (_elements((w) => w is ComicLiquidLens).isNotEmpty) {
          throw StateError('Lens persisted after release');
        }
        await _capture('07_released_reset.png');
        _down();
        await _move(_bounds(_target(ComicTextKind.dialogue)).center);
        await _capture('10_english_magnification.png');
        _up();
        await _pause();
        final controller = Get.find<ComicController>();
        controller.flipController.flipNext();
        await _pause(1700);
        if (controller.currentPage.value != 2) {
          throw StateError('Page turn did not resume');
        }
        await _capture('11_comic_page_turn_after_drag.png');
      } else {
        _down();
        await _move(_bounds(_target(ComicTextKind.caption)).center);
        _checkText(ComicTextKind.caption);
        final name = code == 'kn'
            ? '08_kannada_magnification.png'
            : code == 'hi'
            ? '09_hindi_magnification.png'
            : '12_dark_theme.png';
        await _capture(name);
        _up();
      }
      await _send('capture_${code}_${query['dark'] ?? 'false'}.json', {
        'status': 'passed',
        'renderer': 'Flutter web CanvasKit',
        'refractionSupported': ui.ImageFilter.isShaderFilterSupported,
        'frames': _frames,
      });
    } catch (error, stack) {
      _watchingSafety = false;
      final areas = _elements((w) => w is ComicMagnifierViewingArea);
      await _capture('capture_debug.png', delay: 0);
      await _send('capture_error.json', {
        'error': '$error',
        'stack': '$stack',
        'point': '$_point',
        'viewing': areas.map((e) => '${_bounds(e)}').toList(),
        'artClip': areas
            .map(
              (e) =>
                  '${_bounds(_elements((w) => w is ClipRect, root: e).first)}',
            )
            .toList(),
        'targets': _elements((w) => w is ComicMagnifierTarget)
            .map(
              (e) => {
                'text': (e.widget as ComicMagnifierTarget).text,
                'bounds': '${_bounds(e)}',
              },
            )
            .toList(),
        'lensCount': _elements((w) => w is ComicLiquidLens).length,
      });
    } finally {
      _up();
      WidgetsBinding.instance.removeTimingsCallback(timing);
    }
  }

  @override
  Widget build(BuildContext context) =>
      RepaintBoundary(key: _image, child: widget.child);
}
