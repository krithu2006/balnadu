// Host offline reading evidence, using production readers and bundled artwork.
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:jain_stories_app/data/sample_stories.dart';
import 'package:jain_stories_app/screens/story_reader_screen.dart';
import 'package:jain_stories_app/screens/comic_reader_screen.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/services/settings_service.dart';
import 'package:jain_stories_app/services/progress_service.dart';
import 'package:jain_stories_app/services/profile_service.dart';
import '../test/color_theme_test.dart' show initialize;
import 'comic_floating_review_test.dart' show loadFonts;

class _Offline extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) =>
      throw const SocketException('Controlled offline review');
}

Future<void> _settle(WidgetTester tester) async {
  // Reader atmosphere/narration chrome can animate indefinitely; settle its
  // finite navigation without assuming every ambient ticker will stop.
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 600));
  await tester.pump(const Duration(milliseconds: 600));
}

void main() {
  testWidgets('bundled content, reader reopen and local restart offline', (
    tester,
  ) async {
    await tester.runAsync(loadFonts);
    HttpOverrides.global = _Offline();
    addTearDown(() {
      HttpOverrides.global = null;
      Get.reset();
    });
    final theme = await initialize();
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    final paths = <String>{};
    final decoded = <Map<String, Object>>[];
    final ids = allStories().map((s) => s.id).toList();
    for (final locale in LanguageService.supported) {
      Get.locale = locale;
      for (final story in allStories()) {
        paths.addAll([
          story.coverImagePath,
          story.heroImagePath,
          story.cardBannerPath,
        ]);
        paths.addAll(story.pages.map((p) => p.imagePath));
        paths.addAll(comicPagesForStory(story.id).map((p) => p.imagePath));
        expect(story.pages.every((p) => p.text.isNotEmpty), isTrue);
      }
    }
    paths.remove('');
    final missing = <String>[];
    await tester.runAsync(() async {
      final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
      final bundled = manifest.listAssets().toSet();
      for (final path in paths) {
        if (!bundled.contains(path)) {
          missing.add(path);
          continue;
        }
        expect((await rootBundle.load(path)).lengthInBytes, greaterThan(0));
      }
      for (final id in ids) {
        final path = comicPagesForStory(id).first.imagePath;
        if (!bundled.contains(path)) continue;
        final bytes = await rootBundle.load(path);
        final codec = await ui.instantiateImageCodec(
          bytes.buffer.asUint8List(),
        );
        final frame = await codec.getNextFrame();
        decoded.add({
          'story': id,
          'path': path,
          'width': frame.image.width,
          'height': frame.image.height,
          'rgba_bytes': frame.image.width * frame.image.height * 4,
        });
        frame.image.dispose();
        codec.dispose();
      }
      final avatars = manifest
          .listAssets()
          .where((p) => p.contains('avatar') && p.endsWith('.png'))
          .toList();
      expect(avatars, isNotEmpty);
      for (final path in avatars) {
        expect((await rootBundle.load(path)).lengthInBytes, greaterThan(0));
      }
    });
    final flows = <String>[];
    for (final locale in LanguageService.supported) {
      Get.locale = locale;
      Get.find<LanguageService>().currentLocale.value = locale;
      for (final style in ReaderStyle.values) {
        Get.find<SettingsService>().setReaderStyle(style);
        for (final comic in [false, true]) {
          final boundary = GlobalKey();
          await tester.pumpWidget(
            GetMaterialApp(
              translations: AppTranslations(),
              locale: locale,
              theme: theme.themeData,
              home: RepaintBoundary(
                key: boundary,
                child: comic ? ComicReaderScreen() : StoryReaderScreen(),
              ),
            ),
          );
          await _settle(tester);
          if (comic) {
            final controller = Get.find<ComicController>();
            expect(controller.readerStyle, style);
            expect(
              controller.initialPage,
              Get.find<ProgressService>().comicPosition('bahubali'),
            );
            controller.jumpToPage(2);
          } else {
            final controller = Get.find<ReaderController>();
            expect(controller.readerStyle, style);
            expect(
              controller.initialPage,
              Get.find<ProgressService>().readerPosition('bahubali'),
            );
            controller.jumpToPage(3);
          }
          await _settle(tester);
          if (style == ReaderStyle.verticalFlow) {
            bool artworkReady() => comic
                ? find
                      .byKey(const ValueKey('comic-art-ready'))
                      .evaluate()
                      .isNotEmpty
                : tester
                      .widgetList<RawImage>(find.byType(RawImage))
                      .any((image) => image.image != null);
            // Alternate real decoder time and test frames: a pending image
            // created in the fake clock needs frames to deliver its callback.
            for (var i = 0; i < 60 && !artworkReady(); i++) {
              await tester.runAsync(
                () => Future<void>.delayed(const Duration(milliseconds: 50)),
              );
              await tester.pump(const Duration(milliseconds: 50));
            }
            expect(
              artworkReady(),
              isTrue,
              reason: 'capture must contain decoded artwork',
            );
            await tester.runAsync(() async {
              final render =
                  boundary.currentContext!.findRenderObject()!
                      as RenderRepaintBoundary;
              final image = await render.toImage();
              final data = await image.toByteData(
                format: ui.ImageByteFormat.png,
              );
              final file = File(
                '.codex-review/android_performance_stability/screenshots/${comic ? 'comic' : 'prose'}_${locale.languageCode}.png',
              );
              file.parent.createSync(recursive: true);
              file.writeAsBytesSync(data!.buffer.asUint8List());
              image.dispose();
            });
          }
          await tester.pumpWidget(const SizedBox.shrink());
          if (comic) {
            await Get.delete<ComicController>();
          } else {
            await Get.delete<ReaderController>();
          }
          await _settle(tester);
          final progress = Get.find<ProgressService>();
          expect(
            comic
                ? progress.comicPosition('bahubali')
                : progress.readerPosition('bahubali'),
            comic ? 2 : 3,
          );
          flows.add(
            '${locale.languageCode}/${style.name}/${comic ? 'comic' : 'prose'}',
          );
          expect(tester.takeException(), isNull);
        }
      }
    }
    // Recreate service owners without replacing their mock persistent store.
    await tester.pump();
    Get.reset();
    final profiles = await Get.putAsync(() => ProfileService().init());
    await Get.putAsync(() => LanguageService().init());
    final settings = await Get.putAsync(() => SettingsService().init());
    final progress = await Get.putAsync(() => ProgressService().init());
    expect(progress.readerPosition('bahubali'), 3);
    expect(progress.comicPosition('bahubali'), 2);
    expect(settings.readerStyle.value, ReaderStyle.verticalFlow);
    final original = profiles.activeProfileId.value;
    final sibling = await profiles.createProfile(
      name: 'Offline fixture',
      avatarId: 'cat',
    );
    expect(sibling, isNotNull);
    expect(progress.readerPosition('bahubali'), 0);
    await profiles.switchProfile(original);
    expect(progress.readerPosition('bahubali'), 3);
    final evidence = {
      'scope':
          'Host Flutter test, network creation rejected; SharedPreferences mock restart, not OS process death. Review fonts injected locally; production cold font download is not certified.',
      'story_ids': ids,
      'local_asset_paths': paths.length,
      'missing_paths': missing,
      'decoded_first_comic_pages': decoded,
      'representative_widget_story': 'bahubali',
      'reader_flows': flows,
      'restart_and_profile_isolation': true,
    };
    File(
      '.codex-review/android_performance_stability/offline_evidence.json',
    ).writeAsStringSync(const JsonEncoder.withIndent('  ').convert(evidence));
    debugPrint(jsonEncode(evidence));
  });
}
