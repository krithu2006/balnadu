// Opt-in captures of the production reader, using real artwork and fonts.
// flutter test tool/comic_floating_review_test.dart --dart-define=COMIC_REVIEW_PHASE=before
// Phase labels the output directory; capture "before" before editing production
// source. It never substitutes a mocked or alternative magnifier implementation.
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:jain_stories_app/screens/comic_reader_screen.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/services/progress_service.dart';
import 'package:jain_stories_app/services/theme_service.dart';
import 'package:jain_stories_app/widgets/comic_text_magnifier.dart';
import 'package:jain_stories_app/widgets/comic_magnifier_artwork_zones.dart';

import '../test/color_theme_test.dart' show initialize;

const phase = String.fromEnvironment(
  'COMIC_REVIEW_PHASE',
  defaultValue: 'after',
);
const reviewRoot = String.fromEnvironment(
  'COMIC_REVIEW_ROOT',
  defaultValue: '.codex-review/comic_floating',
);
const output = '$reviewRoot/$phase';
// Keep review tests self-contained in a clean checkout. These licensed fonts
// are shared with the auth layout fixture and never enter production assets.
const fonts = 'test/fixtures/auth_fonts';

String get materialIconsFontPath {
  // `dart.exe` is <flutter>/bin/cache/dart-sdk/bin/dart.exe in Flutter tests.
  final flutterBin = File(
    Platform.resolvedExecutable,
  ).parent.parent.parent.parent.parent;
  return '${flutterBin.path}/cache/artifacts/material_fonts/MaterialIcons-Regular.otf';
}

final evidence = <String, Object>{};

Future<void> loadFonts() async {
  GoogleFonts.config.allowRuntimeFetching = false;
  const codec = StandardMessageCodec();
  final manifest = Map<Object?, Object?>.from(
    codec.decodeMessage(await rootBundle.load('AssetManifest.bin')) as Map,
  );
  final assets = <String, ByteData>{};
  for (final family in [
    'Nunito',
    'Lora',
    'Bangers',
    'Baloo2',
    'BalooTamma2',
    'NotoSansKannada',
    'NotoSansDevanagari',
  ]) {
    final bytes = ByteData.sublistView(
      await File('$fonts/$family.ttf').readAsBytes(),
    );
    for (final weight in [
      'Regular',
      'Medium',
      'SemiBold',
      'Bold',
      'ExtraBold',
      'Black',
      'Italic',
      'SemiBoldItalic',
      'BoldItalic',
    ]) {
      final path = 'review-fonts/$family-$weight.ttf';
      assets[path] = bytes;
      manifest[path] = [
        {'asset': path},
      ];
    }
    for (final weight in [
      'regular',
      '500',
      '600',
      '700',
      '800',
      '900',
      'italic',
      '600italic',
      '700italic',
    ]) {
      await (FontLoader(
        '${family}_$weight',
      )..addFont(Future.value(bytes))).load();
    }
    await (FontLoader(family)..addFont(Future.value(bytes))).load();
  }
  await (FontLoader('MaterialIcons')..addFont(
        Future.value(
          ByteData.sublistView(await File(materialIconsFontPath).readAsBytes()),
        ),
      ))
      .load();
  assets['AssetManifest.bin'] = codec.encodeMessage(manifest)!;
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMessageHandler('flutter/assets', (message) async {
        final path = String.fromCharCodes(message!.buffer.asUint8List());
        if (assets.containsKey(path)) return assets[path];
        final bundled = File('build/unit_test_assets/$path');
        final file = bundled.existsSync() ? bundled : File(path);
        return file.existsSync()
            ? ByteData.sublistView(await file.readAsBytes())
            : null;
      });
}

Future<void> settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
  await tester.pump(const Duration(milliseconds: 400));
}

Finder target(ComicTextKind kind, [int index = 0]) => find
    .byWidgetPredicate((w) => w is ComicMagnifierTarget && w.kind == kind)
    .at(index);

Future<void> capture(
  WidgetTester tester,
  GlobalKey key,
  String name, {
  double pixelRatio = 2,
}) async {
  final boundary =
      key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  final lens = find.byType(ComicLiquidLens);
  final liquid = lens.evaluate().isEmpty
      ? null
      : tester.widget<ComicLiquidLens>(lens);
  final lensBounds = liquid == null ? null : tester.getRect(lens);
  final textBounds = liquid == null
      ? null
      : tester.getRect(find.byKey(const ValueKey('comic_lens_text')));
  final viewingBounds = tester.getRect(find.byType(ComicMagnifierViewingArea));
  final handleBounds = tester.getRect(
    find.byKey(const ValueKey('comic_magnifier_button')),
  );
  final sourceBounds = liquid?.target.bounds.shift(
    tester.getTopLeft(find.byType(ComicTextMagnifier)),
  );
  if (phase == 'after' && lensBounds != null) {
    expect(viewingBounds.deflate(7.9).contains(lensBounds.topLeft), isTrue);
    expect(viewingBounds.deflate(7.9).contains(lensBounds.bottomRight), isTrue);
    expect(lensBounds.overlaps(handleBounds.inflate(2.9)), isFalse);
  }
  if (phase == 'after' && liquid != null && liquid.metrics.overflow <= .1) {
    expect(
      textBounds!.bottom,
      lessThanOrEqualTo(
        lensBounds!.bottom - liquid.metrics.padding.bottom + .1,
      ),
    );
    expect(
      textBounds.left,
      greaterThanOrEqualTo(lensBounds.left + liquid.metrics.padding.left - .1),
    );
    expect(
      textBounds.right,
      lessThanOrEqualTo(lensBounds.right - liquid.metrics.padding.right + .1),
    );
  }
  final protected = <Rect>[];
  final faces = <Rect>[];
  if (liquid != null && phase == 'after') {
    final page = tester
        .widget<ComicTextMagnifier>(find.byType(ComicTextMagnifier))
        .pageId;
    final panels =
        find
            .byWidgetPredicate(
              (w) => w is ComicMagnifierPanel && w.pageId == page,
            )
            .evaluate()
            .toList()
          ..sort(
            (a, b) => (a.renderObject as RenderBox)
                .localToGlobal(Offset.zero)
                .dy
                .compareTo(
                  (b.renderObject as RenderBox).localToGlobal(Offset.zero).dy,
                ),
          );
    for (var i = 0; i < panels.length; i++) {
      final box = panels[i].renderObject! as RenderBox;
      for (final zone in comicMagnifierFaceZones(page, i)) {
        faces.add(
          MatrixUtils.transformRect(
            box.getTransformTo(null),
            Rect.fromLTWH(
              zone.left * box.size.width,
              zone.top * box.size.height,
              zone.width * box.size.width,
              zone.height * box.size.height,
            ),
          ),
        );
      }
      for (final zone in comicMagnifierCriticalZones(page, i)) {
        protected.add(
          MatrixUtils.transformRect(
            box.getTransformTo(null),
            Rect.fromLTWH(
              zone.left * box.size.width,
              zone.top * box.size.height,
              zone.width * box.size.width,
              zone.height * box.size.height,
            ),
          ),
        );
      }
    }
  }
  List<double> rect(Rect r) => [r.left, r.top, r.width, r.height];
  evidence[name] = {
    'page': rect(
      tester.getRect(find.byKey(const ValueKey('comic_page_frame'))),
    ),
    if (lens.evaluate().isNotEmpty) 'lens': rect(tester.getRect(lens)),
    if (lens.evaluate().isNotEmpty)
      'text': tester.widget<ComicLiquidLens>(lens).target.text,
    if (liquid != null) 'readingOverflow': liquid.metrics.overflow,
    'viewingBounds': rect(viewingBounds),
    'handleBounds': rect(handleBounds),
    if (sourceBounds != null) 'sourceBounds': rect(sourceBounds),
    if (textBounds != null) 'textBounds': rect(textBounds),
    if (liquid != null && phase == 'after')
      'protectedArtwork': protected.map(rect).toList(),
    if (liquid != null && phase == 'after')
      'protectedFaces': faces.map(rect).toList(),
    if (liquid != null && phase == 'after')
      'artworkFallback': liquid.artworkFallback,
    if (liquid != null && phase == 'after')
      'unavoidableArtworkOverlap': liquid.unavoidableArtworkOverlap,
  };
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: pixelRatio);
    try {
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      await File('$output/$name.png').writeAsBytes(bytes!.buffer.asUint8List());
    } finally {
      image.dispose();
    }
  });
}

void main() {
  setUpAll(() async {
    await Directory(output).create(recursive: true);
    final previous = File('$output/geometry.json');
    if (previous.existsSync()) {
      evidence.addAll(
        Map<String, Object>.from(
          jsonDecode(await previous.readAsString()) as Map,
        ),
      );
    }
    await loadFonts();
  });
  tearDown(Get.reset);
  for (final config in [
    ('en', false, 1, 900),
    ('kn', false, 1, 900),
    ('hi', false, 1, 900),
    ('en', true, 1, 900),
    ('en', false, 2, 900),
    ('en', false, 1, 1100),
  ]) {
    testWidgets(
      'real reader captures ${config.$1} dark=${config.$2} page=${config.$3 + 1} height=${config.$4}',
      (tester) async {
        final theme = await initialize();
        final locale = Locale(config.$1);
        Get.locale = locale;
        Get.find<LanguageService>().currentLocale.value = locale;
        Get.find<ProgressService>().saveComicPosition('bahubali', config.$3);
        theme.setMode(config.$2 ? AppThemeMode.dark : AppThemeMode.light);
        tester.view.physicalSize = Size(430, config.$4.toDouble());
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final key = GlobalKey();
        await tester.pumpWidget(
          GetMaterialApp(
            theme: theme.themeData,
            locale: locale,
            translations: AppTranslations(),
            builder: (context, child) => RepaintBoundary(
              key: key,
              child: MediaQuery(
                data: MediaQuery.of(
                  context,
                ).copyWith(padding: const EdgeInsets.only(top: 24, bottom: 16)),
                child: child!,
              ),
            ),
            home: ComicReaderScreen(),
          ),
        );
        await settle(tester);
        // Image/font completions started in the test clock need a pump after
        // real file IO, rather than awaiting their fake-clock futures directly.
        for (var i = 0; i < 10; i++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 150)),
          );
          await tester.pump(const Duration(milliseconds: 50));
        }
        await settle(tester);
        final stem =
            '${config.$1}_${config.$2 ? 'dark' : 'light'}${config.$3 == 1 ? '' : '_page${config.$3 + 1}'}${config.$4 > 900 ? '_tall' : ''}';
        final original = tester.getRect(
          find.byKey(const ValueKey('comic_page_frame')),
        );
        await capture(tester, key, '${stem}_01_idle');
        final gesture = await tester.startGesture(
          tester.getCenter(
            find.byKey(const ValueKey('comic_magnifier_button')),
          ),
        );
        await gesture.moveBy(const Offset(-55, 45));
        await settle(tester);
        await capture(tester, key, '${stem}_02_drag_start');
        for (final step in [
          (ComicTextKind.dialogue, 0, '03_dialogue'),
          (ComicTextKind.caption, 1, '04_caption_switch'),
          (ComicTextKind.caption, 0, '05_edge'),
          (ComicTextKind.dialogue, 1, '06_character_safe'),
        ]) {
          final destination = tester.getRect(target(step.$1, step.$2));
          await gesture.moveTo(
            step.$3 == '05_edge'
                ? Offset(destination.right + 18, destination.center.dy)
                : destination.center,
          );
          if (step.$3 == '03_dialogue') {
            await tester.pump();
            await tester.pump(const Duration(milliseconds: 50));
            await capture(tester, key, '${stem}_02b_target_detected');
          }
          await settle(tester);
          // Baseline includes the previous gutter's settled target transforms.
          if (phase == 'before') {
            await gesture.moveTo(tester.getCenter(target(step.$1, step.$2)));
            await settle(tester);
          } else {
            expect(
              tester.getRect(find.byKey(const ValueKey('comic_page_frame'))),
              original,
            );
          }
          if (phase == 'after') {
            expect(find.byType(ComicLiquidLens), findsOneWidget);
            if (stem == 'en_light' && step.$3 == '03_dialogue') {
              expect(
                tester.getRect(find.byType(ComicLiquidLens)).bottom,
                lessThan(tester.getRect(target(step.$1, step.$2)).top),
              );
            }
            if (stem == 'en_light_tall' && step.$3 == '05_edge') {
              expect(
                tester.getRect(find.byType(ComicLiquidLens)).bottom,
                lessThan(tester.getRect(target(step.$1, step.$2)).top),
              );
            }
          }
          await capture(tester, key, '${stem}_${step.$3}');
        }
        await gesture.up();
        if (phase == 'after') {
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 55));
          await capture(tester, key, '${stem}_06b_release_fade');
        }
        await settle(tester);
        expect(find.byType(ComicLiquidLens), findsNothing);
        expect(
          tester.getRect(find.byKey(const ValueKey('comic_page_frame'))),
          original,
        );
        await capture(tester, key, '${stem}_07_release');
        expect(tester.takeException(), isNull);
      },
    );
  }
  tearDownAll(() async {
    await File(
      '$output/geometry.json',
    ).writeAsString(const JsonEncoder.withIndent('  ').convert(evidence));
  });
}
