import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:jain_stories_app/screens/comic_reader_screen.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/services/settings_service.dart';
import 'package:jain_stories_app/widgets/comic_text_magnifier.dart';

import 'color_theme_test.dart' show initialize;
import 'reader_page_wheel_readers_test.dart' show settleReader;

// Loading/state assertions use Flutter's default test font. Suppress only the
// expected google_fonts missing-font error; visual review uses real local fonts.
Future<void> Function(WidgetTester) withoutRemoteFonts(
  Future<void> Function(WidgetTester) body,
) => (tester) async {
  GoogleFonts.config.allowRuntimeFetching = false;
  await runZonedGuarded(() => body(tester), (error, stack) {
    if (!error.toString().contains(
      'GoogleFonts.config.allowRuntimeFetching is false',
    )) {
      Error.throwWithStackTrace(error, stack);
    }
  });
};

// Gate the real JPEG bytes, rather than replacing the production Image widget.
class DelayedComicBundle extends CachingAssetBundle {
  final pending = <String, Completer<ByteData>>{};
  @override
  Future<ByteData> load(String key) {
    if (key.endsWith('.jpg') || key.endsWith('.jpeg')) {
      return pending.putIfAbsent(key, Completer<ByteData>.new).future;
    }
    return rootBundle.load(key);
  }

  Future<void> release(String path) async {
    final bytes = await rootBundle.load(path);
    pending[path]!.complete(bytes);
  }
}

Future<void> artworkReady(WidgetTester tester) async {
  for (var i = 0; i < 60; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pump(const Duration(milliseconds: 20));
    if (find.byKey(const ValueKey('comic-art-ready')).evaluate().isNotEmpty) {
      return;
    }
  }
  fail('Real JPEG did not decode');
}

void main() {
  tearDown(Get.reset);
  Future<DelayedComicBundle> mount(
    WidgetTester tester, {
    String locale = 'en',
  }) async {
    final theme = await initialize();
    Get.locale = Locale(locale);
    Get.find<LanguageService>().currentLocale.value = Locale(locale);
    Get.find<SettingsService>().setReaderStyle(ReaderStyle.verticalFlow);
    final bundle = DelayedComicBundle();
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      GetMaterialApp(
        translations: AppTranslations(),
        locale: Locale(locale),
        theme: theme.themeData,
        home: DefaultAssetBundle(
          bundle: bundle,
          child: ComicReaderScreen(storyId: 'chanakya_muni'),
        ),
      ),
    );
    await settleReader(tester);
    return bundle;
  }

  testWidgets(
    'rapid distant jumps reveal only the committed JPEG and its overlays',
    withoutRemoteFonts((tester) async {
      final bundle = await mount(tester);
      final controller = Get.find<ComicController>();
      final pages = comicPagesForStory('chanakya_muni');
      for (final destination in [20, 5, 32, 12, 30]) {
        controller.jumpToPage(destination);
        await tester.pump();
        expect(find.byKey(const ValueKey('comic-loading')), findsOneWidget);
        expect(find.byType(ComicMagnifierTarget), findsNothing);
        expect(find.byKey(const ValueKey('comic-art-ready')), findsNothing);
      }
      await tester.runAsync(() => bundle.release(pages[20].imagePath));
      await settleReader(tester);
      expect(controller.currentPage.value, 30);
      expect(
        find.byType(ComicMagnifierTarget),
        findsNothing,
        reason: 'obsolete decode cannot reveal old lettering',
      );
      await tester.runAsync(() => bundle.release(pages[30].imagePath));
      await artworkReady(tester);
      expect(find.byType(ComicMagnifierTarget), findsWidgets);
      expect(
        tester
            .widgetList<ComicMagnifierTarget>(find.byType(ComicMagnifierTarget))
            .every((target) => target.pageId == pages[30].imagePath),
        isTrue,
      );
      expect(
        tester
            .widgetList<RawImage>(find.byType(RawImage))
            .any((image) => image.image != null),
        isTrue,
      );
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    }),
  );
  for (final locale in ['en', 'kn', 'hi']) {
    testWidgets(
      '$locale failed artwork has a clear localized fallback without orphaned captions',
      withoutRemoteFonts((tester) async {
        final bundle = await mount(tester, locale: locale);
        final path = comicPagesForStory('chanakya_muni').first.imagePath;
        bundle.pending[path]!.completeError(StateError('decode failed'));
        await tester.pump();
        await settleReader(tester);
        expect(
          find.byKey(const ValueKey('comic-art-unavailable')),
          findsOneWidget,
        );
        expect(find.byKey(const ValueKey('comic-loading')), findsNothing);
        expect(find.text('comic_art_unavailable'.tr), findsOneWidget);
        expect(find.byType(ComicMagnifierTarget), findsNothing);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
      }),
    );
  }
}
