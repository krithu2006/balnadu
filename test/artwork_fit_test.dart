import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jain_stories_app/data/sample_stories.dart';
import 'package:jain_stories_app/data/story_artwork_dimensions.dart';
import 'package:jain_stories_app/widgets/comic_panel_view.dart';
import 'package:jain_stories_app/widgets/home_story_cards.dart';

import '../tool/home_all_stories_spring_review_test.dart' show waitAssets;

FittedSizes paintedSizes(RenderImage render) {
  final image = render.image!;
  final source = Size(image.width.toDouble(), image.height.toDouble());
  final fitted = applyBoxFit(render.fit!, source, render.size);
  expect(fitted.source, source);
  return fitted;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('bundled story artwork dimensions are current', () async {
    final paths = Directory('assets/stories')
        .listSync(recursive: true)
        .whereType<File>()
        .map((file) => file.path.replaceAll(r'\', '/'))
        .where(
          (path) => RegExp(
            r'\.(jpg|jpeg|png|webp|gif|bmp)$',
            caseSensitive: false,
          ).hasMatch(path),
        )
        .toSet();
    expect(storyArtworkDimensions.keys.toSet(), paths);
    final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
    expect(manifest.listAssets(), containsAll(paths));
    for (final path in paths) {
      final buffer = await ui.ImmutableBuffer.fromFilePath(path);
      try {
        final descriptor = await ui.ImageDescriptor.encoded(buffer);
        try {
          expect(
            (descriptor.width, descriptor.height),
            storyArtworkDimensions[path],
            reason: path,
          );
        } finally {
          descriptor.dispose();
        }
      } finally {
        buffer.dispose();
      }
    }
  });

  testWidgets('quiz panel preserves the decoded page proportions', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Center(
          child: SizedBox(
            width: 320,
            child: ComicPanelView(
              asset: 'assets/stories/bhaktamara_stotra/comic/02.jpg',
              region: Rect.fromLTRB(0, .495, 1, 1),
              semanticLabel: 'Quiz scene',
            ),
          ),
        ),
      ),
    );
    await waitAssets(tester);
    final finder = find.byType(RawImage);
    final render = tester.renderObject<RenderImage>(finder);
    expect(render.fit, BoxFit.contain);
    final painted = paintedSizes(render).destination;
    expect(painted.width, closeTo(render.size.width, .01));
    expect(painted.height, closeTo(render.size.height, .01));
  });

  testWidgets('Explore fits square, portrait and landscape cover artwork', (
    tester,
  ) async {
    for (final id in ['bahubali', 'shravanabelagola', 'bhaktamara_stotra']) {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 320,
                child: HomeLandscapeStoryCard(
                  key: ValueKey(id),
                  story: storyForId(id),
                  started: false,
                  onTap: () {},
                ),
              ),
            ),
          ),
        ),
      );
      final raw = find.descendant(
        of: find.byKey(ValueKey('story_thumbnail_$id')),
        matching: find.byType(RawImage),
      );
      final before = tester.getSize(raw);
      await waitAssets(tester);
      final render = tester.renderObject<RenderImage>(raw);
      final painted = paintedSizes(render).destination;
      expect(render.size, before, reason: id);
      expect(painted.width, closeTo(before.width, .5), reason: id);
      expect(painted.height, closeTo(before.height, .5), reason: id);
    }
  });
}
