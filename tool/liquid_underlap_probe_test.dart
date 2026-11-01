// Read-only composition experiment; imports production glass, changes no app.
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jain_stories_app/widgets/glass.dart';

const _ground = Color(0xff104050);
const _rowA = Color(0xffd02020);
const _rowB = Color(0xff20d020);
const _headerClearance = 78.0;
final _results = <String, Object?>{};

class _ZeroLayoutObstruction extends LeafRenderObjectWidget {
  const _ZeroLayoutObstruction();

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderZeroLayoutObstruction();
}

class _RenderZeroLayoutObstruction extends RenderSliver {
  @override
  void performLayout() {
    geometry = SliverGeometry(
      scrollExtent: 0,
      paintExtent: math.min(_headerClearance, constraints.remainingPaintExtent),
      layoutExtent: 0,
      maxPaintExtent: _headerClearance,
      maxScrollObstructionExtent: _headerClearance,
      hitTestExtent: 0,
    );
  }
}

class _PinnedClearance extends SliverPersistentHeaderDelegate {
  @override
  double get minExtent => _headerClearance;
  @override
  double get maxExtent => _headerClearance;
  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) => const SizedBox.expand();
  @override
  bool shouldRebuild(_PinnedClearance oldDelegate) => false;
}

void main() {
  tearDownAll(() {
    final output = File('.codex-review/liquid_top_headers/underlap_probe.json');
    output.parent.createSync(recursive: true);
    output.writeAsStringSync(
      const JsonEncoder.withIndent('  ').convert(_results),
    );
  });
  for (final mode in [
    'padded_unclipped',
    'pinned_sliver',
    'zero_layout_obstruction',
  ]) {
    testWidgets('$mode underlap and ensureVisible pixel proof', (tester) async {
      tester.view.physicalSize = const Size(390, 600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final controller = ScrollController();
      addTearDown(controller.dispose);
      final boundaryKey = GlobalKey();
      final target = GlobalKey();
      final rows = [
        for (var index = 0; index < 20; index++)
          SizedBox(
            key: index == 8 ? target : ValueKey('row_$index'),
            height: 80,
            child: ColoredBox(color: index.isEven ? _rowA : _rowB),
          ),
      ];
      final list = mode == 'padded_unclipped'
          ? Padding(
              padding: const EdgeInsets.only(top: _headerClearance),
              child: ClipRect(
                clipBehavior: Clip.none,
                child: ListView(
                  controller: controller,
                  clipBehavior: Clip.none,
                  padding: EdgeInsets.zero,
                  children: rows,
                ),
              ),
            )
          : CustomScrollView(
              controller: controller,
              clipBehavior: Clip.none,
              slivers: [
                if (mode == 'pinned_sliver')
                  SliverPersistentHeader(
                    pinned: true,
                    delegate: _PinnedClearance(),
                  )
                else
                  const _ZeroLayoutObstruction(),
                SliverList.list(children: rows),
              ],
            );
      await tester.pumpWidget(
        MaterialApp(
          home: RepaintBoundary(
            key: boundaryKey,
            child: Scaffold(
              backgroundColor: _ground,
              body: ClipRect(
                child: Stack(
                  children: [
                    Positioned.fill(child: list),
                    const Positioned(
                      left: 16,
                      top: 12,
                      child: GlassSurface(
                        blurSigma: 16,
                        fill: Color(0x18ffffff),
                        borderRadius: BorderRadius.all(Radius.circular(24)),
                        boxShadow: [],
                        child: SizedBox(width: 48, height: 48),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final frames = <Map<String, Object?>>[];
      final render =
          boundaryKey.currentContext!.findRenderObject()!
              as RenderRepaintBoundary;
      for (final offset in [
        0.0,
        20.0,
        50.0,
        79.0,
        80.0,
        100.0,
        150.0,
        159.0,
        160.0,
        700.0,
        controller.position.maxScrollExtent,
      ]) {
        controller.jumpTo(offset);
        await tester.pump();
        final pixels = (await tester.runAsync(() async {
          final image = await render.toImage();
          final bytes = await image.toByteData(
            format: ui.ImageByteFormat.rawRgba,
          );
          final data = bytes!.buffer.asUint8List();
          List<int> sample(int x, int y) {
            final i = (y * image.width + x) * 4;
            return data.sublist(i, i + 4);
          }

          final result = {
            'outside_lens': sample(300, 40),
            'inside_lens': sample(40, 40),
          };
          image.dispose();
          return result;
        }))!;
        frames.add({'scroll': offset, ...pixels});
      }
      controller.jumpTo(500);
      await tester.pump();
      expect(target.currentContext, isNotNull);
      await Scrollable.ensureVisible(target.currentContext!, alignment: 0);
      await tester.pumpAndSettle();
      final targetRect = tester.getRect(find.byKey(target));
      final viewport = tester.getRect(find.byType(Viewport));
      _results[mode] = {
        'samples': frames,
        'target_top_after_ensure_visible': targetRect.top,
        'actual_viewport_top': viewport.top,
        'reveal_clears_header': targetRect.top >= _headerClearance - .1,
      };
      debugPrint('$mode: ${jsonEncode(_results[mode])}');
      expect(targetRect.top, greaterThanOrEqualTo(_headerClearance - .1));
      expect(tester.takeException(), isNull);
    });
  }
}
