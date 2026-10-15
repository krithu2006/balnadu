import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:jain_stories_app/data/sample_stories.dart';
import 'package:jain_stories_app/screens/story_detail_screen.dart';
import 'package:jain_stories_app/screens/story_reader_screen.dart';
import 'package:jain_stories_app/screens/comic_reader_screen.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/services/progress_service.dart';
import 'package:jain_stories_app/services/theme_service.dart';
import 'package:jain_stories_app/screens/home_screen.dart';
import 'package:jain_stories_app/screens/search_tab.dart';
import 'color_theme_test.dart' show initialize;

// Opt-in captures of real application widgets using local font fixtures.
const output = String.fromEnvironment('CHANAKYA_REVIEW_DIR');
const fontDir = String.fromEnvironment('POLISH_FONT_DIR');
const iconFont = String.fromEnvironment('POLISH_ICON_FONT');
const reviewArt = String.fromEnvironment('CHANAKYA_ART_DIR');
const onlyComics = bool.fromEnvironment('CHANAKYA_ONLY_COMICS');
const comicEnd = int.fromEnvironment('CHANAKYA_COMIC_END', defaultValue: 41);
void main() {
  setUpAll(() async {
    if (output.isEmpty) return;
    GoogleFonts.config.allowRuntimeFetching = false;
    const codec = StandardMessageCodec();
    final manifest = Map<Object?, Object?>.from(
      codec.decodeMessage(await rootBundle.load('AssetManifest.bin')) as Map,
    );
    final fontAssets = <String, ByteData>{};
    // Optional review-only asset overlay before production artwork is published.
    if (reviewArt.isNotEmpty) {
      for (final entity in Directory(reviewArt).listSync(recursive: true)) {
        if (entity is! File || !entity.path.endsWith('.jpg')) continue;
        final path = entity.path
            .substring(reviewArt.length + 1)
            .replaceAll('\\', '/');
        fontAssets[path] = ByteData.sublistView(entity.readAsBytesSync());
        manifest[path] = [
          {'asset': path},
        ];
      }
    }
    for (final family in [
      'Baloo2',
      'Nunito',
      'Lora',
      'BalooTamma2',
      'NotoSansKannada',
      'NotoSansDevanagari',
    ]) {
      final bytes = ByteData.sublistView(
        await File('$fontDir/$family.ttf').readAsBytes(),
      );
      for (final variant in [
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
        final path = 'review-fonts/$family-$variant.ttf';
        fontAssets[path] = bytes;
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
            ByteData.sublistView(await File(iconFont).readAsBytes()),
          ),
        ))
        .load();
    fontAssets['AssetManifest.bin'] = codec.encodeMessage(manifest)!;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMessageHandler('flutter/assets', (message) async {
          final path = String.fromCharCodes(message!.buffer.asUint8List());
          if (fontAssets.containsKey(path)) return fontAssets[path];
          final bundled = File('build/unit_test_assets/$path');
          final file = bundled.existsSync() ? bundled : File(path);
          if (file.existsSync()) {
            return ByteData.sublistView(file.readAsBytesSync());
          }
          return null;
        });
  });
  tearDown(Get.reset);
  for (final code in ['en', 'hi', 'kn']) {
    for (final dark in [false, true]) {
      final scenes = [
        if (!onlyComics) ...[
          'home',
          'search',
          'detail',
          for (final n in [1, 15, 16, 25, 36, 40, 41, 42]) 'story$n',
        ],
        for (final n
            in dark
                ? [1, 15, 16, 25, 36, 39, 40, 41].where((n) => n <= comicEnd)
                : List.generate(comicEnd, (i) => i + 1))
          'comic$n',
      ];
      for (final scene in scenes) {
        testWidgets('$code $dark $scene actual reader capture', (tester) async {
          final theme = await initialize();
          theme.setMode(dark ? AppThemeMode.dark : AppThemeMode.light);
          final locale = Locale(code);
          Get.locale = locale;
          Get.find<LanguageService>().currentLocale.value = locale;
          final progress = Get.find<ProgressService>();
          progress.earlyBirdAchieved.value = true;
          progress.nightOwlAchieved.value = true;
          tester.view.devicePixelRatio = 1;
          tester.view.physicalSize = const Size(320, 740);
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          final key = GlobalKey();
          final Widget screen;
          if (scene.startsWith('story')) {
            progress.saveReaderPosition(
              'chanakya_muni',
              int.parse(scene.substring(5)) - 1,
            );
            screen = StoryReaderScreen(storyId: 'chanakya_muni');
          } else if (scene.startsWith('comic')) {
            progress.saveComicPosition(
              'chanakya_muni',
              int.parse(scene.substring(5)) - 1,
            );
            screen = ComicReaderScreen(storyId: 'chanakya_muni');
          } else if (scene == 'detail') {
            screen = BahubaliDetailScreen(
              storyOverride: storyForId('chanakya_muni'),
            );
          } else if (scene == 'search') {
            Get.find<SearchTabController>().query.value = code == 'en'
                ? 'Chanakya'
                : code == 'kn'
                ? 'ಚಾಣಕ್ಯ'
                : 'चाणक्य';
            screen = const Scaffold(body: SearchTab());
          } else {
            screen = HomeScreen();
          }
          await tester.pumpWidget(
            GetMaterialApp(
              debugShowCheckedModeBanner: false,
              translations: AppTranslations(),
              locale: locale,
              theme: theme.themeData,
              builder: (context, child) =>
                  RepaintBoundary(key: key, child: child),
              home: screen,
            ),
          );
          await tester.pump(const Duration(seconds: 1));
          if (scene == 'home') {
            await Scrollable.ensureVisible(
              tester.element(
                find.byKey(const ValueKey('story_banner_chanakya_muni')),
              ),
              alignment: .30,
            );
          }
          for (var frame = 0; frame < 6; frame++) {
            await tester.runAsync(() async {
              await Future<void>.delayed(const Duration(milliseconds: 250));
            });
            await tester.pump(const Duration(seconds: 1));
          }
          if (scene.startsWith('comic')) {
            expect(
              tester
                  .widgetList<RawImage>(find.byType(RawImage))
                  .any((image) => image.image != null),
              isTrue,
            );
            expect(find.byKey(const ValueKey('comic-loading')), findsNothing);
          }
          expect(tester.takeException(), isNull);
          final boundary =
              key.currentContext!.findRenderObject() as RenderRepaintBoundary;
          await tester.runAsync(() async {
            final image = await boundary.toImage(pixelRatio: 2);
            final bytes = await image.toByteData(
              format: ui.ImageByteFormat.png,
            );
            image.dispose();
            final file = File(
              '$output/${code}_${dark ? 'dark' : 'light'}_$scene.png',
            );
            await file.parent.create(recursive: true);
            await file.writeAsBytes(bytes!.buffer.asUint8List());
          });
        }, skip: output.isEmpty);
      }
    }
  }
}
